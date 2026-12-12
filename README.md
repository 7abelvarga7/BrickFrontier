# BrickFrontier

Milestone 1 is a first-person creative sandbox. Start on the path facing the two towers. The ground, trees, gate and flags are made of editable bricks. The current tool places one-stud bricks three plates high in ten colors. The base layer stays solid.

## Run on Windows

1. Extract the source ZIP or check out this branch. Import `project.godot` in standard Godot 4.3 or newer. The tested version is 4.7.2.
2. Press **F5** to run the project. For a full-screen test, run the game in its own window with editor embedding disabled. You can also run `godot --path .` in the project root.
3. Press **F11** on a 1920 × 1080 desktop. Confirm the HUD shows **Balanced / 1920 × 1080** and wait for **Ready**. Press **F3** to toggle the profiler. **Esc** opens the controls and graphics settings.

## Controls

| Input | Action |
| --- | --- |
| Mouse, WASD | Look and move |
| Shift, Space | Sprint and jump |
| F, then Space / Ctrl | Toggle flight, rise / descend |
| Mouse wheel or 1–0 | Choose brick color |
| Right click | Place at the translucent preview |
| Left click | Break the brick under the crosshair |
| Ctrl+Z, Ctrl+Y | Undo, redo |
| Esc → Return to spawn | Return to the path without losing edits |

Edits survive travel in this session. Closing the game clears them. File saves, more shapes, vehicles and survival are outside this milestone.

## Iris Xe benchmark

The targets are 60 FPS (16.67 ms per frame), fewer than 500 draw calls and under 3 GB of RAM on a 12th Gen i5 with Iris Xe and 16 GB RAM. They require a hardware measurement. The project uses Mobile rendering, disables VSync for measurement and leaves volumetric fog and SDFGI off.

| Preset | Radius in chunks | 3D stud transition | Lighting and antialiasing |
| --- | ---: | --- | --- |
| Low | 10 | 7.2–12 studs | No shadows or AA |
| Iris Xe Balanced (default) | 16 | 12–20 studs | Short directional shadows and FXAA |
| High | 16 | 16.8–28 studs | Longer directional shadows and 2× MSAA |

After the first load settles, record FPS, ms/frame and draw calls for 15 seconds facing the gate. Fly over it and continue straight for another 30 seconds. Compare the lowest sustained FPS while streaming with the stationary reading. Note stutters and the active chunk count. The HUD samples wall-clock frame time over roughly 300 ms. Its **Static** value is Godot-tracked static memory where available. Check the game process in Windows Task Manager for total working set. Exclude the editor process.

## Architecture

- `src/core/` owns the plate grid and scene setup. A chunk spans 12 × 12 studs. A render page combines 4 × 4 chunks. The view loads whole pages touching the radius, so the active count varies with position.
- `src/world/` builds deterministic terrain, removes hidden faces and merges top faces. Workers use immutable edit snapshots and a one-cell border. Only the main thread uploads meshes, at most one page per frame.
- `src/shaders/` provides ABS highlights, seams, contact shading and the placement ghost. Nearby beveled studs share a mesh through MultiMesh batches. Analytic normal shading replaces distant stud geometry.
- `src/player/` and `src/building/` share the live grid for collision and ray targeting. Changes apply immediately while meshes rebuild.
- `src/ui/` contains the hotbar, graphics settings and profiler. `src/vehicles/` is reserved.

## Verification

Run both commands in the project root with Godot on PATH.

```sh
godot --headless --path . --quit
godot --headless --path . --script tests/run.gd
```

The runner exits with a nonzero status on failed checks. It exercises grid boundaries, face winding and culling, seams, background work, live scene controls, collision, placement, undo/redo and streaming. Headless runs cannot measure rendered FPS or verify the final GPU image.
