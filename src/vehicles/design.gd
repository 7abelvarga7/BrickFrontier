extends RefCounted
const RoadPlan:=preload("res://src/vehicles/fleet/road_plan.gd")
const Coach := preload("res://src/vehicles/coachwork.gd")
const K := preload("res://src/world/kit.gd")
const Parts := preload("res://src/building/parts.gd")
const Grid := preload("res://src/core/grid.gd")
const NAMES := ["Rover","Bush plane","Speedboat","Star skiff","Helicopter"]
const Catalog := preload("res://src/core/brick_catalog.gd")
const MODULES := Catalog.MODULES
const FINISH := [K.ORANGE, Color("c93640"), Color("2958ac"), Color("13a192"), Color("efbb36"), Color("edece4"), Color("303946"),Color("009b48")]
const FINISH_NAMES := ["Tangerine","Racing red","Azure","Teal","Honey","Ivory","Graphite","Racing green"]
const MASS := Catalog.MASS

static func module(key: String, at: Vector3) -> Dictionary:
	return {"type":key,"pos":at}

static func starter(index: int) -> Array:
	var items := [module("Frame",Vector3.ZERO),module("Seat",Vector3(0,0.93,0)),module("Lamp",Vector3(0,0.11,-2.30))]
	for side: int in [-1,1]:
		match index:
			0:
				for end: int in [-1,1]:
					items.append(module("Steer" if end==-1 else "Drive",Vector3(side*1.55,-0.37,end*1.45)))
					items.append(module("Spring",Vector3(side*1.27,0.1,end*1.45)))
				items.append(module("Boost",Vector3(side*0.92,0,2.3)))
			1:
				items.append(module("Wing",Vector3(side*3.2,0.72,-0.3)))
				items.append(module("Gear",Vector3(side*1.08,-0.78,-0.6)))
			2: items.append(module("Hull",Vector3(side*1.11,-0.42,0)))
			3:
				items.append(module("Jet",Vector3(side*1.53,0,1.6)))
				items.append(module("Wing",Vector3(side*2,0,0.9)))
				items.append(module("Lift",Vector3(side*1.45,-0.47,-0.82)))
				for z: int in [-1,1]:
					items.append(module("Leg",Vector3(side*1.21,-0.93,z*1.4)))
			4: items.append(module("Leg",Vector3(side*1.15,-0.9,0)))
	match index:
		1:
			items.append(module("Tail",Vector3(0,0.89,1.94)))
			items.append(module("Prop",Vector3(0,0,-2.66)))
			items.append(module("Gear",Vector3(0,-0.78,1.62)))
		2:
			items.append(module("Rudder",Vector3(0,-0.37,2.4)))
			items.append(module("Screw",Vector3(0,-0.73,2.86)))
		3,4:
			items.append(module("Gyro",Vector3(0,0,1.94)))
			if index==3:
				items.append(module("Core",Vector3(0,0.85,1.61)))
			else:
				items.append(module("Rotor",Vector3(0,2.23,0)))
				items.append(module("Tail",Vector3(0,0.85,1.96)))
	Coach.outfit(items,index)
	return items

static func weight(part: Dictionary) -> float:
	if part.has("mould") and part.has("brick"):
		var bounds:Vector3=part.mould.dims
		return 0.035+bounds.x*bounds.y*bounds.z*0.49
	if part.has("brick"):
		var size: Vector3 = part.brick.dims
		return size.x*size.y*size.z*0.54
	return MASS[MODULES.find(part.type)]

static func stats(items: Array) -> Dictionary:
	var total_mass := 0.0
	var moment := Vector3.ZERO
	var counts: Dictionary = {}
	for key: String in MODULES:
		counts[key] = 0
	for part: Dictionary in items:
		var value := weight(part)
		if not part.has("brick"):
			counts[part.type] += 1
			if part.type=="Pontoon":
				counts.Hull += 1
			elif part.type=="Cockpit":
				counts.Seat += 1
		total_mass += value
		moment += part.pos*value
	var thrust: float = counts.Drive*530+counts.Prop*1850+counts.Jet*2200+counts.Screw*1400+counts.Rotor*1050
	var vertical: float = counts.Lift*1700+counts.Rotor*1960
	return {"mass":total_mass,"com":moment/maxf(total_mass,0.01),"thrust":thrust,"vertical":vertical,"modules":counts}

static func diagnosis(config: Dictionary) -> String:
	var m: Dictionary = config.modules
	if m.Seat==0:
		return "Add seat"
	if config.thrust==0:
		return "Add propulsion"
	if m.Steer+m.Tail+m.Gyro+m.Rudder==0:
		return "Add steering"
	return ""

static func lift(config: Dictionary, speed: float) -> float:
	return config.modules.Wing*speed*speed*1.45

static func paint_index(items: Array) -> int:
	for item: Dictionary in items:
		if item.has("paint"):
			return clampi(item.paint,0,FINISH.size()-1)
	return 0

static func model(items: Array, root: Node3D) -> Array[Node3D]:
	var k := K.new()
	var rotors: Array[Node3D] = []
	var glass:=K.new()
	var paint: Color = FINISH[paint_index(items)]
	var headlights := 0
	for part: Dictionary in items:
		var p: Vector3 = part.pos
		if part.has("mould") and part.get("type","") not in ["Steer","Drive"]:
			var mould:Dictionary=part.mould
			var orientation:Basis=part.brick.turn if part.has("brick") else part.get("turn",Basis.IDENTITY)
			k.pose=Transform3D(orientation,p)
			var tint:Color=Coach.Ink.COLORS[part.dye] if part.has("dye") else mould.color
			var cylinder:Array=mould.drum
			if cylinder.is_empty():
				var pane:bool=mould.color==RoadPlan.Road.SKY or mould.color==RoadPlan.Road.Detail.SKY
				var target:=glass if pane else k
				target.pose=k.pose
				target.box(Vector3.ZERO,mould.size,tint,mould.rot,mould.glow)
				glass.pose=Transform3D.IDENTITY
			else:
				k.drum(Vector3.ZERO,cylinder[0],cylinder[1],tint,mould.rot,mould.glow,cylinder[2],cylinder[3])
			k.pose=Transform3D.IDENTITY
			continue
		if part.has("brick"):
			Coach.draw(k,part,glass)
			continue
		var turn: Basis = part.get("turn",Basis.IDENTITY)
		k.pose = Transform3D(turn,p-turn*p)
		match part.type:
			"Cargo":
				k.box(p,Vector3(1.95,1.95,1.95),paint)
				for side: float in [-0.72,0.72]:
					k.box(p+Vector3(side,0,0),Vector3(0.16,2,2),K.INK)
			"Coupler":
				k.box(p,Vector3(0.43,0.35,1.3),K.SILVER)
				k.drum(p+Vector3.BACK*0.33,0.39,0.4,K.INK)
				k.drum(p+Vector3.BACK*0.33,0.19,0.41,K.GOLD)
			"Frame":
				if part.get("deck",false):
					k.box(p,Vector3(1.985,0.39,5.985),K.INK)
					for i in 4:
						k.box(p+Vector3(0,0.12*i,-3.02),Vector3(1.42,0.065,0.095),K.SILVER)
					for end:int in [-1,1]:
						k.box(p+Vector3(0,-0.16,end*3.04),Vector3(2.94,0.16,0.2),K.SILVER)
					continue
				k.box(p,Vector3(2.86,0.76,4.5),K.WHITE)
				k.box(p+Vector3.DOWN*0.4,Vector3(2.95,0.23,4.62),K.INK)
				for end: int in [-1,1]:
					for i in 3:
						k.drum(p+Vector3(i-1,0.47,end*1.73),0.296,0.18,K.WHITE)
					k.box(p+Vector3(0,-0.23,end*2.28),Vector3(2.61,0.23,0.17),K.SILVER)
				for side: int in [-1,1]:
					k.box(p+Vector3(side*1.434,0.1,0),Vector3(0.04,0.23,4.41),paint)
					k.box(p+Vector3(side*1.48,-0.23,0),Vector3(0.36,0.11,1.04),K.SILVER)
					k.box(p+Vector3(side*0.68,0.409,-1.69),Vector3(0.28,0.075,0.93),paint)
				for rib in range(-2,3):
					k.box(p+Vector3(rib*0.24,0.09,-2.262),Vector3(0.132,0.29,0.085),K.INK)
			"Seat","Cockpit":
				if part.get("bucket",false):
					for side:int in [-1,1]:
						var seat:=p+Vector3(side*0.49,-0.46,0.08)
						k.box(seat,Vector3(0.91,0.66,1.66),K.INK)
						k.box(seat+Vector3.UP*0.35,Vector3(0.79,0.12,1.42),Color("88412a"))
						k.box(seat+Vector3(0,0.71,0.73),Vector3(0.91,0.96,0.22),K.INK,Vector3(0.17,0,0))
						k.box(seat+Vector3(0,1.15,0.81),Vector3(0.57,0.24,0.24),paint)
					k.drum(p+Vector3(-0.49,0.13,-0.62),0.32,0.08,K.INK,Vector3(1.1,0,0))
					k.drum(p+Vector3(-0.49,0.13,-0.62),0.12,0.1,K.SILVER,Vector3(1.1,0,0))
					continue
				if part.type=="Cockpit":
					k.box(p+Vector3.UP*0.68,Vector3(1.76,0.18,1.84),K.CYAN)
				k.box(p+Vector3.DOWN*0.49,Vector3(2.12,0.18,2.35),K.INK)
				k.box(p+Vector3(0,-0.23,0.42),Vector3(1.84,0.36,0.22),K.INK)
				k.box(p+Vector3(0,-0.25,-0.84),Vector3(2.04,0.24,0.39),K.INK)
				glass.pose=k.pose
				glass.box(p+Vector3.BACK*1.14,Vector3(1.92,0.87,0.05),Color("138bc7"))
				k.box(p+Vector3.UP*0.61,Vector3(2.26,0.17,2.46),paint)
				glass.box(p+Vector3(0,0,-1.18),Vector3(1.89,0.83,0.05),Color("138bc7"))
				for side: int in [-1,1]:
					glass.box(p+Vector3(side*1.062,0.05,-0.23),Vector3(0.05,0.76,1.56),Color("138bc7"))
					for end: int in [-1,1]:
						k.drum(p+Vector3(0.5*side,0.78,0.5*end),0.296,0.18,paint)
					k.box(p+Vector3(side*1.106,0.05,0.21),Vector3(0.11,0.92,0.13),K.INK)
					k.box(p+Vector3(side*1.106,-0.398,-0.24),Vector3(0.12,0.12,1.65),paint)
					k.box(p+Vector3(side*1.164,0.01,-0.98),Vector3(0.25,0.18,0.15),K.SILVER)
					k.box(p+Vector3(side*0.925,0.05,-1.215),Vector3(0.083,1.0,0.075),paint)
				for i in 3:
					k.box(p+Vector3((i-1)*0.38,0,1.18),Vector3(0.26,0.14,0.1),K.CYAN,Vector3.ZERO,true)
			"Drive","Steer","Gear","Wheel":
				var r := 0.47 if part.type=="Gear" else 0.86
				if part.has("mould"):r=part.mould.drum[0]
				var rubber := K.new()
				rubber.drum(Vector3.ZERO,r,0.73,K.INK,K.Z)
				rubber.drum(Vector3.ZERO,r*0.63,0.78,K.SILVER,K.Z)
				rubber.drum(Vector3.ZERO,r*0.43,0.8,Coach.Ink.COLORS[part.dye] if part.has("dye") else paint,K.Z)
				for tooth in 16:
					var angle := tooth*TAU/16
					rubber.box(Vector3.UP.rotated(Vector3.RIGHT,angle)*r,Vector3(0.69,0.067,r*0.23),Color("26344b"),Vector3(angle,0,0))
				for lug in 6:
					var hub := Vector3(0,r*0.49,0).rotated(Vector3.RIGHT,lug*PI/3)
					rubber.drum(hub,r*0.065,0.82,K.INK,K.Z)
				var wheel := rubber.bake(root)
				wheel.position = p
				wheel.basis = turn
				wheel.set_meta("mount_turn",turn)
				wheel.set_meta("axle",part.type)
				wheel.set_meta("radius",r)
			"Spring":
				k.drum(p,0.15,0.75,K.SILVER)
				for ring in 4:
					k.drum(p+Vector3.UP*(ring-1.5)*0.18,0.24,0.1,K.GOLD)
			"Lamp":
				for side: int in [-1,1]:
					k.drum(p+Vector3.RIGHT*side,0.27,0.23,K.CYAN,K.X,true)
				# Keep emissive lenses on every lamp, cap costly lights in dense builds.
				if headlights>=2:
					continue
				headlights += 1
				var head := SpotLight3D.new()
				head.basis = turn
				head.position = p+turn*Vector3.FORWARD*0.3
				head.spot_range = 18
				head.light_energy = 3
				root.add_child(head)
			"Boost","Jet","Lift":
				var axis := Vector3.DOWN if part.type=="Lift" else Vector3.BACK
				var rot := Vector3.ZERO if part.type=="Lift" else K.X
				k.drum(p,0.52,1.42,K.INK,rot)
				for rib in 3:
					k.drum(p+axis*(0.43-rib*0.18),0.555,0.085,paint if rib==1 else K.SILVER,rot)
				k.drum(p+axis*0.69,0.43,0.12,K.CYAN,rot,true)
			"Wing":
				k.box(p,Vector3(4.37,0.23,1.79),K.WHITE)
				for i in 4:
					k.drum(p+Vector3(i-1.5,0.2,0),0.296,0.18,K.WHITE)
				k.box(p+Vector3(signf(p.x)*2.04,0,0),Vector3(0.31,0.34,1.81),paint)
				k.box(p+Vector3(signf(p.x)*1.54,0.116,0),Vector3(0.24,0.042,1.77),paint)
				k.box(p+Vector3(signf(p.x)*2.1,0.29,0.36),Vector3(0.14,0.42,0.94),paint,Vector3(0.2,0,0))
			"Tail","Rudder": k.box(p,Vector3(0.26,1.76,1.1),paint,Vector3(0.27,0,0))
			"Hull","Pontoon":
				k.box(p,Vector3(1.28,0.98,5.45),K.BLUE)
				k.box(p+Vector3(0,0.41,-2.74),Vector3(1.28,0.61,1.35),paint,Vector3(0.48,0,0))
				for i in 5:
					k.drum(p+Vector3(signf(p.x)*0.18,0.575,i-2),0.296,0.18,K.BLUE)
				k.box(p+Vector3(signf(p.x)*0.641,0.15,0),Vector3(0.062,0.23,5.25),K.WHITE)
			"Leg":
				k.drum(p,0.19,0.93,K.SILVER)
				k.box(p+Vector3.DOWN*0.47,Vector3(0.51,0.18,1.1),K.INK)
			"Prop","Screw","Rotor":
				var rotor := Node3D.new()
				root.add_child(rotor)
				rotor.position = p
				rotor.rotation = K.X if part.type=="Rotor" else Vector3.ZERO
				rotor.basis = turn*rotor.basis
				var blades := K.new()
				var span := 9.0 if part.type=="Rotor" else (3.5 if part.type=="Prop" else 1.53)
				for i in 2:
					blades.box(Vector3.ZERO,Vector3(span,0.21,0.15),K.INK,K.Z*i)
					for side: int in [-1,1]:
						blades.box(Vector3(side*span*0.46,0,0).rotated(Vector3.BACK,PI/2*i),Vector3(span*0.064,0.226,0.167),paint,K.Z*i)
				blades.drum(Vector3.ZERO,0.28,1.03,paint,K.X)
				blades.bake(rotor)
				rotors.append(rotor)
			"Core","Gyro":
				k.drum(p,0.48,0.87,K.BLUE)
				k.drum(p,0.51,0.25,K.CYAN,Vector3.ZERO,true)
	# Keep a single fixed body node and a separately sorted pane surface.
	if k.count or glass.count:
		var mesh:=ArrayMesh.new()
		if k.count:
			k._surface.commit(mesh)
			var plastic:=ShaderMaterial.new()
			plastic.shader=K.Toy
			mesh.surface_set_material(0,plastic)
		if glass.count:
			glass._surface.commit(mesh)
			var pane:=ShaderMaterial.new()
			pane.shader=preload("res://src/world/glass.gdshader")
			mesh.surface_set_material(mesh.get_surface_count()-1,pane)
		var fixed:=MeshInstance3D.new()
		fixed.mesh=mesh
		root.add_child(fixed)
	return rotors
