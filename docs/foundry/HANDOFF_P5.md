# Bricksburg civic district and landscape

- From the Cape follow the eastbound avenue at Z 0. Go south into the sunburst plaza at X 720, Z 40. Town Hall is at X 720, Z 88. The Octan research campus and tower are one block east at X 840, Z 36–86. These are exteriors.
- Central Park spans X 1020–1140, Z 0–360. The central cascade and gazebo are in the middle block. Park water is decorative, with sculpted jets. Other gardens use stepped crossings, skiffs, orchards and brass orreries.
- Outside town, visit the western islands or the basins around (350, -996), (1956, 282) and (862, 955). Terrain uses seeded world coordinates, regional erosion, coastal falloff and biome vegetation. Existing buildings in regenerated areas may have different ground beneath them.
- Street assemblies use local brick transforms and one damage ID per assembly. Keep groups of ten in stable order in world/street_collection.gd so district palettes and saved damage match. Near props reuse the opaque parcel batch.
- tests/streetscape.gd compares geometry independently of color, checks support connectivity, and counts actual post-compaction near placements and architectural coverage. tests/planet.gd and the streetscape check run in Foundry verification.
- Existing save schema and shortcuts are unchanged. Static headless counts do not measure graphics hardware performance.
