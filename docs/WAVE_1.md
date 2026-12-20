# BrickFrontier · Wave 1 contract

Design baseline [94dd9c1](https://github.com/7abelvarga7/BrickFrontier/commit/94dd9c16f8356e898a94d5acbfa251891c8ba282), frontier-expedition. Only the lead acts in this wave. Paths below are repository relative. Proposed interfaces are specifications, not shipped APIs.

## Evidence and boundary

Godot 4.8 stable is installed. project.godot declares 4.3 Forward Plus and main.tscn boots src/core/game.gd. Keep strictly typed GDScript and Mobile fallback. The tracked source tree matches GitHub. No screenshots were included with this brief or tracked as PNG/JPG, so only source geometry is audited.

Keep the existing scene, input dispatch, expedition, rail graph, storage, active vehicle and stream. No new autoload. No dependency from catalog to rendering, physics or UI. Static contracts are preloaded by path. The lead supplies the shared core definitions before parallel consumers start. New components call existing adapters through the lead's integration changes. Owners never patch each other's files.

## 1 · Shared grid, identity and save boundary

- src/core/grid_coords.gd delegates to src/core/grid.gd. Canonical Vector3i is (stud X, plate Y, stud Z), +Y up, forward −Z. UNIT=(1,0.4,1), BRICK_PLATES=3, DEFAULT_SPAN=2, DEFAULT_SIZE=4. Default brick 2×3×2 cells. Terrain surface is the first empty plate. Integer coordinates denote the minimum corner of a rotated bounding box. Half-open extents. A centered mesh uses anchor × UNIT + rotated physical bounds / 2. Never multiply vehicle transforms, player positions, distances or gravity by two.
- to_world(at:Vector3i)->Vector3, to_cell(p:Vector3)->Vector3i via Grid.plate_at, terrain_origin(at:Vector3i)->Vector3i rounds X/Z down to even including negatives, preserves Y. Grid.base alone converts plates to old brick layers. Preserve CHUNK=12, GROUP=4, PAGE=48, centered boundaries −24 and +24, 64 brick layers = 192 plates. Keep rail segment length/radius 4 studs and rise 3 plates. Free builds snap to one stud or plate, terrain stamps to 2×2. Air 0 and unknown −1 belong to terrain samples only.
- rotation is an integer 0–23. Enumerate orthogonal signed axes in order +X,+Y,+Z,−X,−Y,−Z. For each X then each perpendicular Y in order use basis columns X,Y,X cross Y. Identity 0. Rotate in physical space. Round occupied extents outward by cell pitch and preserve exact geometry. Compute nonrectangular masks for stairs, arches, corners and open doors. Mirror anchor and orientation explicitly, never store a reflected basis.
- src/core/brick_catalog.gd exports get_part(part_id:int)->Dictionary, legacy_id(kind:int,size:int)->int, module_id(key:String)->int, ids(category:int)->PackedInt32Array. Immutable record fields id:int, label:String, category:int, extent:Vector3i, kind:int, size:int, module:String, mass:float, flags:int. Absent kind/size = −1, absent module = empty. Flags WORLD=1, VEHICLE=2, STUDS=4, CLEAR=8, EMISSIVE=16, MOVING=32. Category IDs 0 basic, 1 shaped, 2 architecture, 3 nature, 4 detail, 5 mechanics, 6 flight, 7 marine. Color IDs use src/world/palette.gd, 1–22, 0 reserved. Preserve the first ten swatches, separate chassis finish 0–6.

### Stable catalog IDs

Each row lists increasing IDs left to right. IDs are independent of legacy kind indices. Sizes in the first three rows use the exact legacy order 1×1, 1×2, 1×3, 1×4, 2×2, 2×3, 2×4, 4×4.

| IDs | Category | Parts |
|---|---|---|
| 1–8 | 0 | Brick in each size, default 5 |
| 9–16 | 0 | Plate in each size |
| 17–24 | 0 | Smooth tile in each size |
| 25–27 | 1 | Slope, inverted slope, wedge |
| 28–31 | 2 | Arch, pillar, fence, door |
| 32–34 | 2 | Window, light, glass |
| 35 | 3 | Crystal |
| 36–38 | 2 | Masonry, grille, fluted post |
| 39 | 3 | Bloom |
| 40–41 | 4 | Ribbed panel, axle brick |
| 42–45 | 1 | Corner, stairs, cylinder, cone |
| 46–49 | 4 | Ladder, pipe, elbow, vent |
| 50–53 | 3 | Grass tuft, rock, leaf spray, blossom branch |
| 54–59 | 4 | Crate, rail, cargo pallet, banner, baluster, nozzle |
| 60–66 | 5 | Frame, Seat, Drive, Steer, Spring, Lamp, Boost |
| 67–71 | 6 | Wing, Tail, Prop, Jet, Gear |
| 72–74 | 7 | Hull, Rudder, Screw |
| 75–79 | 6 | Lift, Gyro, Core, Leg, Rotor |
| 80–83 | 5 | Cockpit, free wheel, cargo hold, coupler |
| 84 | 7 | Pontoon |

IDs 25–41 map to legacy kind = id − 22. Default size index 4, with Parts.make dimension overrides intact. For non-default size s of these families, alias ID = 1000 + 8 × kind + s. Always canonicalize s=4 to the base ID. Preserve HEIGHTS and masks in src/building/parts.gd. Do not count aliases, recolors or rotations as new landmark variety. IDs 42–59 have extents in order (X,Y,Z): 2/3/2, 2/3/3, 1/3/1, 1/3/1, 2/9/1, 1/3/1, 2/3/2, 2/1/2, 1/2/1, 2/3/2, 2/1/2, 3/3/1, 2/5/2, 2/1/4, 4/1/2, 2/6/1, 1/3/1, 1/1/1. IDs 60–79 map by exact Design.MODULES order, retaining MASS and existing tuning. Drive and Steer are driven and steering wheels. Prop is an air propeller, Screw a marine propeller. Use local mesh bounds rounded out to cells for module envelopes, with explicit mounting sockets. Cockpit supplies a covered seat, free wheel rolls passively, cargo adds payload mass, coupler is an attachment socket, pontoon adds displaced volume. Decorative rail 55 never modifies routing.

### Blueprint transport and migration

src/core/blueprint_schema.gd provides validate(doc:Dictionary)->PackedStringArray, encode(doc:Dictionary)->String, decode(text:String)->Dictionary. UTF-8 JSON interchange example:

```json
{"version":2,"kind":"structure","id":"port.step","planet":0,"origin":[-8,33,40],"parts":[{"uid":1,"part_id":5,"color_id":9,"at":[0,0,0],"rotation":0,"state":{}}],"sockets":[{"name":"path","at":[0,0,2],"normal":[0,0,1]}],"landmark_protected":false}
```

All shown keys required. Parts and sockets are local to origin. Normal is a signed unit axis. Kinds structure, vehicle, settlement, landmark. Vehicle additionally requires class_id 0–4 in Design.NAMES order, bay 0–2, finish 0–6 and at most 128 parts. Vehicle origin is local zero. State permits open:bool for doors and legacy_offset:[float,float,float] for migrated mounts only. Require unique positive uid per document, known part/color/rotation IDs, integral triples, finite values, schema version and valid references before mutation. Reject invalid imports atomically with reasons. Convert integral JSON floats explicitly. Hotbar is exactly ten {part_id,color_id,rotation} records plus selected index 0–9. External keys 1…9,0. Default first slot 5,1,0.

src/core/migrate_v1.gd exposes upgrade(state:Dictionary)->Dictionary. Keep src/core/archive.gd binary envelope FORMAT=1 and hash check. New payload schema_version=2. Missing version means v1. Deep-copy once, reject newer versions, preserve original backup until reload validates, and make repeat conversion a no-op.

1. Existing part.at, clipboard anchors, rail nodes and cursor already use plates. Translate kind, size, color and turn without changing anchor. A 4×4 brick stays one ID 8 with its original UID or a stable assigned UID. Never split a player part or multiply its footprint. Keep shape/open state. Convert all world snapshots, not just the current world.
2. Terrain edits are per stud column and brick-layer Y. Map each old edit including air to three plates at 3y…3y+2. Never expand one edited column horizontally. Legacy 4×4 generated stamps subdivide at offsets (0,0),(2,0),(0,2),(2,2) without duplicating drops or moving surfaces. Retain the old generation profile for legacy worlds lacking a visited-page manifest. Sample old heights and flora before subdivision, then replay edits, authored parts and removed generated UIDs. New worlds use generation v2. Never flatten over old builds or tracks. Skip conflicting sites with a diagnostic.
3. Preserve player and craft transforms, orbital docks, quest state, stock, coins, active plan, parked bays, active vehicle design, rail trail and paint. Workshop pos is a physical center. Subtract the rotated half-bounds and socket offset before rounding to an integer anchor. Preserve the residual in legacy_offset for exact reconstruction until deliberately remounted. Keep fractional visual pivots separate from integer occupancy. Do not apply a second unit conversion to Terra Port prop centers.

## 2 · Agent contracts and single-writer paths

Each owner supplies focused typed implementations. Lead integrates existing files only in Wave 4. Interfaces use Godot types. No worker accesses nodes, rendering servers, shared mutable resources or the event bus.

| Owner | New paths and required calls |
|---|---|
| 1 Lead | Shared files above plus src/core/planet_manifest.gd, src/core/event_bus.gd, tests/contracts.gd and docs/WAVE_1.md. Sole integration writer of existing scripts, shaders and tests/run.gd. |
| 2 Mesh | src/assets/bricks/brick_meshes.gd mesh(id:int,lod:int)->ArrayMesh, src/assets/bricks/plastic.gdshader, src/assets/bricks/foliage.gd tree(style:int,at:Vector3i,seed:int)->Array[Dictionary], src/ui/thumbnail_baker.gd request(id:int,color:int)->Texture2D. |
| 3 World | src/world/planet_generator.gd generate(planet:int,page:Vector2i,seed:int,edits:Dictionary)->Dictionary, src/world/chunk_mesher.gd compile(data:Dictionary)->Dictionary and install(data:Dictionary,parent:Node3D)->Node3D, src/world/chunk_collider.gd merge(cells:Dictionary)->Array[AABB], src/world/biome_defs/biomes.gd. |
| 4 Places | src/world/settlements/generator.gd plan(planet:int,seed:int)->Array[Dictionary], src/world/settlements/foundations.gd, roads.gd, stations.gd in same directory, data/blueprints/settlements.json. Wave 3 only adds prestige_landmark/ under that directory. |
| 5 Building | src/ui/inventory/inventory.gd, src/ui/hotbar/hotbar.gd, src/ui/hud_layout.gd, src/gameplay/world_builder.gd. Inventory.bind(slots:Array[Dictionary])->void and WorldBuilder.apply_edit(change:Dictionary)->bool. |
| 6 Workshop | src/workshop/workshop.gd, orbit.gd, picking.gd, tray.gd, overlays.gd, connectivity.gd, debris_pool.gd in same directory, src/vehicles/vehicle_assembler.gd compile(plan:Dictionary)->Dictionary and install(body:RigidBody3D,spec:Dictionary)->void. |

**Dependencies.** 2 consumes catalog and grid. 3 consumes 1, cached meshes from 2 at install and immutable site plans from 4. 4 emits schema records and pad requests without calling 3. 5 and 6 consume 1 and thumbnails from 2. Lead binds 5 to existing Builder and 6 to Bench, Design and Craft. Never create a second active body, save manager or input loop.

src/core/event_bus.gd is a per-game Node attached by Game._ready. Main-thread notifications only, emitted once after a successful transaction. Keep existing Builder.changed and HUD signals via adapters.

```gdscript
signal slot_selected(index: int, slot: Dictionary)
signal edit_committed(planet: int, cells: Array[Vector3i], undo: bool)
signal page_ready(planet: int, page: Vector2i, revision: int)
signal plan_changed(class_id: int, bay: int, stats: Dictionary)
signal vehicle_ready(body: RigidBody3D)
signal planet_changed(previous: int, current: int)
signal thumbnail_ready(part_id: int, color_id: int, texture: Texture2D)
signal landmark_audited(site_id: String, unique_ids: int, instances: int, boxes: int)
```

- Cache white centered geometry by (part_id,lod), instance tint in linear space. LOD 0 rounded studs and inset faces, 1 simplified studs, 2 filtered surface detail. Keep contact planes exact. Cache thumbnail by (part_id,color_id) and signal completion after rendering. Replace port conifers with stacked studded boughs.
- WorkerThreadPool result keys planet, page, revision, cells, instances, boxes. Cells map Vector3i to occupied UID, with separate immutable part records. Instances group by mesh ID, material and LOD with Transform3D and Color. Boxes are page-local physical AABBs merged X then Z then Y across equal solid masks. Retain a neighbor halo, remove only completely enclosed opaque geometry, never remove collision because of visibility. Install MultiMeshInstance3D batches and one StaticBody3D per collision page on main thread. Discard stale generations. Keep existing distant greedy surface fallback to cap draws. Use the same masks for Stream.solid, controller, vehicle and building queries.
- Edit change holds before and after arrays of part records, planet, and mode place/remove/paint. Validate occupied mask, protection, player intersection and inventory costs before updating. Keep one undo history. Inventory search, tabs, draggable thumbnails, swatches, eyedropper and controller focus use the same slots. Reserve 32 logical px margins and clamp projected labels. Never pass UI clicks through to placement.
- Workshop picks the nearest visible oriented part face. LMB places, RMB removes, MMB samples, R rotates. Mirror plane X=0 reflects the full footprint. Deduplicate centerline mounts. Undo paired edits together. Show mass, thrust and lift centers, highlight disconnected components by socket traversal from frame, and keep old plans editable. Compile mass, weighted center, inertia including parallel-axis terms, compound shapes, wheel, thrust, lift and buoyancy mounts on one existing Craft. Use pooled debris only on destruction. Save all 15 bays.

## 3 · World manifest and reserved land

src/core/planet_manifest.gd provides planet(id:int)->Dictionary. Required fields id:int, name:String, gravity:float, vein:int, biomes:Array[int], seed:int, generation:int, hub:Vector3i, sites:Array[String]. Seed comes from the save or existing generator default 91371. Hub [0,33,0]. Keep existing four destinations and five required biome families separate. Preserve existing regional codes meadow 0, wood 1, alpine 2, dunes 3, coast 4. Append crater 5, crystal lava 6, bio-swamp 7, archipelago 8.

| ID | Name | Gravity | Vein | Regions and site |
|---|---|---:|---:|---|
| 0 | Terra Port | 1.00 | 6 | 0,1,2,3,4 · temperate port, Canyon Outpost, Alpine Lodge |
| 1 | Luna Outpost | 0.25 | 7 | 5,2 · crater research station |
| 2 | Pyros | 0.45 | 3 | 3,6 · volcanic Crystal Citadel |
| 3 | Aurelia | 0.60 | 8 | 7,8 · bio-swamp island village |

Site records add pad:[x,z,width,depth], surface_plate:int, paths, tracks and markers to a structure blueprint. Paths are polylines of integer anchors. Tracks use start, heading, piece from Rail.link. Markers use id, at and quest string. Resolve sites once by seed, cut terrain and suppress foliage before placement, fill down to solid ground, then add paths and station loops. Keep Nova as people[0]. Do not let a village train replace the starter trail.

### Terra Port survey in half-open X/Z bounds

Existing ground is 11 bricks or 33 plates, world Y 13.2. Preserve spawn (0,13.2,15.5), shop centers (±10.5,−1), skiff (0,−14), rover (8,−7), beacon (9,−16), quest pickups (−3,8),(3,0),(−3,−7) and station shelter [−20,−12)×[16,20). The rail centerline runs from (−20,24) around X/Z ±24. Siding starts at (0,24), turns to (4,28) and ends at (4,36).

- Reserve Terra only Rect2i(-48,48,96,96), deck surface 33 plates, six-stud exterior grading border. Garden spans the site. Hall and towers [−30,30)×[84,132), entry (0,33,84), fountain center (0,33,66), bypasses X=±12. Cap roof equipment below plate 148. No existing orbital island overlaps. Keep south bank above water. Exclude new groves, caves through footings and village plots.
- Route along the existing avenue to (0,33,20), west to (−8,33,20), south across the straight at (−8,33,24), continue to (−8,33,40), then bend to (0,33,48). Four-stud path centered on those points. Station spur connects at (−12,33,20). In the rail strip Z 21…27 use only flush ground tint and no new collision, uprights or raised tiles. Keep the track, switch and train clearance intact. Existing avenue already serves both shop fronts and launchpad.
- Wave 3 starts only after catalog, meshes, city pads and collision are verified. Agent 4 owns src/world/settlements/prestige_landmark/{plinth_and_stairs,grand_hall_and_wings,dome_and_spires,interior_hall,garden_grounds_and_water,garden_structures_and_flora,landmark_orchestrator}.gd. landmark_orchestrator.build(seed:int)->Dictionary returns one landmark schema. Keep moving orrery separate from static batches. Default landmark_protected=true blocks destructive survival actions including paint and terrain undercut, allows Creative inspection and edits. Persist removals by stable site ID and UID.
- Wave 3 gate requires a sorted runtime histogram of at least 40 distinct placed canonical IDs, palette table, grounded pads, unobstructed door, staircase, atrium, mezzanine, bridge and promenade traversal. Count actual geometry, never planned inventory. No runtime count is claimed in Wave 1.

## 4 · Integration gates

1. Lead replaces 4-stud assumptions together in src/core/grid.gd, src/building/builder.gd, src/world/terrain.gd, src/world/port.gd and src/shaders/abs.gdshader. Keep legacy terrain generator accessible. Do not change Grid.UNIT or existing rail lengths. Check negative pages, halos, correct mine area, old 4×4 stacking and no double conversion after two saves.
2. Wire src/world/stream.gd and src/world/mesh_job.gd to page generation and collision. Wire src/core/game.gd, src/ui/hud.gd and src/core/pad.gd to new tools. Preserve src/core/expedition.gd, src/vehicles/rail.gd, bench.gd, design.gd and craft.gd behavior through adapters. Verify controller focus and UI margins.
3. Test old and new saves, all worlds, five vehicle classes, bay switching, copied builds, train lap and siding, Nova, all three cells, scan and beacon, orbital travel and both protection modes. Run godot --headless --path . --quit and godot --headless --path . --script tests/run.gd.
4. Profile 1080p Balanced, radius 16, Iris Xe and 16 GB RAM. Target 60 FPS, fewer than 500 draws and under 3 GB RAM including garden. Report visible batches, active boxes, page build time and frame percentiles at station, stairs and dome. Start with a 120-draw site allowance and 256 merged boxes per active site page. These are engineering budgets, not measured results.
