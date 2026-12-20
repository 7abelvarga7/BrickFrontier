class_name WFCSolver
extends RefCounted

const DIRECTIONS:=[Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const SOCKETS:={
	"airlock":"P-V-","glass_corridor":"P-P-","habitat":"PPPP",
	"castle_wall":"-W-W","gate":"GWGW","courtyard":"GGGG",
	"dungeon":"DD-D","ruins":"RR--","cave":"CCC-","interior":"IIII",
	"causeway":"R-R-","shrine":"RRRR","trail":"T-T-","boardwalk":"TT-T","rail_crossing":"TTTT"
}

# Inputs may also supply custom {id, sockets} tiles in N,E,S,W order.
func solve(size:Vector2i,tiles:Array,world_seed:int)->Array:
	if size.x<1 or size.y<1 or tiles.is_empty(): return []
	var variants:Array=[]
	for tile:Variant in tiles:
		var id:String=tile.id if tile is Dictionary else str(tile)
		var ports:String=tile.sockets if tile is Dictionary else SOCKETS.get(id,"++++")
		ports=ports.replace(" ","")
		if ports.length()!=4: return []
		var seen:Array=[]
		for turn in 4:
			if ports in seen: break
			seen.append(ports)
			variants.append({"id":id,"sockets":ports,"turn":turn})
			ports=ports.right(1)+ports.left(3)
	var rng:=RandomNumberGenerator.new()
	rng.seed=world_seed
	var domains:Array=[]
	for j in size.x*size.y: domains.append(variants)
	var pending:Array=[domains]
	var attempts:=0
	while not pending.is_empty() and attempts<4096:
		domains=pending.pop_back()
		attempts+=1
		var index:=-1
		for j in domains.size():
			if domains[j].size()>1 and (index<0 or domains[j].size()<domains[index].size()): index=j
		if index<0:
			var result:Array=[]
			for domain:Array in domains: result.append(domain[0].duplicate())
			return result
		var options:Array=domains[index].duplicate()
		var choice:Dictionary=options.pop_at(rng.randi_range(0,options.size()-1))
		var retry:=domains.duplicate()
		retry[index]=options
		if _propagate(size,retry,index): pending.append(retry)
		domains[index]=[choice]
		if _propagate(size,domains,index): pending.append(domains)
	return []

func _propagate(size:Vector2i,domains:Array,start:int)->bool:
	var queue:Array[int]=[start]
	while not queue.is_empty():
		var at:int=queue.pop_back()
		var cell:=Vector2i(at%size.x,floori(float(at)/size.x))
		for k in 4:
			var next:Vector2i=cell+DIRECTIONS[k]
			if not Rect2i(Vector2i.ZERO,size).has_point(next): continue
			var index:=next.x+size.x*next.y
			var allowed:Dictionary={}
			for option:Dictionary in domains[at]: allowed[option.sockets[k]]=true
			var filtered:Array=[]
			for option:Dictionary in domains[index]:
				if allowed.has(option.sockets[(k+2)%4]): filtered.append(option)
			if filtered.is_empty(): return false
			if filtered.size()!=domains[index].size():
				domains[index]=filtered
				queue.append(index)
	return true
