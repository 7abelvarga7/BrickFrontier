# City workshop and M1

Press Esc or controller Start during play. Tools and travel includes Inventory, Vehicle workshop, Track builder, Outfitter, Guide, the shuttle and performance tools. World and saves lets you start a fresh session or reload the last save. Saving a fresh session replaces the single save slot. F10 opens Advanced graphics. Try the Amber grade at Golden time, then adjust the Sun azimuth, cloud cover and halo. Esc cancels a graphics preview.

## Getting around

Take F7 to Bricksburg, walk west to the blue lift near X 868, Z 7 and use E or Y. Board from the platform during an eight-second stop. Press E or Y in motion to request or cancel the next exit, or at a station to step off. Use the lift to return to the street. Saving aboard records the last platform. Eight trains share one loop with eight stops in both directions. Passenger exchanges are local animations. Pedestrians walk connected blocks and pause before turning at barriers.

## Workshop

Open B and choose Road models. This replaces the active rover bay and supports undo. There are four custom designs, the original rover and twelve city fleet templates. Shift + left click paints a piece. Middle click samples, right click removes, F restores missing parts, Z undoes. The cap is 256 items. A wheel and its hub form one mechanical module. Traffic continues to use instanced meshes. Taking over a street vehicle instantiates the corresponding editable design with live suspension and spinning wheels. The road picker loads a factory copy and leaves other bays intact.

## Authoring

- Define a storefront display in foundry/shop_modules.gd as bottom-up ten-character rows. A dot leaves air. The palette uses swatches from the uploaded colors.csv. Each cell is half a stud wide and one plate high. Adjacent runs of the same swatch produce one part. Geometry inherits the shop damage tag and stays in the near brick batch.
- Add a profile once in src/assets/bricks/profiles.gd and register its family in src/core/brick_catalog.gd. The 24 new families occupy IDs 2000 through 2191. Keep profile order stable. Terrain workers and inventory meshes consume the same geometry callbacks.
- Edit src/vehicles/fleet/road.gd or fleet/special.gd for street designs. The recording kit in fleet/road_plan.gd converts box and drum calls into pickable items with individual bounds and paint. Keep the low wheels and frame identifiable. Run tests/workshop.gd after changing mounts.
- Run a focused check with godot --headless -s tests/transit.gd or substitute launch, meshes, workshop, street or studio. For performance comparisons use the same camera and preset with F8. Headless measurements skip GPU draw calls.
