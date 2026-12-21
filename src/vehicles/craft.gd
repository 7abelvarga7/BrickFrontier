extends RigidBody3D
const Assembler := preload("res://src/vehicles/vehicle_assembler.gd")
const Debris := preload("res://src/workshop/debris_pool.gd")
const Pad := preload("res://src/core/pad.gd")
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
const Altitude := preload("res://src/core/day_night.gd")
var orbit := false
var orbit_dismissed:=false
var clearance := 0.55
var landing := false
var boost := false
var kind := 0
var ride_height := 0.0
var last_safe := Vector3.INF
var wheels: Array[Node3D] = []
var mounts: Array[Vector3] = []
var road_drive := false
var wheelbase := 3.0
var steer_angle := 0.0
var brake_lights: MeshInstance3D
var jets: Array[MeshInstance3D] = []
var chassis: Node3D
var wake: MeshInstance3D
var yaw_speed := 0.0
var rotor_speed := 0.0
var clock := 0.0
var road_pitch := 0.0
var road_roll := 0.0
var surface_grip := 1.0
const Ink:=preload("res://src/world/palette.gd")
const Spray:=preload("res://src/vehicles/tyre_spray.gd")
var spray:Spray
var ground_points:=PackedVector3Array()
var loose_surface:=0.0
var contact_fraction:=1.0
var tyre_slip:=0.0
var weather:=0
var last_surface:=0
var rear_axle:=0.0
var envelope:=AABB()
var wheel_roll: Array[float] = []

func assemble(items: Array, index: int, terrain: Stream, g: float) -> void:
	world = terrain
	gravity = g
	kind = index
	design = items.duplicate(true)
	config = Assembler.compile({"parts":items})
	Assembler.install(self,config)
	for box: AABB in config.boxes:
		clearance = maxf(clearance,-box.position.y)
		envelope=envelope.merge(box)
	gravity_scale = 0
	lock_rotation = true
	continuous_cd = true
	can_sleep = false
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	chassis = Node3D.new()
	add_child(chassis)
	rotors = Design.model(items,chassis)
	var m: Dictionary = config.modules
	road_drive = m.Drive>0 and m.Wing+m.Hull+m.Lift+m.Rotor+m.Jet+m.Prop==0
	var front := INF
	var rear := -INF
	for item in chassis.get_children():
		if item.has_meta("axle"):
			wheels.append(item)
			wheel_roll.append(0.0)
			mounts.append(item.position)
			front = minf(front,item.position.z)
			rear = maxf(rear,item.position.z)
	if not wheels.is_empty():
		wheelbase = maxf(1.6,rear-front)
		rear_axle=rear
	if road_drive:
		spray=Spray.new()
		add_child(spray)
	if m.Hull>0:
		var foam := K.new()
		for side: int in [-1,1]:
			for i in 12:
				var spread := side*(1.68+0.19*i)
				foam.box(Vector3(spread,0,0.62*i),Vector3(0.24+0.04*(i%3),0.11,0.51),K.WHITE,Vector3(0,side*0.32,0))
				foam.drum(Vector3(spread-side*0.28,0,0.62*i+0.2),0.13,0.15,Color("98d8ec"),Vector3.ZERO,false,-1,8)
		wake = foam.bake(self)
		wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wake.hide()
	var lamps := K.new()
	for item: Dictionary in items:
		if item.has("mould"):
			# Fleet bodies vary in length and width. Follow the actual red lenses.
			var mould:Dictionary=item.mould
			if mould.glow and item.pos.z>0 and mould.color==K.RED:
				var dims:Vector3=mould.dims
				lamps.box(item.pos+Vector3.BACK*(dims.z*0.5+0.016),Vector3(dims.x,dims.y,0.03),K.RED,Vector3.ZERO,true)
			continue
		if item.has("brick"):
			if item.get("detail","")=="stop":
				lamps.box(item.pos+Vector3.BACK*0.52,Vector3(0.86,0.26,0.06),Color("ff513a"),Vector3.ZERO,true)
			continue
		if item.type=="Frame" and not item.get("deck",false):
			if road_drive:
				for side: int in [-1,1]:
					lamps.box(item.pos+Vector3(side*1.14,0.22,2.29),Vector3(0.47,0.21,0.13),K.RED,Vector3.ZERO,true)
		elif item.type in ["Boost","Jet","Lift"]:
			var exhaust := K.new()
			exhaust.drum(Vector3.UP*0.52,0.33,1.04,K.CYAN,Vector3.ZERO,true,0.08,10)
			exhaust.drum(Vector3.UP*0.15,0.39,0.30,K.WHITE,Vector3.ZERO,true,0.31,10)
			var plume := exhaust.bake(chassis)
			plume.position = item.pos+(Vector3.DOWN if item.type=="Lift" else Vector3.BACK)*0.75
			plume.rotation.x = PI if item.type=="Lift" else PI/2
			plume.set_meta("engine",item.type)
			plume.hide()
			jets.append(plume)
	if lamps.count>0:
		brake_lights = lamps.bake(chassis)
		brake_lights.hide()

func axis(plus: Key, minus: Key) -> float:
	if not piloted:
		return 0.0
	var keys := float(Input.is_physical_key_pressed(plus))-float(Input.is_physical_key_pressed(minus))
	if keys!=0.0:
		return keys
	match plus:
		KEY_W: return Pad.drive()
		KEY_A: return -Pad.move().x
		KEY_SPACE: return Pad.vertical()
	return 0.0

func _floor_at(p: Vector3) -> float:
	last_surface=0
	# Check custom roads plate-by-plate only near the vehicle. Terrain
	# below is block-aligned and can be searched three plates at a time.
	var city := p.x>=48 and world.city_blocked.is_valid()
	if city and road_drive and world.city_pick.is_valid():
		# Wheel suspension needs the actual graded deck instead of quantized steps.
		var sample:Dictionary=world.city_pick.call(p+Vector3.UP*0.55,Vector3.DOWN,4.0)
		if not sample.is_empty() and sample.normal==Vector3i.UP and str(sample.structural_id).begins_with("road/"):
			var at:=Grid.plate_at(sample.position)
			var obstruction:=false
			for i in 7:
				if world.occupied.has(at+Vector3i.UP*i):
					obstruction=true
					break
			if not obstruction: return sample.position.y
	if city or not world.occupied.is_empty():
		var plate := Grid.plate_at(p+Vector3.UP*1.4)
		var lower := maxi(0,plate.y-13)
		for y in range(mini(plate.y,Grid.LAYERS*3-1),lower-1,-1):
			plate.y = y
			if (city and world.city_blocked.call(plate)) or (world.occupied.has(plate) and world.solid(plate)>0):
				return (y+1)*Grid.PLATE_HEIGHT
	var cell := Grid.brick_at(p+Vector3.UP*1.4)
	for y in range(mini(cell.y,Grid.LAYERS-1),-1,-1):
		cell.y = y
		var id := world.block(cell)
		if id==Grid.UNKNOWN:
			return INF
		if id>0:
			last_surface=id
			var top := (y+1)*Grid.HEIGHT
			if absf(p.x)<5 and absf(p.z+14)<5 and absf(top-Terrain.SPAWN.y)<0.1:
				top += 0.31
			return top
	return 0.0

# Sample the actual wheel positions so long wheelbases meet steps before
# the chassis centre crosses the edge. Keep the centre probe for cliffs.
func _wheel_floor(ground: float, dt: float) -> float:
	var support := ground
	var travel := minf(0.88,0.23+0.15*config.modules.Spring)
	var touching:=0
	var dirt:=0.0
	ground_points.clear()
	var slope := Vector2.ZERO
	var centroid:=Vector2.ZERO
	var mean_height:=0.0
	var offsets := Vector2.ZERO
	for i in wheels.size():
		var wheel := wheels[i]
		var mount := mounts[i]
		var patch:=transform*mount
		var floor_y := _floor_at(patch)
		if not is_finite(floor_y):
			return INF
		var radius:float=wheel.get_meta("radius",0.86)
		support = maxf(support,floor_y+radius-mount.y-clearance)
		var error := floor_y+radius-position.y-mount.y
		if error>=-travel and error<1.4:
			touching+=1
			if last_surface in [Ink.SAND,Ink.SOIL,Ink.CLAY]:dirt+=1.0
			elif last_surface in [Ink.GRASS,Ink.FERN,Ink.MOSS,Ink.PINE]:dirt+=0.62
			if mount.z>=rear_axle-0.1:
				patch.y=floor_y
				ground_points.append(patch)
		var distance := Vector2(mount.x,-mount.z)
		var compression:=clampf(error,-travel,travel)
		centroid+=distance
		mean_height+=compression
		slope += distance*compression
		offsets += distance*distance
		var offset := clampf(error-chassis.rotation.z*mount.x+chassis.rotation.x*mount.z,-travel,travel*0.5)
		wheel.position.y = move_toward(wheel.position.y,mount.y+offset,dt*7)
	# Centre the wheel plane before fitting pitch and bank. The double-decker
	# has two rear axles, so even vertical heave used to tilt the body.
	var count:=maxi(1,wheels.size())
	slope-=centroid*(mean_height/count)
	offsets-=centroid*centroid/count
	contact_fraction=float(touching)/count
	if touching>0:loose_surface=move_toward(loose_surface,dirt/touching,dt*5.0)
	road_pitch = clampf(slope.y/maxf(1,offsets.y),-0.18,0.18)
	road_roll = clampf(slope.x/maxf(1,offsets.x),-0.14,0.14)
	return support

func spaceworthy() -> bool:
	return config.modules.Core>0 and config.modules.Lift>0 and config.modules.Jet>0

# Sweep the craft centre against the moving fleet expanded by its hull.
func _traffic_contact(dt:float)->void:
	if not is_instance_valid(world.traffic): return
	var hull:=transform*envelope
	var center:=hull.get_center()
	var half:=hull.size*0.5
	var motion:=linear_velocity*dt
	for obstacle:AABB in world.traffic.nearby:
		var expanded:=AABB(obstacle.position-half,obstacle.size+2*half)
		if expanded.has_point(center) and motion.dot(center-obstacle.get_center())>=0: continue
		var hit:Variant=expanded.intersects_segment(center,center+motion)
		if hit==null: continue
		# Cancel inward speed only. Brushing a car should preserve tangential
		# motion, suspension and the ability to reverse or climb away.
		var contact:Vector3=hit
		var delta:=contact-expanded.get_center()
		var axis: int=(delta/expanded.size).abs().max_axis_index()
		var normal:=Vector3.ZERO
		normal[axis]=signf(delta[axis])
		var incoming:=linear_velocity.dot(normal)
		if incoming<0.0:
			linear_velocity-=normal*incoming*1.06
			motion=linear_velocity*dt

func _physics_process(dt: float) -> void:
	if freeze or not is_instance_valid(world):
		return
	_traffic_contact(dt)
	var m: Dictionary = config.modules
	var floor_y := _floor_at(position)
	if road_drive:
		floor_y = _wheel_floor(floor_y,dt)
	if not is_finite(floor_y):
		linear_velocity = Vector3.ZERO
		return
	var water: bool = world.planet==0 and floor_y<world.water_level(position) and m.Hull>0
	# Reject an abrupt cliff or beach before the spring calculation. Otherwise
	# a hull stepping onto land can turn penetration into a large upward impulse.
	var cliff := floor_y+clearance-position.y > (0.41 if position.x>=46 and world.city_blocked.is_valid() else 1.35)
	var beached: bool = m.Hull>0 and world.planet==0 and not water and last_safe.is_finite() and last_safe.y<world.water_level(position)+1.2
	if last_safe.is_finite() and (cliff or beached):
		position = last_safe
		linear_velocity = Vector3.ZERO
		floor_y = _floor_at(position)
		water = world.planet==0 and floor_y<world.water_level(position) and m.Hull>0
	else:
		last_safe = position
	if water:
		floor_y = world.water_level(position) - clearance*clampf(0.44+mass/(config.displacement*22.68),0.45,0.88)
	ride_height = floor_y+clearance
	var throttle := axis(KEY_W,KEY_S)
	var ascend := axis(KEY_SPACE,KEY_CTRL)
	if ascend!=0:
		landing = false
	boost = piloted and (Input.is_physical_key_pressed(KEY_SHIFT) or Pad.held(JOY_BUTTON_X)) and (m.Boost+m.Jet>0)
	var forward := -basis.z
	var speed := linear_velocity.dot(forward)
	var steering: float = clampf(0.4*m.Steer+0.8*m.Tail+0.93*m.Gyro+0.9*m.Rudder,0,1.7)
	var turn := axis(KEY_A,KEY_D)
	var contact := position.y-ride_height < 0.25
	var braking := road_drive and piloted and (Input.is_physical_key_pressed(KEY_SPACE) or Pad.held(JOY_BUTTON_A))
	var pedal:=absf(throttle)
	var opposing := speed*throttle<0.0 and absf(speed)>0.42
	var yaw_target := 0.0
	clock += dt
	if road_drive:
		weather=int(world.get_meta("road_weather",0)) if world.planet==0 else 0
		var compound:=0.72 if weather==2 else 0.88 if weather==1 else 1.0
		surface_grip=move_toward(surface_grip,compound*(1.0-0.23*loose_surface),dt*1.6)
		contact=contact and contact_fraction>0.0
		# Shorter wheels can turn sharply at parking speed. Limit yaw
		# progressively at cruise and unwind steering faster on release.
		var lock := lerpf(0.65,0.235,smoothstep(1,36,absf(speed)))
		# Progressive steering at speed keeps small stick corrections precise.
		turn=lerpf(turn,turn*absf(turn),0.38*smoothstep(3,19,absf(speed)))
		var returning:=turn*steer_angle<=0 or absf(turn*lock)<absf(steer_angle)
		steer_angle = move_toward(steer_angle,turn*lock,dt*(3.45 if returning else 2.45))
		var yaw_rate := speed*tan(steer_angle)*steering/wheelbase
		if contact:
			# Long, heavy vehicles respond more slowly. Ease off yaw as tyres saturate.
			var load_factor:=clampf(1.0-0.07*(wheelbase-3.0),0.73,1.04)
			var limit := minf(1.95,39.0*load_factor*surface_grip/maxf(1,absf(speed)))
			limit*=lerpf(0.55,1.0,contact_fraction)
			yaw_target = clampf(yaw_rate,-limit,limit)
		if braking or not contact or opposing:
			throttle = 0.0
			boost = false
		elif throttle<0.0:
			throttle *= 0.55*(1.0-smoothstep(9,15,-speed))
			boost=false
		if brake_lights:
			brake_lights.visible = braking or opposing
	else:
		steer_angle = move_toward(steer_angle,turn*0.33,dt*2.7)
		yaw_target = turn*steering*1.8
		if m.Hull>0:
			# Rudders need water flow. Reverse also reverses steering.
			yaw_target *= clampf(speed/7,-1,1) if water else 0.0
		elif m.Wing>0 and config.vertical==0:
			yaw_target *= clampf(speed/16,-0.5,0.85)
			throttle = maxf(throttle,0.0) if not contact else throttle
	var response := 13.0 if road_drive else (5.0 if water else 7.0)
	response *= clampf(sqrt(mass*3.0/inertia.y),0.55,1.25)
	yaw_speed = lerpf(yaw_speed,yaw_target,1-exp(-response*dt))
	rotate_y(yaw_speed*dt)
	forward = -basis.z
	for jet in jets:
		var engine: String = jet.get_meta("engine")
		jet.visible = piloted and (boost or engine=="Lift" or (engine=="Jet" and throttle>0))
		jet.scale.y = (1.7 if boost else 0.8)+0.13*sin(Time.get_ticks_msec()*0.039)
	var power: float = config.thrust*(1.6 if boost else 1.0)
	if m.Hull>0 and not water:
		power *= 0.14
	var accel := forward*throttle*power/mass
	var drag := 0.67 if throttle!=0 else 2.2
	if road_drive and contact:
		# Air resistance grows with speed. Rolling drag brings a released
		# car gently to rest instead of braking hard at highway speed.
		drag=0.095+absf(speed)*0.016+loose_surface*0.16
		if not piloted: drag=2.2
		if is_zero_approx(throttle) and not braking and not opposing:
			accel-=forward*clampf(speed*(1.0/dt-drag),-1.95,1.95)
		if throttle!=0:
			var traction:float=(38.0 if boost else 28.0)*surface_grip
			accel=accel.limit_length(traction*lerpf(0.42,1.0,contact_fraction))
		# Project gravity onto graded decks but hold the parking brake at rest.
		if piloted and not braking:
			accel-=forward*road_pitch*gravity*19.0*smoothstep(0.35,2.4,absf(speed))
	accel -= Vector3(linear_velocity.x,0,linear_velocity.z)*drag
	if not contact and road_drive:
		accel = -Vector3(linear_velocity.x,0,linear_velocity.z)*0.08
	elif water or (m.Wing>0 and config.vertical==0 and not contact):
		# Coasting boats and gliding planes retain momentum after release.
		var coast := 0.49 if water else 0.24
		accel += Vector3(linear_velocity.x,0,linear_velocity.z)*(drag-lerpf(coast,0.67,absf(throttle)))
	var grip := 4.25 if water else 3.2
	if road_drive:
		grip = 0.0 if not contact else (5.0 if braking else 13.0)*surface_grip
		if contact and (braking or opposing):
			var brake_force := (37.0 if braking else 35.0*pedal)*surface_grip
			accel -= forward*clampf(speed*(1.0/dt-drag),-brake_force,brake_force)
	var slip_speed:=linear_velocity.dot(basis.x)
	var lateral:=slip_speed*grip
	if road_drive:
		# A friction ellipse shares available traction between drive and cornering.
		var capacity:=45.0*surface_grip*lerpf(0.55,1.0,contact_fraction)
		var effort:=clampf(absf(accel.dot(forward))/capacity,0,0.95)
		var corner_limit:=capacity*sqrt(1.0-effort*effort)
		if braking:corner_limit*=0.76
		lateral=clampf(lateral,-corner_limit,corner_limit)
		var scrub:=smoothstep(1.7,5.8,absf(slip_speed))
		if braking:scrub=maxf(scrub,smoothstep(6,23,absf(speed)))
		tyre_slip=move_toward(tyre_slip,scrub if contact else 0.0,dt*7)
		var spray_mix:=maxf(tyre_slip,(loose_surface if weather==0 else 1.0)*smoothstep(4,29,absf(speed)))
		var ink:=Color("d5bd8d") if loose_surface>0.3 else Color("9396a4")
		if weather!=0:ink=Color("acd7ef") if weather==1 else K.WHITE
		spray.step(dt,ground_points,linear_velocity,spray_mix if contact else 0.0,ink)
	accel -= basis.x*lateral
	var g := 25.0*gravity
	orbit = spaceworthy() and position.y>=Altitude.ORBIT
	if not orbit:orbit_dismissed=false
	var dy := ride_height-position.y
	var vertical := -g
	if config.vertical>0 and piloted:
		var target := ascend*(lerpf(28,92,smoothstep(140,310,position.y)) if spaceworthy() else 14.0)
		if landing:
			target = -minf(12,maxf(0,-dy*1.8))
		vertical = clampf((target-linear_velocity.y)*4,-g-40,config.vertical/mass-g)
	elif m.Wing>0 and piloted:
		var airspeed := maxf(speed,0.0)
		var lift := Design.lift(config,airspeed)/mass
		# Retract takeoff flaps as airspeed builds. Clear runway-side structures with a loaded wing.
		var flaps:=1.0-smoothstep(36.0,56.0,airspeed)
		vertical = minf(18+flaps*17,lift*(1.0+0.38*flaps)-g)+ascend*17*clampf(airspeed/20,0,1)-linear_velocity.y*1.9
	if dy>=-0.13 and (vertical<=0.0 or landing or (dy>0.0 and ascend<=0)):
		var springs := clampf(135.0+12.0*m.Spring,135.0,255.0)
		if water:
			springs = 62.0
		var damping := 1.65*sqrt(springs)
		if road_drive:
			# Allow the wheel carriers to compress on a bump, then resist
			# rebound more strongly so successive road seams cannot ring.
			damping=(1.42 if linear_velocity.y<0 else 1.94)*sqrt(springs)
		vertical = minf(8.0,dy*springs)-linear_velocity.y*damping
		if absf(dy)<0.04 and absf(linear_velocity.y)<0.25:
			landing = false
	if dy>0.4:
		position.y = minf(ride_height,position.y+0.4)
		linear_velocity.y = maxf(0,linear_velocity.y)
		vertical = 0
	if position.y>=Altitude.CEILING:
		vertical = minf(vertical,-maxf(0,linear_velocity.y)*6.0-(position.y-Altitude.CEILING)*4)
	if not piloted and orbit:
		vertical = -linear_velocity.y*4
	accel.y = vertical
	apply_central_force(accel*mass)
	_animate(dt,speed,accel.dot(forward),contact,water,throttle)

func _animate(dt: float, speed: float, surge: float, contact: bool, water: bool, throttle: float) -> void:
	# Keep the collision frame upright. The model banks around its local
	# pivot without rotating the movement axes or the follow camera.
	var pitch := 0.0
	var bank := 0.0
	if road_drive and contact:
		pitch = road_pitch+clampf(surge*0.002,-0.07,0.055)
		bank = road_roll-clampf(yaw_speed*speed*0.002,-0.09,0.09)
	elif water:
		pitch = clampf(speed*0.004,-0.06,0.105)+0.018*sin(clock*3.1)
		bank = clampf(yaw_speed*speed*0.004,-0.19,0.19)+0.025*sin(clock*2.6)
	elif not contact and not road_drive:
		pitch = clampf(linear_velocity.y*0.016,-0.3,0.32)
		if config.modules.Rotor>0:
			pitch = -throttle*0.21
		bank = clampf(yaw_speed*0.34,-0.52,0.52)
	var blend := 1-exp(-dt*(10 if road_drive else 5))
	chassis.rotation = chassis.rotation.lerp(Vector3(pitch,0,bank),blend)
	if wake:
		wake.visible = water and absf(speed)>2.0 and absf(position.y-world.water_level(position))<1.1
		wake.position = Vector3(0,world.water_level(position)-position.y+0.105+0.03*sin(clock*11),signf(speed)*1.5)
		wake.rotation.y = PI if speed<0 else 0.0
		wake.scale.z = clampf(absf(speed)/24,0.08,1.3)
	for i in wheels.size():
		var wheel := wheels[i]
		var axle: String = wheel.get_meta("axle")
		var radius:float=wheel.get_meta("radius",0.86)
		var local_speed := speed+yaw_speed*mounts[i].x
		wheel_roll[i] = fposmod(wheel_roll[i]-local_speed*dt/radius,TAU)
		# Inner wheel steers more tightly around the same turn centre.
		var steer := 0.0
		if axle=="Steer":
			var tangent := tan(steer_angle)
			steer = atan(wheelbase*tangent/maxf(0.5,wheelbase+mounts[i].x*tangent))
		wheel.basis = (wheel.get_meta("mount_turn") as Basis)*Basis.from_euler(Vector3(wheel_roll[i],steer,0.0))
	var rpm_target := 0.0
	if piloted:
		rpm_target = 25.0 if config.modules.Rotor>0 else 6.0+24*absf(throttle)
	rotor_speed = move_toward(rotor_speed,rpm_target,dt*(48 if piloted else 14))
	for rotor in rotors:
		rotor.rotate_object_local(Vector3.BACK,dt*rotor_speed)

func destroy_vehicle() -> void:
	if not is_instance_valid(world) or not visible:
		return
	var pool := world.get_node_or_null("VehicleDebris") as Debris
	if pool==null:
		pool = Debris.new()
		pool.name = "VehicleDebris"
		world.add_child(pool)
	pool.eject(design,global_transform,linear_velocity)
	piloted = false
	freeze = true
	hide()
