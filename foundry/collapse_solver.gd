extends RefCounted

const Graph:=preload("res://foundry/contracts/structural_graph.gd")
const MAX_BFS_VISITS_PER_FRAME:=2048
const MAX_DYNAMIC_CLUSTERS:=16
const MAX_FRACTURE_DEPTH:=2
const MAX_RUBBLE_CHUNKS:=64

# Only this job owns its graph. No scene resources are read during traversal.
var graph:Graph
var islands:Array=[]
var stress:Dictionary={}
var visits:=0
var _seeds:Array=[]
var _seen:Dictionary={}
var _queue:Array=[]
var _head:=0
var _rooted:=false
var _mass:=0.0
var _tiers:Dictionary={}

func begin(g:Graph,removed_id:String)->void:
	graph=g
	islands.clear()
	stress.clear()
	_seen.clear()
	_queue=[]
	_head=0
	_seeds=[]
	if g.nodes.has(removed_id):
		_seeds=g.nodes[removed_id].neighbors.duplicate()
		g.remove(removed_id)

func advance(budget:int=MAX_BFS_VISITS_PER_FRAME)->bool:
	visits=0
	while visits<mini(budget,MAX_BFS_VISITS_PER_FRAME):
		if _head==_queue.size():
			_finish_component()
			while not _seeds.is_empty() and _seen.has(_seeds.back()): _seeds.pop_back()
			if _seeds.is_empty(): return true
			var first:String=_seeds.pop_back()
			_queue=[first]
			_seen[first]=true
			_head=0
			_mass=0.0
			_rooted=false
			_tiers.clear()
		var id:String=_queue[_head]
		_head+=1
		visits+=1
		var cell:Dictionary=graph.nodes[id]
		_rooted=_rooted or cell.is_support_root
		_mass+=cell.mass
		if cell.is_load_bearing:
			var tier:=roundi(cell.aabb.position.y)
			if not _tiers.has(tier): _tiers[tier]=[]
			_tiers[tier].append(id)
		for next:String in cell.neighbors:
			if not _seen.has(next):
				_seen[next]=true
				_queue.append(next)
	return false

func _finish_component()->void:
	if _queue.is_empty(): return
	if not _rooted:
		islands.append(_queue)
	else:
		# Each storey shares the load across its surviving columns.
		for columns:Array in _tiers.values():
			var supported_mass:=_mass/columns.size()
			for id:String in columns:
				stress[id]=supported_mass/maxf(0.001,graph.nodes[id].column_capacity)
	_queue=[]
	_head=0
