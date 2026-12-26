# BROWNOUT • The Third Hand

A first-person horror game set in a Filipino sari-sari store during a storm. The starter includes the 3D shop, customers, hands, signs, rain and sound effects. No separate art pack or Blender installation is required. These are stylized procedural models, not finished realistic characters.

## Start Claude Code on Windows

1. Extract the entire ZIP to a new folder outside any existing Git checkout. Keep the files together.
2. Use the local Claude Code account with the expiring allowance. Check billing and disable automatic top-ups or paid overages if needed. The 24-hour prompt is a requested stop condition, not a billing cap.
3. Open PowerShell in the folder containing project.godot. Start Claude Code and pass it the included goal with this command.

       claude --permission-mode auto (Get-Content -Raw .\GOAL.txt).Trim()

4. Complete sign-in or first-use prompts. Check that the goal is active. If it did not start, paste the single line in GOAL.txt into the open Claude Code session. If auto mode is unavailable, open claude normally and expect permission prompts. Keep the computer awake and terminal open.

Keep only one session running. If interrupted, run claude --continue in the same folder and check /goal before resending anything. PROGRESS.md records the next step. Stop an active goal with /goal clear.

The goal points to CLAUDE.md for the complete brief. Claude may create and replace assets and improve the design. It must QA every output, record evidence and leave all work local. The target remote is https://github.com/edge405/BROWNOUT.git. New commits use the local Git author edge405. The project does not include any GitHub or Claude credentials.

## Play the starter

Open `C:\Godot\Godot_v4.8-stable_win64.exe`, import project.godot and press F5. Allow the first import to finish. The scripts construct the shop at runtime. Tested in Godot 4.8 on Linux with the Compatibility renderer.

- Walk with WASD. Move the mouse to look. Press F to switch the light on or off.
- Face the visitor near the counter. Press E for two hands or Q to close the shutter against three hands.
- Esc pauses or resumes. After a win or loss, R starts another shift. Close the window to quit.

Five decisions lead to dawn. The first customer is human, the second is a mimic and the remaining three are shuffled. Serving is still a single keypress. The expanded shopping mechanic is Claude's first task.

## Verify the project

Run from the folder containing project.godot. Substitute the path to the Godot editor binary if needed. On Windows use the console executable for logs.

    godot --headless --import
    godot --headless --fixed-fps 60 --script tests/check.gd

Check for a PASS line, a successful exit code and no script errors. Stop and inspect the log if the small test suite stalls. A clean exit without a PASS is insufficient. The tests exercise scripted input and game state. They cannot assess physical input feel, sound quality, hardware performance or the Windows build. This starter contains source only. Read ASSETS.md for the included assets and PROGRESS.md for current scope.
