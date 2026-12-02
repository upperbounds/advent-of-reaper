# Advent of REAPER

One small REAPER experiment at a time, using the recordings, MIDI, and plug-ins you already work with. You make the musical choices; OpenCode helps inspect the session and automate the repetitive parts.

## Day 1: Follow the signal

The first experiment traced a MIDI take through u-he Diva to the master and through a separate ReaVerb return. Comparing dry and routed renders showed why the return was louder: ReaVerb was adding dry signal as well as reverb. The renders were made from project copies and are kept local.

The reusable tool from Day 1 reads the active REAPER project, including unsaved changes. It reports selected tracks and items, track FX, exposed effect settings, and downstream routing through sends, folders, and the master.

## Run the inspection

Requires macOS, Python 3, and REAPER installed at `/Applications/REAPER.app`. Open a project in REAPER, then run:

```sh
# Inspect selected tracks and items, plus their downstream routing
python3 reaper_bridge.py

# Inspect routing and FX across the whole project
python3 reaper_bridge.py --all-tracks
```

Both commands print JSON. The Python launcher runs a read-only Lua ReaScript inside the existing REAPER instance. No extra extension or background service is required. If a request times out, check for an open REAPER dialog and try again.
