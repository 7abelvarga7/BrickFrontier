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
const COACHES := ["Locomotive","Cargo","Passenger","Tanker","Lumber"]
const GAP := 5.55
const PAINT := [Color("c33932"), Color("287979"), Color("d18a24"), Color("395d94"), Color("535568")]
var paint := 0
var roll := 0.0
var _history: Array[Dictionary] = []
var _preview: MeshInstance3D
var _last_preview: Array = []
var _drag := 1.0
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
	paint = 0
	_history.clear()
	deploy(START)
	bake()

func snap_cursor(at: Vector3i) -> void:
	cursor = at
	heading = Vector3i.RIGHT
	var best := 2.25
	for origin: Vector3i in links:
		for edge: Dictionary in links[origin]:
			for node: Vector3i in [origin,edge.end]:
				var d := (Vector3(node-at)*Grid.UNIT).length()
				if d<best:
					best = d
					cursor = node
					heading = edge["in"] if node==origin else edge.out

func _valid(edge: Dictionary) -> bool:
	if edge.end.y<3 or edge.end.y>=Grid.LAYERS*3:
		return false
	if links.has(edge.end) and links[edge.end][0]["in"]!=edge.out:
		return false
	if not links.has(edge.start):
		return true
	var list: Array = links[edge.start]
	return list.size()<2 and list[0]["in"]==edge["in"] and list[0].end!=edge.end

func extend(shape: int) -> bool:
	var edge := link(cursor,heading,shape)
	if not _valid(edge):
		return false
	if not links.has(cursor):
		links[cursor] = []
		switches[cursor] = 0
	links[cursor].append(edge)
	paths[[cursor,edge.end]] = spline(edge)
	_history.append(edge)
	rebuild = true
	cursor = edge.end
	heading = edge.out
	return true

func undo_track() -> bool:
	if _history.is_empty():
		return false
	var edge: Dictionary = _history.back()
	if trail.has(edge):
		return false
	_history.pop_back()
	cursor = edge.start
	heading = edge["in"]
	piece = edge.piece
	links[cursor].erase(edge)
	paths.erase([cursor,edge.end])
	if links[cursor].is_empty():
		links.erase(cursor)
		switches.erase(cursor)
	else:
		switches[cursor] = 0
	rebuild = true
	return true

func _show_track() -> void:
	var state := [cursor,heading,piece]
	if state==_last_preview:
		return
	_last_preview = state
	if _preview:
		_preview.free()
	cursor_model.position = Vector3(cursor)*Grid.UNIT + Vector3.UP*0.52
	var edge := link(cursor,heading,piece)
	var ink := Color("44d4ae") if _valid(edge) else K.RED
	var curve := spline(edge)
	var k := K.new()
	var length := curve.get_baked_length()
	var steps := ceili(length/0.55)
	for i in steps:
		var a := curve.sample_baked(i*length/steps)-cursor_model.position+Vector3.UP*0.56
		var b := curve.sample_baked((i+1)*length/steps)-cursor_model.position+Vector3.UP*0.56
		var basis_at := Basis.looking_at(b-a)
		for side: int in [-1,1]:
			k.box((a+b)*0.5+basis_at.x*side,Vector3(0.13,0.12,a.distance_to(b)*0.85),ink,basis_at.get_euler(),true)
		if i%2==0:
			k.box((a+b)*0.5,Vector3(2.4,0.07,0.12),ink,basis_at.get_euler())
	k.drum(Vector3(edge.end-cursor)*Grid.UNIT,0.36,0.19,ink,Vector3.ZERO,true)
	_preview = k.bake(cursor_model)
	_preview.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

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
	_last_preview.clear()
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
					var curve_sign := 1 if edge.piece==LEFT else -1 if edge.piece==RIGHT else 0
					var scale_z := 1.0+sign_int*curve_sign*0.25
					k.box(center+side*sign_int+Vector3.UP*0.38,Vector3(0.15,0.22,a.distance_to(b)*scale_z+0.052),rail,rot)
	track_mesh = k.bake(self)
	rebuild = false

func couple(index: int) -> bool:
	if consist.size()>=8 or index<1 or index>=COACHES.size():
		return false
	consist.append(index)
	_refresh_cars()
	return true

func uncouple() -> bool:
	if consist.size()<2:
		return false
	consist.pop_back()
	_refresh_cars()
	return true

func cycle_paint() -> void:
	paint = (paint+1)%PAINT.size()
	_refresh_cars()

func _coach(index: int) -> void:
	var body := Node3D.new()
	add_child(body)
	vehicles.append(body)
	var k := K.new()
	k.box(Vector3(0,1.08,0),Vector3(2.62,0.41,4.76),K.INK)
	var paint_color: Color = PAINT[paint]
	k.box(Vector3(0,1.3,0),Vector3(2.68,0.14,4.7),paint_color)
	for sign_int: int in [-1,1]:
		k.box(Vector3(0,1,sign_int*2.52),Vector3(0.56,0.25,0.5),K.SILVER)
		for side: int in [-1,1]:
			k.drum(Vector3(side*0.91,1.09,sign_int*2.4),0.14,0.16,K.RED if sign_int>0 else K.GOLD,K.X,true)
	if index==3:
		k.drum(Vector3(0,2.38,0),1.04,4.38,K.WHITE,K.X)
		for z: int in [-1,1]:
			k.drum(Vector3(0,2.38,z*1.43),1.08,0.21,paint_color,K.X)
			k.drum(Vector3(0,2.38,z*2.21),0.83,0.13,K.SILVER,K.X)
			k.box(Vector3(0,1.57,z*1.43),Vector3(2,0.4,0.51),K.INK)
		k.drum(Vector3(0,3.43,0),0.56,0.26,paint_color)
		k.drum(Vector3(0,3.62,0),0.31,0.18,K.SILVER)
	elif index==4:
		for row in 3:
			for col in 3-row:
				var pos := Vector3((col-1+row*0.5)*0.78,1.76+row*0.68,0)
				k.drum(pos,0.385,4.44,Color("764733"),K.X)
				for side: int in [-1,1]:
					k.drum(pos+Vector3.BACK*side*2.23,0.31,0.036,Color("dbaf7a"),K.X)
		for z: int in [-1,1]:
			for x: int in [-1,1]:
				k.box(Vector3(x*1.2,2.05,z*1.45),Vector3(0.18,1.62,0.32),paint_color)
	elif index==1:
		for i: int in [-1,1]:
			k.box(Vector3(0,1.92,i*1.16),Vector3(2.4,1.58,2.24),K.ORANGE if i==-1 else K.GOLD)
			for j: int in [-1,1]:
				k.box(Vector3(0,1.92,i*1.16+j*0.72),Vector3(2.47,1.69,0.16),K.INK)
	else:
		var color: Color = paint_color if index==0 else PAINT[(paint+3)%PAINT.size()]
		k.box(Vector3(0,2.04,0),Vector3(2.54,1.79,4.65),color)
		k.box(Vector3(0,2.52,0),Vector3(2.6,0.87,4.71),Color("24435b"))
		k.box(Vector3(0,1.95,0),Vector3(2.6,0.17,4.71),K.WHITE)
		for side: int in [-1,1]:
			for row in 3:
				k.box(Vector3(side*1.305,2.76,(row-1)*1.34),Vector3(0.024,0.08,1.03),Color("74b4d2"))
			for stud in 5:
				if index==0 and stud==1:
					continue
				k.drum(Vector3(side*0.52,3.396,stud-2),0.30,0.20,K.WHITE)
		k.box(Vector3(0,3.13,0),Vector3(2.73,0.33,4.93),K.WHITE)
		for i in 4:
			k.box(Vector3(0,2.52,i*1.34-2.01),Vector3(2.69,0.95,0.15),color)
		if index==0:
			k.drum(Vector3(0,3.6,-1.18),0.32,0.88,K.INK)
			k.drum(Vector3(0,4.04,-1.18),0.45,0.17,paint_color)
			for louver in 4:
				k.box(Vector3(0,3.39,0.35+louver*0.41),Vector3(0.4,0.2,0.19),K.SILVER)
			k.drum(Vector3(0,1.62,-2.39),0.36,0.18,K.CYAN,K.X,true)
	k.bake(body)
	for j in 2:
		var bogie := Node3D.new()
		add_child(bogie)
		bogies.append(bogie)
		k = K.new()
		for side: int in [-1,1]:
			k.drum(Vector3(side,0,0),0.39,0.33,K.INK,K.Z)
			k.drum(Vector3(side,0,0),0.24,0.36,K.SILVER,K.Z)
			k.box(Vector3(side*1.19,0,0),Vector3(0.04,0.075,0.42),paint_color)
		k.drum(Vector3.ZERO,0.12,2.05,K.INK,K.Z)
		k.bake(bogie)

func _refresh_cars() -> void:
	for child in vehicles+bogies:
		(child as Node3D).free()
	vehicles.clear()
	bogies.clear()
	_drag = 1.0
	for coach: int in consist:
		_coach(coach)
		_drag += [0.0,0.14,0.08,0.2,0.16][coach]
	if not trail.is_empty():
		layout()

func deploy(start: Vector3i) -> bool:
	if not links.has(start):
		return false
	trail.clear()
	roll = 0.0
	_refresh_cars()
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
			var track := sample(offset)
			var tangent := track-sample(offset+0.18)
			bogie.basis = Basis.looking_at(tangent)
			bogie.position = track+bogie.basis.y*0.88
			bogie.get_child(0).rotation.x = -roll

func step(dt: float, throttle: float) -> void:
	if rebuild:
		bake()
	if editing:
		_show_track()
	if not driving and speed<=0:
		return
	var current: Dictionary = trail.back()
	var grade: float = (current.end.y-current.start.y)*0.10
	var target := 16.0*clampf(throttle,0.0,1.0)
	var force: float = (6.2/_drag-grade*7.0) if target>speed else 1.9
	if throttle<0.0 or not driving:
		force = 13.0
	# Anticipate tight bends and brake to a stop before an open end.
	var ahead := _curve(current).get_baked_length()-distance
	if current.piece in [LEFT,RIGHT]:
		target = minf(target,11.8)
	for n in 4:
		var next := select_edge(current.end)
		if next.is_empty() or next["in"]!=current.out:
			target = minf(target,sqrt(maxf(0.0,18.0*ahead)))
			if target<speed:
				force = maxf(force,11.0)
			break
		if next.piece in [LEFT,RIGHT]:
			target = minf(target,sqrt(11.8*11.8+12.0*ahead))
			if target<speed and throttle>0:
				force = maxf(force,7.0)
		ahead += _curve(next).get_baked_length()
		current = next
	speed = move_toward(speed,target,dt*force)
	roll = fmod(roll+speed*dt/0.39,TAU)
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
	return {"paint":paint,"links":links.duplicate(true),"switches":switches.duplicate(),"cars":consist.duplicate(),"trail":trail.duplicate(true),"offset":distance,"cursor":cursor,"heading":heading}

func restore(data: Dictionary) -> void:
	if data.is_empty():
		starter()
		return
	_history.clear()
	paint = data.get("paint",0)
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

# Settlement loops share the routing graph. Leave the current train, siding
# selection and user edit history intact when streaming or restoring a save.
func install_routes(routes: Array) -> void:
	var changed := false
	for route: Dictionary in routes:
		var start: Vector3i = route.start
		if links.has(start):
			continue
		var edge := link(start,route.heading,route.piece)
		links[start] = [edge]
		switches[start] = 0
		paths[[start,edge.end]] = spline(edge)
		changed = true
	if changed:
		bake()
