#!/usr/bin/env python3
"""Inspect the live REAPER selection using REAPER's macOS command line."""

import argparse
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time


REAPER = "/Applications/REAPER.app/Contents/MacOS/REAPER"
SCRIPT = Path(__file__).resolve().with_name("inspect_selection.lua")
TIMEOUT = 8


def lua_string(path: Path) -> str:
    # Lua's three-digit byte escapes preserve arbitrary filesystem paths.
    escaped = "".join(f"\\{byte:03d}" for byte in os.fsencode(path))
    return f'"{escaped}"'


def inspect_selection(include_all_tracks: bool = False) -> dict:
    running = subprocess.run(
        ["/usr/bin/pgrep", "-x", "REAPER"], stdout=subprocess.DEVNULL, check=False
    )
    if running.returncode != 0:
        raise RuntimeError("Open REAPER before inspecting the current session.")

    with tempfile.TemporaryDirectory(prefix="reaper-bridge-") as directory:
        request = Path(directory) / "request.lua"
        response = Path(directory) / "response.json"
        include_all = "true" if include_all_tracks else "false"
        request.write_text(
            f"dofile({lua_string(SCRIPT)})({lua_string(response)}, {include_all})\n",
            encoding="utf-8",
        )
        subprocess.run(
            [REAPER, "-nonewinst", "-noactivate", str(request)],
            check=True,
            stdout=subprocess.DEVNULL,
            timeout=TIMEOUT,
        )

        deadline = time.monotonic() + TIMEOUT
        while not response.exists():
            if time.monotonic() >= deadline:
                raise RuntimeError("REAPER did not return a selection. Check for an open dialog in REAPER.")
            time.sleep(0.05)

        result = json.loads(response.read_text(encoding="utf-8", errors="replace"))
        if "error" in result:
            raise RuntimeError(result["error"])
        return result


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--all-tracks", action="store_true", help="Inspect every track and its routing.")
    args = parser.parse_args()
    try:
        print(json.dumps(inspect_selection(args.all_tracks), indent=2, ensure_ascii=False))
    except (OSError, RuntimeError, ValueError, subprocess.SubprocessError) as error:
        sys.exit(f"REAPER bridge: {error}")
