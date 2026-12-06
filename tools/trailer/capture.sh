#!/bin/bash
# Record one headless bot test as a 1080p/60fps video using Godot's Movie Maker.
#   tools/trailer/capture.sh <test_name> [out_dir]      (run from the repo root)
# Needs: godot 4.6 on PATH, xvfb-run. Music is muted (the trailer scores it itself),
# sound effects are kept. Movie Maker renders every frame at a fixed 60 fps no matter
# how slow the machine is, so a CPU-only cloud box still gives perfectly smooth footage.
set -e
t=$1; out=${2:-/tmp/clips}; mkdir -p "$out"
repo=$(cd "$(dirname "$0")/../.." && pwd)
# Private user:// dir per run, so parallel runs don't share save files or settings.
export XDG_DATA_HOME=/tmp/xdg/$t; d=$XDG_DATA_HOME/godot/app_userdata/Formless; mkdir -p "$d"
printf '[audio]\nmusic=0.0\nsfx=1.0\n[video]\nfullscreen=false\n' > "$d/settings.cfg"
# override.cfg: render at 1920x1080 (same 1152x648 view, just sharper). Removed afterwards.
cat > "$repo/override.cfg" <<CFG
[display]
window/size/window_width_override=1920
window/size/window_height_override=1080
window/stretch/mode="canvas_items"
CFG
trap 'rm -f "$repo/override.cfg"' EXIT
cd "$repo"
xvfb-run -a -s "-screen 0 1920x1080x24" godot --write-movie "$out/$t.avi" --fixed-fps 60 \
  res://tests/test_runner.tscn -- "$t" > "$out/$t.log" 2>&1
grep -q " 0 failures" "$out/$t.log" && echo "$t ok" || echo "$t FAILED (see $out/$t.log)"
