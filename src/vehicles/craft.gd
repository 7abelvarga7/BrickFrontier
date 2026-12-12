extends RigidBody3D
const Design := preload("res://src/vehicles/design.gd")
const Stream := preload("res://src/world/stream.gd")
const Grid := preload("res://src/core/grid.gd")
const Terrain := preload("res://src/world/terrain.gd")
var world: Stream
var config: Dictionary
var design: Array
var rotors: Array[Node3D] = []
var piloted := false
var gravity := 1.0
var orbit := false
var clearance := 0.55
var landing := false
var boost := false
var kind := 0
var ride_height := 0.0
var rolling := 0.0
var last_safe := Vector3.INF
var wheels: Array[Node3D] = []

func assemble(items: Array, index: int, terrain: Stream, g: float) -> void:
	world = terrain
	gravity = g
	kind = index
	design = items.duplicate(true)
	config = Design.stats(items)
	mass = maxf(1,config.mass)
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = config.com
	gravity_scale = 0
	lock_rotation = true
	continuous_cd = true
	can_sleep = false
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	rotors = Design.model(items,self)
	for item in get_children():
		if item.has_meta("axle"):
			wheels.append(item)
	for item: Dictionary in items:
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.78,0.78,0.78)
		if item.has("brick"):
			shape.size = (item.brick.turn*item.brick.dims as Vector3).abs()
		elif item.type=="Frame":
			shape.size = Vector3(2.9,1.02,4.6)
		elif item.type in ["Drive","Steer"]:
			shape.size = Vector3(0.72,1.72,1.72)
		elif item.type=="Wing":
			shape.size = Vector3(4.37,0.23,1.79)
		elif item.type=="Leg":
			shape.size = Vector3(0.51,1.12,1.1)
		var hull := CollisionShape3D.new()
		hull.shape = shape
		hull.position = item.pos
		add_child(hull)
		clearance = maxf(clearance,shape.size.y/2-item.pos.y)

func axis(plus: Key, minus: Key) -> float:
	return float(Input.is_physical_key_pressed(plus))-float(Input.is_physical_key_pressed(minus)) if piloted else 0.0

func _floor_at(p: Vector3) -> float:
	var cell := Grid.brick_at(p+Vector3.UP*1.4)
	for y in range(mini(cell.y,Grid.LAYERS-1),-1,-1):
		cell.y = y
		var id := world.block(cell)
		if id==Grid.UNKNOWN:
			return INF
		if id>0:
			return (y+1)*Grid.HEIGHT
	return 0.0

func spaceworthy() -> bool:
	return config.modules.Core>0 and config.modules.Lift>0 and config.modules.Jet>0

func _physics_process(dt: float) -> void:
	if freeze or not is_instance_valid(world):
		return
	var m: Dictionary = config.modules
	var floor_y := _floor_at(position)
	if not is_finite(floor_y):
		linear_velocity = Vector3.ZERO
		return
	var water: bool = world.planet==0 and floor_y<Terrain.WATER and m.Hull>0
	# Reject an abrupt cliff or beach before the spring calculation. Otherwise
	# a hull stepping onto land can turn penetration into a large upward impulse.
	var cliff := floor_y+clearance-position.y > 1.35
	var beached: bool = m.Hull>0 and world.planet==0 and not water and last_safe.is_finite() and last_safe.y<Terrain.WATER+1.2
	if last_safe.is_finite() and (cliff or beached):
		position = last_safe
		linear_velocity = Vector3.ZERO
		floor_y = _floor_at(position)
		water = world.planet==0 and floor_y<Terrain.WATER and m.Hull>0
	else:
		last_safe = position
	if water:
		floor_y = Terrain.WATER - clearance*clampf(0.44+mass/(m.Hull*155.0),0.45,0.88)
	if absf(position.x)<5 and absf(position.z+14)<5 and absf(floor_y-Terrain.SPAWN.y)<0.1:
		floor_y += 0.31
	ride_height = floor_y+clearance
	var throttle := axis(KEY_W,KEY_S)
	var ascend := axis(KEY_SPACE,KEY_CTRL)
	if ascend!=0:
		landing = false
	boost = piloted and Input.is_physical_key_pressed(KEY_SHIFT) and (m.Boost+m.Jet>0)
	var forward := -basis.z
	var speed := linear_velocity.dot(forward)
	var steering: float = clampf(0.4*m.Steer+0.8*m.Tail+0.93*m.Gyro+0.9*m.Rudder,0,1.7)
	rotate_y(axis(KEY_A,KEY_D)*steering*dt*1.8)
	var power: float = config.thrust*(1.6 if boost else 1.0)
	if m.Hull>0 and not water:
		power *= 0.14
	var accel := forward*throttle*power/mass
	var drag := 0.67 if throttle!=0 else 2.2
	accel -= Vector3(linear_velocity.x,0,linear_velocity.z)*drag
	accel -= basis.x*linear_velocity.dot(basis.x)*3.2
	var g := 25.0*gravity
	orbit = spaceworthy() and position.y>65
	var dy := ride_height-position.y
	var vertical := -g
	if config.vertical>0 and piloted:
		var target := ascend*(28.0 if spaceworthy() else 14.0)
		if landing:
			target = -minf(12,maxf(0,-dy*1.8))
		vertical = clampf((target-linear_velocity.y)*4,-g-40,config.vertical/mass-g)
	elif m.Wing>0 and piloted:
		vertical = minf(18,Design.lift(config,speed)/mass-g)+ascend*17-linear_velocity.y*1.9
	if dy>=-0.13 and (vertical<=0.0 or landing or (dy>0.0 and ascend<=0)):
		var springs: float = 135+12*m.Spring+8*m.Hull
		vertical = minf(6.0,dy*springs)-linear_velocity.y*22
		if absf(dy)<0.04 and absf(linear_velocity.y)<0.25:
			landing = false
	if dy>0.4:
		position.y = ride_height
		linear_velocity.y = maxf(0,linear_velocity.y)
		vertical = 0
	if position.y>=115:
		vertical = minf(vertical,-maxf(0,linear_velocity.y)*6.0-(position.y-115)*4)
	if not piloted and orbit:
		vertical = -linear_velocity.y*4
	accel.y = vertical
	apply_central_force(accel*mass)
	rolling = fposmod(rolling-speed*dt/0.86,TAU)
	for wheel in wheels:
		wheel.rotation = Vector3(rolling,axis(KEY_A,KEY_D)*0.33 if wheel.get_meta("axle")=="Steer" else 0.0,0.0)
	for rotor in rotors:
		rotor.rotate_object_local(Vector3.BACK,dt*(23+absf(speed)) if piloted else 0.0)
