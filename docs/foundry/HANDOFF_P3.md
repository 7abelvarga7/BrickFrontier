# BrickFrontier · WorldFoundry Part 3

Branch `frontier-expedition` uses gameplay baseline `4d4873f7` with the two following documentation commits retained.
Godot 4.8 stable. F5, F7, F9, H, save names, schema 2 and world delta 3 are unchanged.

## Controls and editing

- F10 opens FoundryStudio during play. F10, Escape or Close returns to play. The scene pauses while the overlay updates its counters.
- Dawn, Noon, Golden and Night set the climate clock. Clear, Rain and Snow use the existing weather system.
- Creative Repair Current Block uses the same repair history as Ctrl+Shift+R. The four previews report origin chunk lots, flora and tiles.
- The pilot and citizens use 0.62 scale, the drone 0.68. The player body is 2.25 m tall with 0.28 m half-width. Vehicle meshes use 1.12 scale except bikes and train.
- City picks carry a surface normal. The builder snaps the adjusted contact to the nearest plate grid, including the uphill footprint. Off-grid surfaces can still differ by about half a plate.
- A large slab cut stores local stud coordinates in broken_props under cut/<id>. The original is removed and the remaining rectangles replay from its transform. Road closures use local hits.
- The editor registers river masonry once per near or middle parcel before replaying edits. River lots bypass the regular garden generator.

## Bricksburg

- 210 parcels, eight districts and 3,024,000 m². Civic reservations total 770,496 m² (25.48%).
- Central gazebo, garden courts, quay seating, piers, layered broadleaf crowns and stepped pines. The tower core has more building lots.
- Roof details, glass links, elevated boards, banner mounts, storefront seating and street fixtures use existing batches. Upper and lower Daily News boards share a material.

## Verification

Godot 4.8 headless passed startup, 1,459 core checks, foundry, city, crowds, street and shuttle.
The audit and street checks passed after correcting cut history and the eighth billboard material.
Crowd samples ranged from 350 to 399. Street reported seven poster materials and 242 cars.
Focused probes covered the F10 controls, flat and sloped placement, three cuts in a single road, undo, redo and delta reload.

```json
{"city_resident_batches":522,"city_resident_tris":1374558,"coincident":0,"draw_calls":null,"duplicates":0,"failures":[],"floating":0,"grade_25cm":0.0375,"heroes":37,"overlaps":0,"radius":16,"recipe":"brick_city","regressions":true,"render_primitives":null,"static_peak_bytes":229935812,"tagged":346642,"voids":0,"wall_m":4.0}
```

522 resident city batches include off-camera geometry. Headless checks cannot establish visible draws, rendered quality, frame rate or total process RAM. Profile the full scene on Iris Xe at radius 16 before claiming the hardware targets.
