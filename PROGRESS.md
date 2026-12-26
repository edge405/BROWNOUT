# BROWNOUT • Development log

## Handoff baseline

- Ready to play in Godot. Current features include first-person movement, flashlight, five visitors, the extra-hand clue, direct serve or refuse actions, a blackout, failure messages, dawn and replay.
- The starter review fixed range checks from the side, missing order text after a failed interaction and the transition timer continuing during pause. All 26 baseline checks passed. A separate Linux window test also exercised simulated keyboard and mouse input for movement, look, pause, light, rejection and reset. Recheck on this machine.
- The current shop is built by scripts at runtime. The room looks empty in the editor until you run it. Improve character detail, product pickup, a second anomaly, settings and Windows packaging. During the rendered test the flashlight washed out the face up close and the lower HUD could sit over the shop sign. Check those views early.
- Baseline Linux testing used Godot 4.8 with software rendering and dummy audio. Windows performance, physical sound output and the player experience still need verification. No launch of Claude is implied by this file.

## First action

Record the current run start and deadline, inspect the Git working tree, run the baseline and play the opening. Implement the first tactile shopping interaction. See CLAUDE.md for the release criteria.

## Log format

For each milestone, record what changed, which outputs you checked, the actual results, unresolved risks, branch or checkpoint, and the next action. Keep evidence concise.
