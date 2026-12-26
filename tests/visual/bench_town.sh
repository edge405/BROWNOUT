#!/bin/sh
# Sequential on purpose: parallel runs would share the GPU and spoil the timings. Args: SIZE:QUALITY pairs.
G="${GODOT:-/c/Godot/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe}"
for c in ${@:-1280x720:0 1280x720:1 1280x720:2 1920x1080:1}; do timeout 20 "$G" --resolution ${c%:*} --script tests/harness.gd -- --run=visual/bench_town --profile=bench --quality=${c#*:} 2>&1 | grep -E "INFO|ERROR|Error" | head -5; done
