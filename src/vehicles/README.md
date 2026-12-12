# Vehicle systems

- `design.gd` defines starter plans, mass properties, functional modules and generated models.
- `bench.gd` edits a plan and incorporates copied construction parts.
- `craft.gd` drives a compound RigidBody3D with assisted steering, suspension, buoyancy, lift and orbital approach.
- `rail.gd` records directed track edges and their baked curves. Each bogie samples the path already taken by the locomotive, so changing a switch under a train keeps the trailing cars on the same route.

See the [field guide](../../README.md) for controls.
