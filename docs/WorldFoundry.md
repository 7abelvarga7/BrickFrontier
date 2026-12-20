# WorldFoundry | Part 1 → Part 2 handoff

Godot 4.8 stable. F7 enters Bricksburg. X east, −Z north. Heights are relative to world Y 13.2 m except absolute Nova and orbital positions. The district grid indexes the streamer. Local coordinates start at each north-west corner.

## Runtime interfaces

- `foundry/theme_pack.gd` ThemePack : Resource. id:StringName, palettes:Array[Array[String]] (district × hex swatch), brick_finishes:Dictionary(abs,roof,stone → float), roof_rules:PackedStringArray, flora:PackedInt32Array, props:Dictionary(String→Array[String]), road_finishes:Dictionary(asphalt,sidewalk,paint,divider → hex String), ad_atlas:PackedStringArray, vehicles/citizens:PackedInt32Array. wall(district:int,seed_id:int)->String, complete()->bool. `data/themes/{bricksburg,old_west,middle_zealand,cape_space,pirate_cove}_theme.tres`.
- `foundry/socket_system.gd` SocketSystem : RefCounted. Kind 0–11 SIGN_SLOT, AWNING_SLOT, BALCONY_SLOT, ROOF_SLOT, CHIMNEY_SLOT, FIRE_ESCAPE_SLOT, BANNER_SLOT, BILLBOARD_SLOT, LIGHT_MOUNT, FLOWERBOX_SLOT, ALLEY_CLUTTER, INTERIOR_ANCHOR. socket(kind:Kind,local:Transform3D,span:Vector3)->Dictionary{kind,local,span}; fits(slot:Dictionary,kind:Kind,size:Vector3)->bool; snap(parent:Transform3D,local:Transform3D,plug:Transform3D=Transform3D.IDENTITY)->Transform3D.
- `foundry/atlas_foundry.gd` AtlasFoundry : RefCounted. bake()->Dictionary{abs,rooms,roads,facade: ImageTexture}; abs 64² RG slope B roughness, others 128² 2×2 tiles, roads [divider,crossing,curb,tactile] row-major. bind_city(materials:Dictionary)->void takes brick,facade ShaderMaterials. `assets/shaders/finish.gdshaderinc` converts swatches.
- `foundry/day_night_rig.gd` DayNightRig : RefCounted. configure(env:Environment), apply(env:Environment,sun:DirectionalLight3D,elevation:float,day:float,cover:float,lunar:bool)->Phase [GOLDEN_HOUR,DAYLIGHT,BLUE_HOUR,NIGHT].
- `foundry/terrain_sculptor.gd` TerrainSculptor, `foundry/urban_planner.gd` UrbanPlanner, `world/bricksburg_plan.gd` BricksburgPlan.
- `UrbanPlanner.parcel(i:Vector2i,grid:Rect2i,bounds:Rect2i,inset:int,district:int,theme_id:String,use:String,height_tier:int,elevation:float) -> Dictionary`. `BricksburgPlan.parcel(i:Vector2i)` fills `{index:Vector2i,district:int,theme_id:String,bounds:Rect2i,lot:Rect2i,street_edge:Vector2i,corner:bool,l_wing:bool,height_tier:int,neighbors:Array[Vector2i],variant:int,use:String,pocket:Rect2i,elevation:float}`. Bounds and lot absolute, pocket local (12,52,96,16) around 8 m alley for non-highway lots, otherwise empty. Variant 0–7, neighbors cardinal, height tier in storeys, uses lot/park/river/switchback/fountain/market/bluff.
- `BricksburgPlan.sample_height(x:float,z:float) -> float` world X/Z in metres, relative to Y=13.2, zero outside city. `classify(x:float,z:float) -> String` for surface reservation.
- District IDs DOWNTOWN 0, MIDTOWN 1, OLD 2, HILLS 3, INDUSTRY 4, PARK 5, HIGHWAY 6, CAPE 7. X/Z/width/depth in metres. City (60,-840,1800,1680), 15×14 blocks of 120 m, 104×104 m lot at 8 m inset. Cape (-48,-48,108,96), Nova XYZ (-5,13.38,4.2), Central Park (1020,0,120,360), river (1140,-840,120,1680) X=1200+15sin(πZ/240) radius 25–43, water −4 bed −12. Fountain block (3,10), market (4,10), bluff (6,2), hill passes (3,1),(6,1),(12,1). Civic reservation 810,688 m² (26.81%).
- Updated src/core/city_contract.gd, src/world/elevation_map.gd, src/world/terrain.gd. Replaced fixed district and legacy grade formulas.
- New foundry/retaining_wall_builder.gd RetainingWallBuilder, foundry/bridge_tunnel_builder.gd BridgeTunnelBuilder, foundry/transit_builder.gd TransitBuilder and world/infrastructure_runner.gd InfrastructureRunner. Each exposes static build(p:RefCounted)->void (Parcel, rise=0). Updated src/world/roads_city.gd retains surface streets, switchbacks and a single fountain, replacing duplicate roundabouts. Elevated decks, rail, quays and arches moved to builders. No DEPOT signs.
- World X/Z metres, Y relative to street datum. Streets ±6, curb to ±8, tops grade +0.22/+0.38, west stairs local z56..64 x8..8+2*flights. Fountain (480,420), radius 15 lane. Tunnel passes (3,1),(6,1),(12,1) local x48..72 z24. Ramp cuts row 6 columns 0/4/10/14 local x8..112 z40..48 & 72..80.
- Main highway +24 x60..1860 z=-60 ±13, returns x60/1860 ±11 z=-840..-60 and z=-840+BricksburgPlan.north_bend(x) ±11. Upper deck z=-60+BricksburgPlan.skyway_bend(x) ±4.5 x180..1740, +34 between x300..1620 with 120 m transitions. North exits x600/1560→624/1584 z=-851..-949.4 half-width 8.64. Twin rail tops +26 on rounded rectangle x180..1620 z0..240 r20, offsets ±2.5. Stations in rows 7/9 columns 2/6/8/11 local x74..102, stairs x8..74, reserve ±8.25 from centreline and up to +31.25.
- `world/civic_spaces.gd` CivicSpaces.build(p:RefCounted) runs after infrastructure with rise set to terrace height. North return swings up to 32 m north. Upper highway swings ±3.8 m. Both functions take x:float and return float. Keep street clearances on both sides of every block boundary.
- Ground IDs 0–10 in order are road, sidewalk, plaza, park, garden, courtyard, alley, rail, water, lot, retaining_wall. Classify the projected ground independently from elevated deck reservations. The grade sampler describes the substrate, not the top of an overpass. Use the collision layer for travel. The bluff pad is +61.2 m and its finished surface reaches +62 m. Orbit starts at world Y 800 m.
- Keep the Cape hub west of the first parcel. North faces Middle Zealand, south Old West, east Forest of Obsolete Products and southeast Technic Mecha Mine. These are border directions, not additional playable cities.

## Existing files updated

- project.godot
- src/core/city_contract.gd
- src/core/game.gd
- src/core/grid.gd
- src/npcs/crowd_system.gd
- src/player/controller.gd
- src/shaders/abs.gdshader
- src/shaders/firmament.gdshader
- src/shaders/water.gdshader
- src/vehicles/craft.gd
- src/world/architecture.gd
- src/world/climate.gd
- src/world/elevation_map.gd
- src/world/facade.gdshader
- src/world/masonry.gdshader
- src/world/metropolis.gd
- src/world/parcel.gd
- src/world/parks/garden.gd
- src/world/roads_city.gd
- src/world/stream.gd
- src/world/terrain.gd
- src/world/traffic.gd
- tests/planet.gd
- tests/shuttle.gd

## Retirement and verification

Removed the duplicate fountain circle, overlapping lot-wall skirts and old independent stair geometry. The district and elevation adapters delegate to BricksburgPlan. Bridges, monorail, highway and retaining walls no longer live in the surface road generator. The sky shader owns the ringed planet. No existing source files were deleted.

Run `godot --headless -s tests/foundry.gd` and `godot --headless -s tests/city.gd`. The first checks five themes, atlas reuse, sockets, height and orbit bounds, all 210 neighbor sets, civic allocations and 336,000 classification samples. The second builds all three detail levels. These tests do not measure graphics performance or pixel coverage.
