# BrickFrontier • WorldFoundry Part 2

Branch `frontier-expedition` from `a31d3a5d`. Godot 4.8 headless. Preserve root AGENTS.md constants, save envelope and controls. F10 remains free.
Use `.agents/skills/{worldfoundry-recipe,brick-blueprint,collapse-and-snap,godot-verify}/SKILL.md`.
See `docs/foundry/{REPO_SNAP,API_CARDS,WORLD_INDEX,RECIPE_COOKBOOK}.md`.

## Contracts and runtime

- `foundry/contracts/{det_rng,world_events,nav_clearance,world_recipe,world_delta,structural_graph}.gd`. DetRng.stream(world_seed,district,id,salt) returns an isolated RandomNumberGenerator. NavClearance.reserve(kind,box), clear(box,exclude), route(id,points,stop_lines), blocked(pos).
- `foundry/foundry_loader.gd` FoundryLoader.read(path) → loader or null. chunk(index,size=12) → origin, theme, biome, heights, flora, lots, edges, tiles, tile_side. See `foundry/{terrain_field,edge_builder,wfc_solver}.gd` for height(x,z), sdf(point), segments(points,width,height) and solve(size,tiles,world_seed).
- `world/bricksburg_plan.gd` sample_height(x,z) is relative to 13.2. Water now −1.86. Street offset(x,z) is continuous. `src/world/parcel.gd` slope(t,color,kind,primitive) and shape(primitive,center,size,color,kind,angle) feed batches and matching tags.
- `foundry/{building_kit,variant_mutator,blueprint_cache,hlod_baker}.gd`. VariantMutator.mutate(hero,index,slot) → Dictionary. BuildingKit.build(p,h,center,size), mesh(primitive), split_x/y/z(box,count). BlueprintCache.index_parcel(p), lookup(chunk_id,ray_hit). HLODBaker.rebake(p,source,prefix,removed).
- `src/world/metropolis.gd` pick_ray(origin,dir,reach) → {parcel,structural_id,position,cell,normal}. `foundry/city_editor_bridge.gd` exposes break_at(hit), paint_at(hit,color), sample_at(hit), undo(), redo(), restore_block(i), save_data(), load_data(data), events, nav, drop and impact.
- `foundry/{collapse_solver,debris_pool}.gd` budgets 2048 visits/frame, 16 falling bodies, depth 2, 64 rubble chunks and 160 debris pieces. Two dirty parcels per frame. `worlds[0].world_delta` version 3. Older saves default to empty deltas. F5 save, F9 load, F7 shuttle, H weather, Creative Ctrl+Shift+R repair.
- `project.godot` globals u_time_of_day, u_night_glow, u_wetness, u_snow_cover. See `src/world/climate.gd` and `src/shaders/weather.gdshaderinc`.

## Hero catalogs

`data/hero_blueprints/<district>/catalog.gd` entries() and detail(p,hero,center,size). 37 building IDs plus one existing quest actor anchor.

- downtown • meridian, tideline, concourse, press, axis, exchange, orchard, riveter, kiln, airmail
- midtown • espresso, boulangerie, blue_note, odeon, treasury, folio, breakers, high_score
- residential • brick_apartments, victorian_bay, porch_duplex, corner_laundry, mansard_row
- hillside • columned_villa, glass_mansion, tudor_manor
- industrial • foundry_mill, container_terminal, fuel_spheres, substation, harbor_warehouse, active_yard, sawtooth_workshop
- cape_space • repairs, supply, rocket_launchpad, workshop_gate, nova_anchor

Proofs in `data/foundry/recipes/` are old_west_canyon_town.json, middle_zealand_village.json, luna_moon_base.json and alien_crystal_marsh.json. They generate chunk data, not playable destination scenes.

## Fixes and checks

| Area | Change | Evidence |
|---|---|---|
| Terrain | Graded road sections, tiered walls and aligned river | Grade samples, wall bounds, seam elevation |
| Park and shops | Reserved bands, raised signs and separate lamps | Registered intersections, duplicate transforms and foundation centers |
| Vehicles | Swept contacts, spacing, mixer details, mirrored digits | Street drive and save, crowd spacing, F7 round trip |
| Editing | Exact plane normals, oriented picks, city delta, restore | Live road paint, break, undo, redo, save and recovery |
| Lighting | Weather finish, daylight contrast, single fog | Shader sources and headless load only |

Godot 4.8 passed smoke, 1459 checks, city, foundry, crowds, street, shuttle and audit. Street warned of two ObjectDB instances on exit. A follow-up targeted test verified event delivery and full-span road closure after integration.

```json
{"city_resident_batches":474,"city_resident_tris":1171242,"coincident":0,"draw_calls":null,"duplicates":0,"failures":[],"floating":0,"grade_25cm":0.0375,"heroes":37,"overlaps":0,"radius":16,"recipe":"brick_city","regressions":true,"render_primitives":null,"static_peak_bytes":203110438,"tagged":329895,"voids":0,"wall_m":4.0}
```

Resident city MultiMesh counts exclude other scene geometry, culling and shadow passes. Draw calls <500, process RAM <3 GB, 1080p60 and sub-2 ms edit latency need hardware measurements. Static memory is the engine allocator peak. Capture via `godot -s tools/capture_views.gd` or xvfb-run with Compatibility. Output is user://foundry.png.
Coverage checks sample classified ground, registered clearances and exact duplicate transforms. They cannot detect all coplanar faces or visual clipping. Curved picks use oriented boxes. HLOD swaps are exclusive without a timed fade. Exercise large cascades and skyline changes in rendered play.

## Part 3 launcher

```text
Continue BrickFrontier frontier-expedition Part 3. Read AGENTS.md, docs/foundry/HANDOFF_P2.md and .agents/skills/*/SKILL.md. Preserve saves, F5/F7/F9/H and the Part 2 tests.
Use foundry/organic_foundry.gd OrganicFoundry.build(p,species,base,height,seed_value) in parks, NavClearance for 10× clutter, signage/boards for crisp billboards, vehicles/fleet for 14+ vehicles, crowd_system for lively sidewalks and climate for polished rain/snow.
Build FoundryStudio on F10 using FoundryLoader and city.editor. Capture the five reference views and profile actual draws, frame time, RAM and edit latency on Iris Xe at 1080p before claiming the budget.
```
