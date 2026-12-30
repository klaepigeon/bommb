#!/bin/bash
# Play one minigame with bots and screenshot it: tools_mp/mg_probe.sh <plugin> <OUTDIR> [FFA|2v2|1v3] [secs]
cd "$(dirname "$0")/.."
MP_FORCE_MINIGAME=$1 MP_FORCE_TYPE=${3:-FFA} timeout 300 xvfb-run -a -s "-screen 0 1280x720x24" \
  godot --rendering-driver opengl3 --resolution 1280x720 res://tools_mp/play_probe.tscn -- --out=$2 --secs=${4:-48} 2>&1 \
  | grep -E "SCRIPT ERROR|Parse Error|Invalid|ERROR: .*gd" -A3 | grep -v "^--$" | head -30
