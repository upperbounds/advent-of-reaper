# Advent of REAPER

One small REAPER experiment at a time, using the recordings, MIDI, and plug-ins you already work with. You make the musical choices; OpenCode helps inspect the session and automate the repetitive parts.

## Day 1: Follow the signal

The first experiment traced a MIDI take through u-he Diva to the master and through a separate ReaVerb return. Comparing dry and routed renders showed why the return was louder: ReaVerb was adding dry signal as well as reverb. The renders were made from project copies and are kept local.

The reusable tool from Day 1 reads the active REAPER project, including unsaved changes. It reports selected tracks and items, track FX, exposed effect settings, and downstream routing through sends, folders, and the master.

## Day 2: Compare reverb at matched loudness

We used the same Diva MIDI phrase and turned ReaVerb's Dry control down to −∞ on a project copy. The Diva track still went straight to the master, while the return contributed only reverb.

Both six-second previews measured −26.0 LUFS over the first two seconds after matching. The version with reverb was attenuated by 8.6 dB across the whole preview, including the four seconds after the MIDI item ends.

Open `Day 2.RPP` to audition the two aligned renders. Track A is dry and starts unmuted; mute A and unmute B to hear Diva with ReaVerb. The project uses the included WAVs in `day-2-media/` and does not require Diva to play them back.

## Day 3: Record and loop audio from another app

On macOS, we routed Spotify's stereo output through BlackHole into an armed REAPER track and recorded it. We left REAPER's input monitoring off because we could already hear Spotify through the Mac's Multi-Output Device.

We also practiced using markers to find points in the recording and regions to label whole passages. To replay a passage, double-click its region in the ruler, then turn on **Repeat** in the transport. If loop points and the time selection are unlinked, set the loop points to the region's bounds as well.

## Run the inspection

Requires macOS, Python 3, and REAPER installed at `/Applications/REAPER.app`. Open a project in REAPER, then run:

```sh
# Inspect selected tracks and items, plus their downstream routing
python3 reaper_bridge.py

# Inspect routing and FX across the whole project
python3 reaper_bridge.py --all-tracks
```

Both commands print JSON. The Python launcher runs a read-only Lua ReaScript inside the existing REAPER instance. No extra extension or background service is required. If a request times out, check for an open REAPER dialog and try again.
