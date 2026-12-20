# RECIPE COOKBOOK
Read data/foundry/recipes with WorldRecipe. Use unique IDs, deterministic seeds, compact stamps and theme-specific rosters. Keep stamp coordinates in metres. Validate before invoking FoundryLoader.

Use res://foundry/foundry_loader.gd. Pass a validated dictionary to new, or call read(path) and check for null.
Each recipe specifies id, biome, theme, seed, stamps, flora, lots and tiles. Set theme to the filename prefix in data/themes.
Each stamp uses kind, x, z, radius and height. Radius must be positive. Flatten pads select lot anchors. Append flatten_pad after large-scale relief.
Use rolling_hills or mesa_plateau for relief, lake_basin or river_canyon for water, impact_crater or volcano_caldera for bowls, coast_beach for shoreline.
Use field.sdf(point) for arch_rock and cave_tunnel. Negative values denote solid material.
chunk(Vector2i.ZERO,12) returns a shared-border 13 × 13 height lattice, a WFC layout, lot anchors, edge segments and flora. Consume these as data in the target world.
Use tests/foundry_regression.gd and tools/foundry_audit.gd to check deterministic output. See the four JSON examples in data/foundry/recipes.
