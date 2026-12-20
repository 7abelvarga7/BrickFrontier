# BrickFrontier


## Meridian City

Press **F7** on foot on Terra or hold **View + right stick click** to travel to Meridian City and back. The east road runs south past the observatory to the perimeter railway. Explore 58 buildings across 16 architectural styles, six parks, four stations and 14 streets. For old saves using the legacy terrain generator, start a new world to see the city.

The workshop and inventory now center their controls when the window size changes. Middle-drag orbits the service platform and the wheel zooms.
Explore Terra Port, assemble a vehicle one piece at a time, and link the beacons on four worlds. The project generates its models, decals, environments and sounds in Godot. The source tree contains no asset packs or compiled game binaries.

## Starlight update

Start at the station south of spawn. Follow the gold promenade across the straight track at X −8, Z 24 to the garden gate at Z 48. Pass either side of the fountain to enter the Grand Starlight Observatory at Z 84. The side stairs lead to the balcony. Survival protects the landmark. Creative lets you paint, remove and rebuild it.

New worlds use two-stud terrain. Older saves keep their original terrain profile and constructions to avoid replacing player work. Start a fresh world to explore the new districts. Save with F5 and load with F9. Back up old saves before overwriting a slot.

## Launch

Extract this branch's ZIP, import `project.godot` in standard Godot 4.8 and press **F5 in the editor**. From a terminal in the project root, run `godot --path .`. Play in a standalone window for full input capture. In the running game **F5 saves** and **F9 loads**. **M** opens the field guide. **Esc** brings up graphics options and a return-to-spawn button.

## GameSir Nova Lite

Use the Windows XInput layout. The first connected controller drives the game. Start opens settings outside the garage. Use the D-pad and A to navigate, and B to return.

| Mode | Controls |
| --- | --- |
| Walking | Left stick moves, click to sprint. Right stick looks, click to toggle creative flight. A jumps or rises, B descends. Y interacts or boards. |
| Building | RT places once, LT removes once. LB / RB select slots. D-pad up opens inventory, down toggles paint, left opens rails, right opens the garage. X rotates. B undoes a creative edit on foot. |
| Shortcuts on foot | Hold View and press A to scan, B for camera, X to craft, Y for outfit, or D-pad up / down to save / load. View with right opens the guide, left changes a switch. |
| Garage | Left stick horizontal selects a class, vertical cycles modules. D-pad moves the cursor. RT / LT raise or lower. A fits, X removes, Y auto-fits, View undoes, B leaves and Start launches. Click the right stick for another bay or the left for mirroring. |
| Garage with LB held | D-pad orbits and zooms. A / B change shape / size. X rotates, Y colors, RB repaints the chassis. Click the left stick for balance, right for stacking. View starts a bare frame. |
| Driving | RT accelerates, LT brakes then reverses. Left stick steers. Right stick looks, click to recenter. RB changes chase distance. A brakes the rover, X boosts. A / B control lift or pitch in aircraft. Y exits. |
| Orbit | D-pad up selects a destination, right approaches and down docks. |
| Rail editor | RB changes track, X rotates, A lays it, LT snaps, RT switches, Y deploys. D-pad left / up / right / down add cargo / passenger / tanker / lumber. LB removes a car, View undoes track, left stick click repaints, B leaves. |
| Train | RT powers, LT brakes, X whistles, A switches points, Y exits. |

## First trip

1. Head down the avenue. Walk up to Nova outside the orange Repairs shop on the left and press **E**. Collect the three cyan power cells along the road.
2. Stand by a cluster of crystals near either flag and press **X**. Walk to the glowing mast just right of the launchpad and press **E** for 25 studs and a flag.
3. Press **E** beside the skiff on the round pad, or press **B**, **4**, **Enter** to launch your own. Hold **Space** until the orbital destination appears above 65 m. Release Space, cycle destinations with **O**, then press **Enter**. Let the skiff descend automatically. Space or Ctrl takes over vertical control.
4. **E** disembarks. Scan and activate each world's relay to earn four flags. You can return to Terra by the same route. F5 records all visited worlds together.

| World | Gravity | What to look for |
| --- | ---: | --- |
| Terra Port | 1.00 g | Blue-green ore, forest south, alpine mines north, canyons west and a river flowing east to the sea |
| Luna Outpost | 0.25 g | Basalt craters, cobalt veins and a dark sky |
| Pyros | 0.45 g | Red mesas, gold veins and a solar field |
| Aurelia | 0.60 g | Violet ore, luminous plants and a ringed planet |

There are three buildable orbital islands near **(30, −23)**, **(−37, −42)** and **(7, −67)** in X/Z coordinates. Approach a marker in the skiff and press **K** to dock. Exit in Creative to fly and build there. The local atmosphere and orbit share a grid. Selecting another world swaps the streamed terrain and starts an approach over its port.

## Field controls

| Input | Action |
| --- | --- |
| Mouse, WASD, Shift, Space | Look, move, sprint, jump or swim up |
| V, F, Space / Ctrl | Change perspective, toggle Creative jetpack, ascend / descend |
| E, X, U | Interact or board, scan, open the outfitter |
| U then 1–5 | Change suit color, helmet, visor, emblem and jetpack. U closes the outfitter |
| F6, C | Toggle Creative / Survival, craft eight parts from two ore |
| H | Cycle clear, rain and snow. The day lasts 15 minutes |
| Left / right mouse | Mine or remove a piece / place the hologram |
| I, Q or Tab | Open inventory. Search or select a category, then drag a part to a slot |
| R, T, G | Rotate around Y, X, Z |
| Wheel or 1–0 | Select hotbar slot. Shift+wheel changes color |
| Middle click / P | Sample a part / toggle painting |
| Ctrl+C, Ctrl+V | Copy placed pieces within six studs and eighteen plates of the target, paste as one group |
| Ctrl+Z, Ctrl+Y | Undo or redo in Creative |
| F5 / F9 | Save or load a checkpoint |
| F3, F8, F11 | Profiler, 15-second benchmark, fullscreen |

Building starts with a 2×2 brick. Hold **Alt** for individual stud offsets. The catalog retains 4×4 pieces. Try the masonry, grille, fluted post, bloom, ribbed panel and axle brick at the station, planters and cargo stacks. A stud is one horizontal unit. A plate is 0.4 units high and a brick is three plates. A shaped piece reserves its snapped footprint, including the empty portion of a slope. Arches have a passable opening. Target a door and use E to open or close it. Port foundations and the lowest terrain layer are protected.

Creative provides unlimited parts. Survival disables jetpack flight, blueprint duplication and undo. Mining yields ore, exposed veins also give crystals, and recovered parts return to inventory. The parked rover and skiff are free. A custom vehicle costs one crystal and one part per four attached components, rounded up. Falls can cost hearts. The checkpoint in `user://saves/frontier.sav` includes planet edits, the clipboard, vehicle plans, active vehicle, tracks, missions, outfit and inventory. A previous valid save is retained as `frontier.bak`. There is no autosave on ordinary exit.

## Vehicles

The starter rover is behind Supply on the right. **B** opens the workshop anywhere. Choose a part from the tray, left-click a face to mount, right-click to remove or middle-click to sample. Delete while piloting dismantles the active vehicle into debris. Select **1** rover, **2** bush plane, **3** speedboat, **4** skiff or **5** helicopter. The speedboat starts on the eastern river when it is streamed. Other plans launch from the pad when it is in range.

| Workshop input | Action |
| --- | --- |
| Arrows and Page Up / Down | Move the attachment point in studs and plates |
| A / D | Orbit the preview |
| J / Shift+J | Cycle functional modules forward / back |
| Q, Tab, C, R / T / G | Choose a building part, size, color and orientation |
| Space / Delete | Attach at the cursor / remove the nearest part |
| P | Attach the copied construction to the current plan |
| Shift+Backspace | Start from a bare frame |
| F | Fit the next group of factory modules |
| M / Z | Mirror modules across the centerline / undo a workshop change |
| Backspace | Restore the selected starter plan |
| V / Shift+V | Cycle the three independent saved bays for this vehicle class |
| L / Shift+L | Cycle seven chassis finishes |
| X / I | Stack a brick on a support / inspect balance and thrust |
| W / S / Home | Zoom in / out / reset the camera |
| Y | Redo a workshop change |
| Enter / B | Launch / leave workshop |

A plan supports 128 parts and needs a seat, propulsion and steering. For a first rover, select **1**, press **Shift+Backspace**, then tap **F** until all factory parts are fitted. Customize it with bricks and launch with **Enter**. Brake with **Space** or hold **S** to reverse. Use a Core, Lift and Jet for orbital travel. Place modules thoughtfully. The workbench allows overlapping or disconnected pieces on one rigid body. Mass and center of mass include each attachment. W/S applies thrust or reverse, A/D steers, Shift boosts equipped craft. Use Space/Ctrl for lift or descent. Planes need forward airspeed. The vehicles use assisted upright handling and terrain height sampling. One active vehicle is kept at a time. V changes chase distance when piloting.

## Rail

The starter locomotive is on the south side of Terra Port near **(−20, 24)**. Turn around at spawn and head southwest. **E** boards or exits, **W** accelerates, **S** brakes, **H** whistles and **L** changes the nearby turnout. Gold rails mark the selected route. The siding ends at a buffer. Redeploy with the track tool to restart there or on the loop.

1. Aim at a surface and press **N** to enter the track tool. **F** moves the starting point to your aim and **R** changes heading.
2. Use **Q** to select straight, left, right, climb or descent. **Space** lays a section and advances the cursor. Straights are four studs long. A turn has a four-stud radius. Ramps change elevation by one brick.
3. Start again at an existing joint with its original heading and lay a second outgoing section to make a switch. Routes are directional. Use **L** near the joint.
4. **K** deploys at the joint nearest the cursor. **1** adds cargo, **2** adds passengers, **3** adds a tanker, **4** adds lumber. **C** changes train paint, **Z** undoes unused track and **Delete** removes the last wagon. **N** returns to walking. The train supports up to eight cars.

## Graphics and validation

Forward+ defaults to VSync and a 60 FPS cap, FXAA, a 2048 shadow atlas, half-resolution SSAO, highlight glow and distant terrain haze. Godot offers two or four parallel shadow cascades. This project uses four cascades with three split boundaries. SSR is optional. **Esc** offers Low (10 chunks), Balanced (16) and High (16 with 2× MSAA), VSync On / Adaptive / Off, and a renderer restart. Switching renderer uses a separate resume checkpoint. A direct Mobile launch also works with `godot --path . --rendering-method mobile`.

Run these in the project root.

```sh
godot --headless --path . --quit
godot --headless --path . --script tests/run.gd
```

The suite exercises grid math, meshing, seam and worker behavior, collision, saves and backup recovery, all four worlds, powered vehicle handling, a skiff launch and landing, a complete rail lap, a switched siding, mission rewards and camera projection. Headless tests run without a graphics device.

For an Iris Xe measurement, use a standalone 1920×1080 window, Balanced, VSync On. Wait for **F3** to report Ready, then press **F8**. Repeat while flying across the landscape. F8 reports average FPS, 95th percentile frame time and peak draw calls. The goals are 60 FPS, fewer than 500 draw calls and less than 3 GB total RAM. Use Task Manager for working set. Godot's static allocation counter covers only part of process memory.
