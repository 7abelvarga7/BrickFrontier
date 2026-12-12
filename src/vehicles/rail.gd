extends Node3D
const K := preload("res://src/world/kit.gd")
const Grid := preload("res://src/core/grid.gd")
const Terrain := preload("res://src/world/terrain.gd")
const START := Vector3i(-20,Terrain.GROUND*3,24)
const STRAIGHT := 0
const LEFT := 1
const RIGHT := 2
const UP := 3
const DOWN := 4
const PIECES := ["Straight","Left curve","Right curve","Climb","Descent"]
const COACHES := ["Locomotive","Cargo","Passenger"]
const GAP := 5.2
var links: Dictionary = {}
var switches: Dictionary = {}
var paths: Dictionary = {}
var track_mesh: MeshInstance3D
var cursor := START
var heading := Vector3i.RIGHT
var piece := STRAIGHT
var cursor_model := Node3D.new()
var editing := false
var vehicles: Array[Node3D] = []
var bogies: Array[Node3D] = []
var consist: Array = [0,1,2]
var trail: Array = []
var distance := 0.0
var speed := 0.0
var driving := false
var rebuild := false

static func link(origin: Vector3i, direction: Vector3i, shape: int) -> Dictionary:
	var next := direction
	if shape==LEFT:
		next = Vector3i(direction.z,0,-direction.x)
	if shape==RIGHT:
		next = Vector3i(-direction.z,0,direction.x)
	var finish := origin+direction*4
	if next!=direction:
		finish += next*4
	if shape in [UP,DOWN]:
		finish.y += 3 if shape==UP else -3
	return {"start":origin,"end":finish,"in":direction,"out":next,"piece":shape}

static func spline(edge: Dictionary) -> Curve3D:
	var path := Curve3D.new()
	path.bake_interval = 0.16
	var handle := 2.20914 if edge["in"]!=edge.out else 1.35
	path.add_point(Vector3(edge.start)*Grid.UNIT,Vector3.ZERO,Vector3(edge["in"])*handle)
	path.add_point(Vector3(edge.end)*Grid.UNIT,-Vector3(edge.out)*handle,Vector3.ZERO)
	return path

func _ready() -> void:
	add_child(cursor_model)
	var marker := K.new()
	marker.drum(Vector3.UP*0.33,0.4,0.66,K.GOLD,Vector3.ZERO,true,0.1)
	marker.bake(cursor_model)
	cursor_model.hide()
	starter()

func starter() -> void:
	links.clear()
	paths.clear()
	switches.clear()
	cursor = START
	heading = Vector3i.RIGHT
	for side in 4:
		for j in 10:
			extend(STRAIGHT)
		extend(LEFT)
	# A switch and siding leading away from the south station.
	cursor = START+Vector3i.RIGHT*20
	heading = Vector3i.RIGHT
	extend(RIGHT)
	extend(STRAIGHT)
	extend(STRAIGHT)
	consist = [0,1,2]
	deploy(START)
	bake()

func extend(shape: int) -> bool:
	var edge := link(cursor,heading,shape)
	if edge.end.y<3 or edge.end.y>=Grid.LAYERS*3:
		return false
	if not links.has(cursor):
		links[cursor] = []
		switches[cursor] = 0
	var list: Array = links[cursor]
	if list.size()>=2 or (list.size() and list[0]["in"]!=heading):
		return false
	if list.is_empty() or list[0].end!=edge.end:
		list.append(edge)
		paths[[cursor,edge.end]] = spline(edge)
		rebuild = true
	cursor = edge.end
	heading = edge.out
	return true

func select_edge(at: Vector3i) -> Dictionary:
	if not links.has(at):
		return {}
	return links[at][switches[at]]

func switch_near(at: Vector3) -> bool:
	var nearest := 16.0
	var key := Vector3i.MAX
	for start: Vector3i in links:
		var d := at.distance_to(Vector3(start)*Grid.UNIT)
		if links[start].size()>1 and d<nearest:
			nearest = d
			key = start
	if key==Vector3i.MAX:
		return false
	switches[key] = 1-int(switches[key])
	rebuild = true
	return true

func _curve(edge: Dictionary) -> Curve3D:
	return paths[[edge.start,edge.end]]

func bake() -> void:
	if track_mesh:
		track_mesh.free()
	var k := K.new()
	for start: Vector3i in links:
		for edge: Dictionary in links[start]:
			var path := _curve(edge)
			var length := path.get_baked_length()
			var steps := ceili(length/0.68)
			for i in steps:
				var a := path.sample_baked(length*i/steps)
				var b := path.sample_baked(length*(i+1)/steps)
				var forward := (b-a).normalized()
				var side := forward.cross(Vector3.UP).normalized()
				var rot := Basis.looking_at(forward).get_euler()
				var center := (a+b)*0.5
				k.box(center+Vector3.UP*0.16,Vector3(2.77,0.27,0.37),Color("654538"),rot)
				var rail := K.SILVER
				if links[start].size()>1 and select_edge(start)==edge:
					rail = K.GOLD
				for sign_int: int in [-1,1]:
					k.box(center+side*sign_int+Vector3.UP*0.38,Vector3(0.15,0.22,a.distance_to(b)+0.046),rail,rot)
	track_mesh = k.bake(self)
	rebuild = false

func _coach(index: int) -> void:
	var body := Node3D.new()
	add_child(body)
	vehicles.append(body)
	var k := K.new()
	k.box(Vector3(0,0.97,0),Vector3(2.62,0.41,5.18),K.INK)
	if index==1:
		for i: int in [-1,1]:
			k.box(Vector3(0,1.92,i*1.16),Vector3(2.4,1.58,2.24),K.ORANGE if i==-1 else K.GOLD)
			for j: int in [-1,1]:
				k.box(Vector3(0,1.92,i*1.16+j*0.72),Vector3(2.47,1.69,0.16),K.INK)
	else:
		var color := K.RED if index==0 else K.BLUE
		k.box(Vector3(0,2.04,0),Vector3(2.54,1.79,4.65),color)
		k.box(Vector3(0,2.52,0),Vector3(2.6,0.87,4.71),K.INK)
		k.box(Vector3(0,3.13,0),Vector3(2.73,0.33,4.93),K.WHITE)
		for i in 4:
			k.box(Vector3(0,2.52,i*1.34-2.01),Vector3(2.69,0.95,0.15),color)
		if index==0:
			k.drum(Vector3(0,3.6,-1.18),0.32,0.88,K.INK)
			k.drum(Vector3(0,1.62,-2.39),0.36,0.18,K.CYAN,K.X,true)
	k.bake(body)
	for j in 2:
		var bogie := Node3D.new()
		add_child(bogie)
		bogies.append(bogie)
		k = K.new()
		for side: int in [-1,1]:
			k.drum(Vector3(side,0.8,0),0.39,0.33,K.INK,K.Z)
			k.drum(Vector3(side,0.8,0),0.24,0.36,K.SILVER,K.Z)
		k.bake(bogie)

func deploy(start: Vector3i) -> bool:
	if not links.has(start):
		return false
	for child in vehicles+bogies:
		(child as Node3D).free()
	vehicles.clear()
	bogies.clear()
	for coach: int in consist:
		_coach(coach)
	trail = [select_edge(start)]
	distance = 0
	speed = 0
	# Resolve predecessor curves once. Past edges must survive a switch change.
	for j in 16:
		var found := false
		var first: Dictionary = trail.front()
		for node: Vector3i in links:
			for edge: Dictionary in links[node]:
				if edge.end==first.start and edge.out==first["in"]:
					trail.push_front(edge)
					found = true
					break
			if found:
				break
		if not found:
			break
	layout()
	return true

func sample(behind: float) -> Vector3:
	var offset := distance-behind
	for i in range(trail.size()-1,-1,-1):
		var curve := _curve(trail[i])
		if i<trail.size()-1:
			offset += curve.get_baked_length()
		if offset>=0:
			return curve.sample_baked(offset,true)
	var first: Dictionary = trail.front()
	return Vector3(first.start)*Grid.UNIT+Vector3(first["in"])*offset

func layout() -> void:
	for i in vehicles.size():
		var front := sample(i*GAP)
		var back := sample(i*GAP+3.07)
		vehicles[i].position = (front+back)*0.5
		vehicles[i].basis = Basis.looking_at(front-back)
		for j in 2:
			var bogie := bogies[i*2+j]
			var offset := i*GAP+j*3.07
			bogie.position = sample(offset)
			bogie.basis = Basis.looking_at(bogie.position-sample(offset+0.1))

func step(dt: float, throttle: float) -> void:
	if rebuild:
		bake()
	if editing:
		cursor_model.position = Vector3(cursor)*Grid.UNIT+Vector3.UP
	if not driving and speed<=0:
		return
	speed = move_toward(speed,16 if throttle>0 else 0,dt*(15 if throttle<0 else 5))
	distance += speed*dt
	var edge: Dictionary = trail.back()
	while distance >= _curve(edge).get_baked_length():
		var length := _curve(edge).get_baked_length()
		var next := select_edge(edge.end)
		if next.is_empty() or next["in"]!=edge.out:
			distance = length
			speed = 0
			break
		distance -= length
		trail.append(next)
		if trail.size()>18:
			trail.pop_front()
		edge = next
	layout()

func save() -> Dictionary:
	return {"links":links.duplicate(true),"switches":switches.duplicate(),"cars":consist.duplicate(),"trail":trail.duplicate(true),"offset":distance,"cursor":cursor,"heading":heading}

func restore(data: Dictionary) -> void:
	if data.is_empty():
		starter()
		return
	links = data.links
	switches = data.switches
	consist = data.cars
	cursor = data.cursor
	heading = data.heading
	paths.clear()
	for key: Vector3i in links:
		for edge: Dictionary in links[key]:
			paths[[key,edge.end]] = spline(edge)
	deploy(data.trail.back().start)
	trail = data.trail
	distance = data.offset
	layout()
	bake()
