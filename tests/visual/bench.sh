#!/bin/sh
# Sequential on purpose: parallel runs would share the GPU and spoil the timings. QUALITIES/SIZES narrow it.
G="${GODOT:-/c/Godot/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe}"
for s in ${SIZES:-1280x720 1920x1080}; do for q in ${QUALITIES:-0 1 2}; do timeout 40 "$G" --resolution $s --script tests/harness.gd -- --run=visual/bench --profile=bench --quality=$q 2>&1 | grep -E "INFO|ERROR"; done; done
