# BrickFrontier visual and gameplay audit

## What improved in this build

The highest-impact problems were visible during ordinary play. Empty vehicles still had heads, characters slid against walls, driving had little feedback from the surface, and the same small details appeared on neighboring shops. These issues were addressed before adding more geometry.

| Area | Finding and change | Remaining work for film-level presentation |
| --- | --- | --- |
| Character | Gait now follows actual travel. Added head and torso motion, turns, idle, landing compression, swimming, flight, hand reach and steering poses. Ten optional meshes load as a complete outfit. | Facial expression variants, hand contact on arbitrary builds, door and ladder choreography, and shot-specific animation. |
| People and transit | Eight street vehicle types exchange occupants at suitable curbs. Doors pivot, commuters sit and a new driver takes over. Drivers update on the same tick as cars. | Local actors have no lifelong schedules. Motorcycles retain a modeled rider. Train passengers still use station-local transfers. |
| Vehicle construction | Replaced solid cabin walls and panes with an open interior and a separate glass surface on the fixed body. Added an animated pilot to road seats. | Custom extremes of seat position, roof clearance and wheelbase need visual review. Fleet trim remains molded geometry. |
| Driving | Added axle contact and suspension filtering, surface and weather grip, combined lateral and longitudinal traction, grade loads, a 64-particle debris pool and a camera that anticipates bends. | The rigid body uses assisted handling and terrain samples. Wheel deformation, deformable crashes and independent suspension links remain out of scope. |
| Camera and sound | The chase view eases back after manual input. Four new sound layers respond to road speed, tyre scrub, rain and city or rail motion. | Full spatial mixing, varied recordings, Doppler, voice performances, music and authored camera blocking. |
| Architecture | Shop repetition, blank upper bands, overlapping displays and abrupt detail loss motivated trade-aware displays, seven façade motifs, better midrange frontage and more varied signage. | More district-specific silhouettes, bespoke landmarks, street-level interiors and authored long sightlines. |
| Nature and parks | Nine habitat patch recipes, oriented foliage, worker-local mesh templates, cherry blossom clusters, lamp details and lattice bridge rails. | Seasonal growth, richer shoreline transitions, wind-driven canopy animation and aquatic life. |
| Materials, water and sky | Four room masks, staggered evening lights, wet lane variation, rain films, coordinated river and ocean lighting, sunset and cheaper cloud sampling in reflections. | Rooms are simulated through windows. Reflected sky colors are approximations. True multi-bounce lighting and shot-specific reflections remain expensive. |
| Building, saves and destruction | Reused existing IDs and save schema. The compiler merges matching rectangular spans and respects shelf boundaries. Checked lot overlap rejection and existing editing tests. | Destruction operates on structural tags. A merged ornament does not become an independently simulated collection of loose studs. |
| UI and access | Existing ESC, graphics studio, inventory, builder and controller routes were regression tested. | Physical controller testing, accessibility options for motion and contrast, and a full small-screen review. |
| Performance and release | Night lighting reuses a nearby source list, refreshing after streaming or 16 m of movement. Static and moving lamps share one list. The private outfit is separate from public source. | Benchmark on the target laptop. Some headless tests warn about remaining ObjectDB instances at shutdown. Check long sessions for sustained growth. |

## Reusable building workflow

Use a theme pack for material swatches and roof rules. Add a flatten_pad stamp with radius at least 10 and choose a lot ID in a recipe. Read the recipe once, then call chunk with the floor of world X and Z divided by 12, including for negative coordinates. Pass each lot and its matching preloaded theme to emit_lot on a parcel. Supply the parcel origin when converting world positions. The helper reserves the footprint before emitting geometry. This is an authoring API. The four reference recipes are tested examples and do not replace saved worlds.

In foundry/shop_modules.gd, write rows from bottom to top. Use M for masonry, T for trim, A for enamel and a dot for air. Reuse an existing entry from patterns when stamping a motif. Keep adjacent colors identical where one longer brick is acceptable. The 19 patterns cover 820 occupied cells in 269 rectangles. This is a geometry count, not a measured reduction in model tokens or frame time.

## Evidence and acceptance criteria

- The Godot 4.8 core suite completed 1,603 checks with zero failures. The separate city survey traversed 210 parcels at three detail levels. The streetscape test counted 1,589 placements, 100 street models and 27 park lakes.
- The city audit counted 562,668 tagged instances and no reported duplicate, floating or overlapping instances. Its resident sample contained 498 batches and 1,656,228 triangles. The earlier sample was 498 batches and 1,606,764 triangles. The added detail has a geometry cost. Resident batches do not measure rendered draw calls.
- tests/city_motion.gd checks coverage, four themed environments, duplicate prevention, curbside operator change, departure, steering and dismount. It passed with and without the optional outfit.
- For release sign-off, compare the same 1080p route on Balanced with VSync on. Run F8 after streaming settles, then repeat at night in rain, in a crowded intersection, at a park and after editing a building. Record frame-time spikes, memory, draw calls, visible seams and input latency. The 60 FPS target needs approximately 16.7 ms per frame. Headless checks cannot establish GPU performance or film quality.
