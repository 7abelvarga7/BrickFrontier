extends Node3D
const Pad := preload("res://src/core/pad.gd")

const Grid := preload("res://src/core/grid.gd")
const Stream := preload("res://src/world/stream.gd")
const Terrain := preload("res://src/world/terrain.gd")
const HALF_WIDTH := 0.28
const HEIGHT := 2.25
const OFFSET := Vector3(-HALF_WIDTH, 0.0, -HALF_WIDTH)
const BODY := Vector3(HALF_WIDTH * 2, HEIGHT, HALF_WIDTH * 2)
const EPS := Vector3.ONE * 0.0001

const Pilot := preload("res://src/player/pilot.gd")
var pilot := Pilot.new()
var drone: Node3D
var third := true
var clock := 0.0
var gravity := 1.0
var camera := Camera3D.new()
var world: Stream
var flying := false
var grounded := false
var velocity := Vector3.ZERO
var _jump_buffer := 0.0
var _ledge_grace := 0.0

func _ready() -> void:
	add_child(pilot)
	pilot.dress()
	drone = Node3D.new()
	add_child(drone)
	camera.near = 0.065
	camera.fov = 61.0
	add_child(camera)
	camera.current = true
	reset()

func reset() -> void:
	position = Terrain.SPAWN
	rotation = Vector3.ZERO
	pilot.reset_pose()
	camera.rotation.x = -0.27
	view()
	velocity = Vector3.ZERO
	flying = false
	grounded = false
	_jump_buffer = 0.0
	_ledge_grace = 0.0

func look(delta: Vector2) -> void:
	rotation.y -= delta.x * 0.0024
	camera.rotation.x = clampf(camera.rotation.x - delta.y * 0.0024, -1.45, 1.45)
	view()

func view() -> void:
	pilot.visible = third
	drone.visible = third
	var pivot := Vector3.UP*2.8
	var distance := 7.4
	if third:
		var ray := -camera.global_basis.z
		var wall := preload("res://src/building/ray.gd").cast(position+pivot,-ray,distance,world.terrain_plate,true)
		if wall:
			distance = clampf(wall.distance-0.25,0.1,distance)
		var piece:=world.pick_part(position+pivot,-ray,distance)
		if not piece.is_empty(): distance=maxf(0.1,piece.distance-0.25)
		if world.city_pick.is_valid() and position.x>=46:
			var surface:Dictionary=world.city_pick.call(position+pivot,-ray,distance)
			if not surface.is_empty():
				distance=maxf(0.1,(position+pivot).distance_to(surface.position)-0.25)
		pilot.visible = distance > 1.35
		drone.visible = pilot.visible
	camera.position = pivot + camera.basis.z*distance if third else Vector3.UP*2.0

func occupies_plate(cell: Vector3i, shift:=Vector3.ZERO) -> bool:
	return AABB(position+OFFSET+EPS,BODY-2.0*EPS).intersects(AABB(Vector3(cell)*Grid.UNIT+shift,Grid.UNIT))

func toggle_flight() -> void:
	flying = not flying
	velocity.y = 0
	_jump_buffer = 0.0
	_ledge_grace = 0.0

func jump() -> void:
	if not flying:
		_jump_buffer = 0.14

func occupies(cell: Vector3i) -> bool:
	return AABB(position + OFFSET + EPS, BODY - 2.0 * EPS).intersects(
		AABB(Vector3(cell) * Grid.SIZE, Grid.SIZE))

func _axis(positive: Key, negative: Key) -> float:
	return float(Input.is_physical_key_pressed(positive)) - float(Input.is_physical_key_pressed(negative))

func step(delta: float) -> void:
	var direction := Vector3(_axis(KEY_D, KEY_A), 0, _axis(KEY_S, KEY_W))
	var stick := Pad.move()
	direction += Vector3(stick.x,0,stick.y)
	if flying:
		direction.y = _axis(KEY_SPACE, KEY_CTRL)+Pad.vertical()
	var speed := 14.0 if flying else 7.8
	if Input.is_physical_key_pressed(KEY_SHIFT) or Pad.held(JOY_BUTTON_LEFT_STICK):
		speed *= 1.85
	var wish := basis * direction.limit_length() * speed
	# Accelerate on a disk so diagonal changes of direction don't grant extra thrust.
	var horizontal := Vector2(velocity.x,velocity.z)
	var target := Vector2(wish.x,wish.z)
	var depth:=world.water_level(position)-position.y if world.planet==0 else 0.0
	var swimming:=not flying and depth>0.42
	var wading:=not flying and depth>0.05 and not swimming
	var acceleration := 85.0 if grounded or flying else 38.0
	if swimming:
		target *= 0.58
		acceleration = 22.0
	elif wading:
		target*=0.83
	elif grounded and target.is_zero_approx():
		acceleration = 110.0
	horizontal = horizontal.move_toward(target,acceleration*delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.y
	if grounded:
		_ledge_grace = 0.10
	if grounded and not flying and _jump_buffer <= 0.0 and wish.length_squared()>0:
		position.y += _low_step(velocity*delta)
	if swimming:
		# Damped buoyancy floats the shoulders at the surface. Diving is explicit.
		var up:=Input.is_physical_key_pressed(KEY_SPACE) or Pad.held(JOY_BUTTON_A)
		var down:=Input.is_physical_key_pressed(KEY_CTRL) or Pad.held(JOY_BUTTON_B)
		var buoyancy:=clampf(15.0*(depth-1.23)-6.0*velocity.y,-24.0,45.0)
		velocity.y=clampf(velocity.y+buoyancy*delta,-4.0,6.0)
		if up:velocity.y=6.0
		elif down:velocity.y=-4.0
	elif flying:
		velocity.y = wish.y
	elif _jump_buffer > 0.0 and _ledge_grace > 0.0:
		velocity.y = 11.8
		_jump_buffer = 0.0
		_ledge_grace = 0.0
	else:
		velocity.y = maxf(-38.0, velocity.y - 30.0 * gravity * delta)
	if swimming or flying:
		_jump_buffer = 0.0
		_ledge_grace = 0.0
	_jump_buffer = maxf(0.0,_jump_buffer-delta)
	_ledge_grace = maxf(0.0,_ledge_grace-delta)
	var before:=position
	var descent:=-velocity.y
	move_body(velocity * delta)
	if grounded and not (swimming or flying) and descent>4.0:pilot.touch_down(descent)
	view()
	clock += delta
	drone.position = Vector3(-1.55,1.1+sin(clock*3)*0.12,0.4)
	# Drive stride from actual travel so contact with walls stops foot motion.
	var travel:=(position-before)/maxf(delta,0.00001)
	var local:=basis.transposed()*Vector3(travel.x,0,travel.z)
	var turn:=0.0
	if local.length_squared()>0.04:
		var heading:=atan2(-local.x,-local.z)
		turn=angle_difference(pilot.rotation.y,heading)
		pilot.rotation.y=lerp_angle(pilot.rotation.y,heading,1.0-exp(-17.0*delta))
	pilot.walk(delta,minf(speed,local.length()),flying,grounded,velocity.y,swimming,turn,camera.rotation.x)

func _obstacle(cell:Vector3i,body:AABB)->AABB:
	var box:=AABB(Vector3(cell)*Grid.UNIT,Grid.UNIT)
	if world.occupied.has(cell):
		var part:Dictionary=world.parts[world.occupied[cell]]
		if part.get("open",false): return AABB()
		box.position+=Stream.Parts.offset(part)
		box=box.intersection(Stream.Parts.bounds(part))
		if box.intersects(body): return box
	elif box.intersects(body) and world.solid(cell)!=Grid.EMPTY:
		return box
	return AABB()

func can_stand(at:Vector3)->bool:
	var body:=AABB(at+OFFSET,BODY)
	if world.vehicle_overlap(body): return false
	var lo:=Grid.plate_at(body.position+EPS)-Vector3i.ONE
	var hi:=Grid.plate_at(body.end-EPS)+Vector3i.ONE
	for x in range(lo.x,hi.x+1):
		for z in range(lo.z,hi.z+1):
			for y in range(lo.y,hi.y+1):
				if _obstacle(Vector3i(x,y,z),body.grow(-0.0001)).has_volume(): return false
	return _clear_posts(at).is_equal_approx(at)

# Slender poles can lie entirely between grid cell centers. Include trim
# posts from the same spatial bins used for picking, even on a stationary spawn.
func _clear_posts(at: Vector3) -> Vector3:
	if not world.city_editor_bridge or world.planet!=0: return at
	var city: Node3D = world.city_editor_bridge.city
	if not city: return at
	var body := AABB(at+OFFSET,BODY).grow(0.13)
	for x in range(floori(body.position.x/8),floori(body.end.x/8)+1):
		for z in range(floori(body.position.z/8),floori(body.end.z/8)+1):
			for item: Array in city.picks.get(Vector2i(x,z),[]):
				var post: AABB = item[0]
				if post.size.y<2.8 or maxf(post.size.x,post.size.z)>1.65: continue
				if post.position.y>=at.y+HEIGHT or post.end.y<=at.y: continue
				if not post.intersects(body): continue
				var d := at-post.get_center()
				var depth := (post.size+body.size)*0.5-d.abs()
				var axis := 0 if depth.x<depth.z else 2
				at[axis] += (depth[axis]+0.001)*(1 if d[axis]>=0 else -1)
				body.position = at+OFFSET-Vector3.ONE*0.13
	return at

# Axis-separated swept box against the current grid. Substeps keep the box
# thinner than one cell of travel, including after a frame stall or in flight.
func move_body(motion: Vector3) -> void:
	position = _clear_posts(position)
	var steps := maxi(1, ceili(motion.length() / 0.32))
	var displacement := motion / steps
	grounded = false
	for i in steps:
		for axis: int in [0, 2, 1]:
			var amount := displacement[axis]
			if is_zero_approx(amount):
				continue
			var next := position
			next[axis] += amount
			if world.vehicle_overlap(AABB(next+OFFSET+EPS,BODY-2*EPS)):
				if axis==1 and amount<0: grounded=true
				velocity[axis]=0.0
				displacement[axis]=0.0
				continue
			var body:=AABB(next+OFFSET+EPS,BODY-2*EPS)
			var lo := Grid.plate_at(body.position)-Vector3i.ONE
			var hi := Grid.plate_at(body.end)+Vector3i.ONE
			var hit := false
			for z in range(lo.z, hi.z + 1):
				for x in range(lo.x, hi.x + 1):
					for y in range(lo.y, hi.y + 1):
						var cell := Vector3i(x, y, z)
						var shape:=_obstacle(cell,body)
						if not shape.has_volume(): continue
						var wall := shape.position[axis] - OFFSET[axis]
						if amount > 0:
							next[axis] = minf(next[axis], wall - BODY[axis])
						else:
							next[axis] = maxf(next[axis], wall + shape.size[axis])
						hit = true
			if hit:
				if axis == 1 and amount < 0:
					grounded = true
				velocity[axis] = 0.0
				displacement[axis] = 0.0
			position = next
		position = _clear_posts(position)

# A one-plate lip is walkable when both the new footprint and headroom are clear.
func _low_step(motion: Vector3) -> float:
	var next := position+Vector3(motion.x,0,motion.z)
	var feet:=AABB(next+OFFSET+EPS,Vector3(BODY.x,Grid.PLATE_HEIGHT,BODY.z)-2*EPS)
	var lo:=Grid.plate_at(feet.position)-Vector3i.ONE
	var hi:=Grid.plate_at(feet.end)+Vector3i.ONE
	var rise:=0.0
	for x in range(lo.x,hi.x+1):
		for z in range(lo.z,hi.z+1):
			for y in range(lo.y,hi.y+1):
				var shape:=_obstacle(Vector3i(x,y,z),feet)
				if shape.has_volume(): rise=maxf(rise,shape.end.y-position.y)
	if rise<0.0001 or rise>Grid.PLATE_HEIGHT+0.001: return 0.0
	if not can_stand(next+Vector3.UP*rise): return 0.0
	return rise
