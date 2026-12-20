# Starlight integration · Godot 4.8

## Dependencies

main.tscn → Game → Stream, Port, HUD, Bench and Rail. Stream compiles terrain and settlement pages in WorkerThreadPool and installs geometry and collision on the main thread. Inventory and Bench use the shared catalog, meshes and thumbnails. Save schema v2 preserves legacy physical mount offsets. Existing saves use their original terrain profile.

## Headless checks

Run each with `godot --headless --path . --script tests/NAME.gd`.

| Suite | Result |
|---|---|
| run | 1,313 passed including building, survival protection, train, quests, five vehicle classes and planet travel |
| contracts | 1,041 passed including legacy worlds, garage plans and JSON |
| planet | 83 passed |
| meshes | 84 IDs at three levels, variants, thumbnails and trees passed |
| workshop | Passed |
| sites | No overlaps. Station connects to both bridges, entrance, atrium and both mezzanine landings |

At radius 16 the spawn survey loaded 68 terrain pages and 32 nearby stud batches. The building pages had 258 mesh batches, 1,551 merged boxes and 106 buried pieces culled. The busiest building page had 534 boxes against the initial target of 256. Batches do not measure screen draw calls.

## Starlight Observatory and gardens

Terrace X −48 to 47, Z 48 to 143, ground plate 33. Walk south from the station crossing at X −8. 4,322 installed pieces, 44 canonical part IDs and 16 colors.

| Color ID | sRGB | Pieces |
|---|---|---:|
| 2 | #ff7210 | 8 |
| 3 | #ffd029 | 679 |
| 5 | #009b48 | 61 |
| 6 | #20c4dc | 573 |
| 7 | #095dcd | 416 |
| 8 | #8844c6 | 7 |
| 9 | #faf9f2 | 267 |
| 12 | #159643 | 182 |
| 14 | #08674e | 178 |
| 16 | #c87744 | 6 |
| 17 | #f3cb84 | 238 |
| 18 | #b2bbc8 | 126 |
| 19 | #626f84 | 484 |
| 20 | #6e3a23 | 80 |
| 21 | #ffe1a7 | 911 |
| 22 | #a92431 | 106 |

## Hardware checks outstanding

On Windows with the Nova Lite, verify inventory focus, workshop picking, trigger separation, transparent surfaces and shadow stability. At 1080p Balanced use F3 and F8 at the station, garden and dome to check draw calls, frame times and memory. No graphical display or physical controller was available for these checks.
