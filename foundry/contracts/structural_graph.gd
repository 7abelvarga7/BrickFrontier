class_name StructuralGraph
extends RefCounted

var nodes:Dictionary={}
func add(id:String, box:AABB, mass:float, root:bool, bearing:bool, capacity:float, material:String, refs:Array=[])->void:
	nodes[id]={"cell_id":id,"aabb":box,"mass":mass,"is_support_root":root,"is_load_bearing":bearing,"column_capacity":capacity,"material_class":material,"neighbors":[],"mesh_refs":refs}

func link(a:String,b:String)->void:
	if a==b or not nodes.has(a) or not nodes.has(b): return
	if b not in nodes[a].neighbors:
		nodes[a].neighbors.append(b)
		nodes[b].neighbors.append(a)

func remove(id:String)->void:
	if not nodes.has(id): return
	for other:String in nodes[id].neighbors: nodes[other].neighbors.erase(id)
	nodes.erase(id)
