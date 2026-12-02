local function encode(value)
    local kind = type(value)
    if kind == "string" then
        local escaped = value:gsub('[%z\1-\31\\"]', function(character)
            if character == "\\" or character == '"' then
                return "\\" .. character
            end
            return string.format("\\u%04x", character:byte())
        end)
        return '"' .. escaped .. '"'
    end
    if kind ~= "table" then
        return tostring(value)
    end

    local entries = {}
    for _, item in ipairs(value) do
        entries[#entries + 1] = encode(item)
    end
    if #entries > 0 or next(value) == nil then
        return "[" .. table.concat(entries, ",") .. "]"
    end
    for key, item in pairs(value) do
        entries[#entries + 1] = encode(key) .. ":" .. encode(item)
    end
    return "{" .. table.concat(entries, ",") .. "}"
end

local function inspect_selection(include_all_tracks)
    local project = reaper.EnumProjects(-1, "")
    local project_name = reaper.GetProjectName(project)
    local result = {
        project = project_name ~= "" and project_name or "Untitled",
        project_track_count = reaper.CountTracks(project),
        tracks = {},
        selected_items = {},
    }
    local tracks_by_guid = {}
    local pending_tracks = {}

    local function include_track(track, selected)
        local guid = reaper.GetTrackGUID(track)
        if tracks_by_guid[guid] then
            return guid
        end

        local _, name = reaper.GetTrackName(track)
        local instrument = reaper.TrackFX_GetInstrument(track)
        local fx = {}
        for index = 0, reaper.TrackFX_GetCount(track) - 1 do
            local _, fx_name = reaper.TrackFX_GetFXName(track, index)
            local parameters = {}
            if index ~= instrument then
                for param = 0, reaper.TrackFX_GetNumParams(track, index) - 1 do
                    local _, param_name = reaper.TrackFX_GetParamName(track, index, param)
                    local available, value = reaper.TrackFX_GetFormattedParamValue(track, index, param)
                    if available then
                        parameters[#parameters + 1] = { name = param_name, value = value }
                    end
                end
            end
            fx[#fx + 1] = {
                name = fx_name,
                instrument = index == instrument,
                enabled = reaper.TrackFX_GetEnabled(track, index),
                offline = reaper.TrackFX_GetOffline(track, index),
                parameters = parameters,
            }
        end

        tracks_by_guid[guid] = true
        result.tracks[#result.tracks + 1] = {
            guid = guid,
            name = name,
            selected = selected,
            fx = fx,
            outputs = {},
        }
        pending_tracks[#pending_tracks + 1] = track
        return guid
    end

    for index = 0, reaper.CountSelectedTracks2(project, true) - 1 do
        include_track(reaper.GetSelectedTrack2(project, index, true), true)
    end

    for index = 0, reaper.CountSelectedMediaItems(project) - 1 do
        local item = reaper.GetSelectedMediaItem(project, index)
        local take = reaper.GetActiveTake(item)
        local entry = {
            track_guid = include_track(reaper.GetMediaItemTrack(item), false),
            start_seconds = reaper.GetMediaItemInfo_Value(item, "D_POSITION"),
            length_seconds = reaper.GetMediaItemInfo_Value(item, "D_LENGTH"),
            kind = "empty",
        }
        if take then
            entry.take = reaper.GetTakeName(take)
            entry.kind = reaper.TakeIsMIDI(take) and "MIDI" or "audio"
        end
        result.selected_items[#result.selected_items + 1] = entry
    end

    if include_all_tracks then
        for index = 0, result.project_track_count - 1 do
            include_track(reaper.GetTrack(project, index), false)
        end
    end

    local master = reaper.GetMasterTrack(project)
    -- Including a destination adds it to the queue. GUIDs prevent routing loops.
    for index, track in ipairs(pending_tracks) do
        local outputs = result.tracks[index].outputs
        if track ~= master and reaper.GetMediaTrackInfo_Value(track, "B_MAINSEND") ~= 0 then
            local parent = reaper.GetParentTrack(track)
            outputs[#outputs + 1] = {
                kind = parent and "parent" or "master",
                track_guid = include_track(parent or master, false),
            }
        end
        for send = 0, reaper.GetTrackNumSends(track, 0) - 1 do
            local destination = reaper.GetTrackSendInfo_Value(track, 0, send, "P_DESTTRACK")
            if destination then
                outputs[#outputs + 1] = {
                    kind = "send",
                    track_guid = include_track(destination, false),
                    muted = reaper.GetTrackSendInfo_Value(track, 0, send, "B_MUTE") ~= 0,
                    audio = reaper.GetTrackSendInfo_Value(track, 0, send, "I_SRCCHAN") ~= -1,
                    volume = reaper.GetTrackSendInfo_Value(track, 0, send, "D_VOL"),
                    mode = reaper.GetTrackSendInfo_Value(track, 0, send, "I_SENDMODE"),
                }
            end
        end
    end
    return result
end

return function(response_path, include_all_tracks)
    -- A deferred call avoids creating an undo point for this read-only request.
    reaper.defer(function()
        local ok, result = pcall(inspect_selection, include_all_tracks)
        local temporary_path = response_path .. ".tmp"
        local response = io.open(temporary_path, "wb")
        if not response then
            return
        end
        local written = response:write(encode(ok and result or { error = tostring(result) }))
        local closed = response:close()
        if written and closed then
            os.rename(temporary_path, response_path)
        end
    end)
end
