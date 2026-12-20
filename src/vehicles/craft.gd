extends RigidBody3D
const K := preload("res://src/world/kit.gd")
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
var mounts: Array[Vector3] = []
var road_drive := false
var wheelbase := 3.0
var steer_angle := 0.0
var brake_lights: MeshInstance3D
var jets: Array[MeshInstance3D] = []
var gear_roll := 0.0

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
	var m: Dictionary = config.modules
	road_drive = m.Drive>0 and m.Wing+m.Hull+m.Lift+m.Rotor+m.Jet+m.Prop==0
	var front := INF
	var rear := -INF
	for item in get_children():
		if item.has_meta("axle"):
			wheels.append(item)
			mounts.append(item.position)
			front = minf(front,item.position.z)
			rear = maxf(rear,item.position.z)
	if not wheels.is_empty():
		wheelbase = maxf(1.6,rear-front)
	var lamps := K.new()
	for item: Dictionary in items:
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.78,0.78,0.78)
		if item.has("brick"):
			shape.size = (item.brick.turn*item.brick.dims as Vector3).abs()
		elif item.type=="Frame":
			if road_drive:
				for side: int in [-1,1]:
					lamps.box(item.pos+Vector3(side*1.14,0.22,2.29),Vector3(0.47,0.21,0.13),K.RED,Vector3.ZERO,true)
			shape.size = Vector3(2.9,1.02,4.6)
		elif item.type in ["Drive","Steer"]:
			shape.size = Vector3(0.72,1.72,1.72)
		elif item.type=="Gear":
			shape.size = Vector3(0.72,0.94,0.94)
		elif item.type in ["Boost","Jet","Lift"]:
			var exhaust := K.new()
			exhaust.drum(Vector3.UP*0.52,0.33,1.04,K.CYAN,Vector3.ZERO,true,0.08,10)
			exhaust.drum(Vector3.UP*0.15,0.39,0.30,K.WHITE,Vector3.ZERO,true,0.31,10)
			var plume := exhaust.bake(self)
			plume.position = item.pos+(Vector3.DOWN if item.type=="Lift" else Vector3.BACK)*0.75
			plume.rotation.x = PI if item.type=="Lift" else PI/2
			plume.set_meta("engine",item.type)
			plume.hide()
			jets.append(plume)
		elif item.type=="Wing":
			shape.size = Vector3(4.37,0.23,1.79)
		elif item.type=="Leg":
			shape.size = Vector3(0.51,1.12,1.1)
		var hull := CollisionShape3D.new()
		hull.shape = shape
		hull.position = item.pos
		add_child(hull)
		clearance = maxf(clearance,shape.size.y/2-item.pos.y)

	if lamps.count>0:
		brake_lights = lamps.bake(self)
		brake_lights.hide()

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
			var top := (y+1)*Grid.HEIGHT
			if absf(p.x)<5 and absf(p.z+14)<5 and absf(top-Terrain.SPAWN.y)<0.1:
				top += 0.31
			return top
	return 0.0

# Sample the actual wheel positions so long wheelbases meet steps before
# the chassis centre crosses the edge. Keep the centre probe for cliffs.
func _wheel_floor(ground: float, dt: float) -> float:
	var support := ground
	var travel := minf(0.62,0.07+0.12*config.modules.Spring)
	for i in wheels.size():
		var wheel := wheels[i]
		var mount := mounts[i]
		var floor_y := _floor_at(transform*mount)
		if not is_finite(floor_y):
			return INF
		var radius := 0.47 if wheel.get_meta("axle")=="Gear" else 0.86
		support = maxf(support,floor_y+radius-mount.y-clearance)
		var offset := clampf(floor_y+radius-position.y-mount.y,-travel,travel*0.5)
		wheel.position.y = move_toward(wheel.position.y,mount.y+offset,dt*7)
	return support

func spaceworthy() -> bool:
	return config.modules.Core>0 and config.modules.Lift>0 and config.modules.Jet>0

func _physics_process(dt: float) -> void:
	if freeze or not is_instance_valid(world):
		return
	var m: Dictionary = config.modules
	var floor_y := _floor_at(position)
	if road_drive:
		floor_y = _wheel_floor(floor_y,dt)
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
	ride_height = floor_y+clearance
	var throttle := axis(KEY_W,KEY_S)
	var ascend := axis(KEY_SPACE,KEY_CTRL)
	if ascend!=0:
		landing = false
	boost = piloted and Input.is_physical_key_pressed(KEY_SHIFT) and (m.Boost+m.Jet>0)
	var forward := -basis.z
	var speed := linear_velocity.dot(forward)
	var steering: float = clampf(0.4*m.Steer+0.8*m.Tail+0.93*m.Gyro+0.9*m.Rudder,0,1.7)
	var turn := axis(KEY_A,KEY_D)
	var contact := position.y-ride_height < 0.25
	var braking := road_drive and piloted and Input.is_physical_key_pressed(KEY_SPACE)
	var opposing := speed*throttle < -0.5
	if road_drive:
		var lock := 0.49/(1.0+absf(speed)*0.025)
		steer_angle = move_toward(steer_angle,turn*lock,dt*2.7)
		var yaw_rate := speed*tan(steer_angle)*steering/wheelbase
		if contact:
			rotate_y(clampf(yaw_rate,-1.85,1.85)*dt)
		if braking or not contact:
			throttle = 0.0
			boost = false
		elif throttle<0.0 and not opposing:
			throttle *= 0.52
		if brake_lights:
			brake_lights.visible = braking or opposing
	else:
		steer_angle = turn*0.33
		rotate_y(turn*steering*dt*1.8)
	for jet in jets:
		var engine: String = jet.get_meta("engine")
		jet.visible = piloted and (boost or engine=="Lift" or (engine=="Jet" and throttle>0))
		jet.scale.y = (1.7 if boost else 0.8)+0.13*sin(Time.get_ticks_msec()*0.039)
	var power: float = config.thrust*(1.6 if boost else 1.0)
	if m.Hull>0 and not water:
		power *= 0.14
	var accel := forward*throttle*power/mass
	var drag := 0.67 if throttle!=0 else 2.2
	accel -= Vector3(linear_velocity.x,0,linear_velocity.z)*drag
	var grip := 3.2
	if road_drive:
		grip = 0.0 if not contact else (4.0 if braking else 10.0)
		if contact and (braking or opposing):
			accel -= forward*clampf(speed*(1.0/dt-drag),-34.0,34.0)
	accel -= basis.x*linear_velocity.dot(basis.x)*grip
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
	gear_roll = fposmod(gear_roll-speed*dt/0.47,TAU)
	for wheel in wheels:
		var axle: String = wheel.get_meta("axle")
		wheel.rotation = Vector3(gear_roll if axle=="Gear" else rolling,steer_angle if axle=="Steer" else 0.0,0.0)
	for rotor in rotors:
		rotor.rotate_object_local(Vector3.BACK,dt*(23+absf(speed)) if piloted else 0.0)
