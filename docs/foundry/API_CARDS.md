# API CARDS
Use explicit preload paths in foundry/contracts. DetRng.seed_for(world_seed,district,id,salt) seeds independent generators. NavClearance reserves AABBs in one coordinate frame. StructuralGraph stores lazy cell adjacency. WorldDelta.load_data accepts missing chunks.

## Runtime
- Parcel.shape(primitive,center,size,color,kind,angle) and slope(transform,color,kind,primitive) accept local metre coordinates. Set tag(id,material,root,bearing) before emitting a bay and clear it with tag("").
- BuildingKit.mesh(primitive) belongs on the main thread. BuildingKit.build(parcel,hero,center,size) emits worker-safe instance data. Positions include Parcel.rise once.
- Metropolis.pick_ray(origin,dir,reach) returns an empty dictionary on miss. A hit includes parcel, structural_id, position, cell and normal. Use normalized directions.
- city.editor.break_at(hit), paint_at(hit,color), sample_at(hit), restore_block(index), undo(), redo(). Track events on city.editor.events. Rebind when switching worlds.
- WorldDelta.save_data()/load_data(data) stores version 3 per Terra layout. StructuralGraph.add(id,box,mass,root,bearing,capacity,material,refs), link(a,b), remove(id).
- Collapse solver begin(graph,removed_id) then advance(remaining_visits) until true. Inspect islands and stress. Do not share a mutable graph between jobs.
