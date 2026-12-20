extends Node3D
const City := preload("res://src/core/city_contract.gd")
const Grade := preload("res://src/world/elevation_map.gd")
const Kit := preload("res://src/world/kit.gd")
enum { CREW, OFFICE, PATROL, CASUAL, DOCK, TOURIST, RUNNER, READER, COFFEE }
const JACKETS := ["f88024","33425c","214574","a83c48","206869","e8b54d","227e9c","775c8e","1b6562"]
const CAPS := ["f6b623","4a3123","162c4c","40291c","d55332","d9d4af","562c20","c77346","4c2b24"]
const FIGURE_SCALE := 0.62
const SEAT_Y := 0.88 - 0.95 * FIGURE_SCALE
const DARK := Color("202936")
const FACES := [Vector3.RIGHT,Vector3.BACK,Vector3.LEFT,Vector3.FORWARD]
const RANGE_SQUARED := 400.0*400.0
const MAX_CITIZENS := 400
var batches:Array[MultiMesh]=[]
var counts:=PackedInt32Array()
var total:=0
var clock:=0.0
var elapsed:=0.0
var plastic:=ShaderMaterial.new()

func _ready() -> void:
	plastic.shader=Shader.new()
	plastic.shader.code="""shader_type spatial;
uniform float clock;
uniform float night;
void vertex(){
	float gait=sin(INSTANCE_CUSTOM.x+clock*INSTANCE_CUSTOM.y);
	float a=UV.x*gait*INSTANCE_CUSTOM.z;
	float c=cos(a), s=sin(a);
	mat2 swing=mat2(vec2(c,s),vec2(-s,c));
	VERTEX.yz=swing*(VERTEX.yz-vec2(UV.y,0.0))+vec2(UV.y,0.0);
	NORMAL.yz=swing*NORMAL.yz;
}
void fragment(){
	ALBEDO=COLOR.rgb;
	ROUGHNESS=0.36;
	EMISSION=COLOR.rgb*night*0.07;
}"""
	counts.resize(JACKETS.size())
	for id in JACKETS.size():
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=true
		mm.mesh=_figure(id)
		mm.instance_count=96
		mm.visible_instance_count=0
		var node:=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.material_override=plastic
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		batches.append(mm)

func _figure(id:int) -> Mesh:
	var k:=Kit.new()
	var coat:=Color(JACKETS[id])
	var hat:=Color(CAPS[id])
	var seated:=id>=READER
	var skin:=Color("ffbf43")
	var pants:=Color("466582") if id in [CASUAL,TOURIST,DOCK] else DARK
	var drink:=id in [COFFEE,OFFICE]
	for side:int in [-1,1]:
		# Each piece carries a signed rotation and hinge height in UV.
		k._surface.set_uv(Vector2(side,1.04))
		if seated:
			k.box(Vector3(side*0.27,1.15,-0.43),Vector3(0.5,0.4,1.25),pants)
			k.box(Vector3(side*0.27,0.67,-0.82),Vector3(0.5,0.69,0.49),pants)
		else:
			k.box(Vector3(side*0.27,0.56,0),Vector3(0.49,1,0.59),pants)
		k.box(Vector3(side*0.27,0.41 if seated else 0.13,-0.9 if seated else -0.07),Vector3(0.5,0.25,0.77),DARK)
		k._surface.set_uv(Vector2(0 if drink and side==1 else -side,1.95))
		var bent:=side==1 and drink or id==RUNNER or seated
		k.box(Vector3(side*0.73,1.61,-0.21 if bent else 0),Vector3(0.35,0.89,0.47),coat,Vector3(0.65 if bent else 0.0,0,0))
		k.drum(Vector3(side*0.73,1.32 if bent else 1.1,-0.59 if bent else -0.07),0.19,0.3,skin,Kit.Z,false,-1,7)
	k._surface.set_uv(Vector2.ZERO)
	k.box(Vector3(0,1.57,0),Vector3(1.09,1.03,0.7),coat)
	k.box(Vector3(0,1.21,0),Vector3(1.12,0.13,0.72),Kit.WHITE if id in [CREW,RUNNER] else DARK)
	k.drum(Vector3(0,2.52,0),0.47,0.83,skin,Vector3.ZERO,false,-1,10)
	k.drum(Vector3(0,2.96,0),0.55,0.29,hat,Vector3.ZERO,false,0.44,10)
	for side:int in [-1,1]:
		k.box(Vector3(side*0.18,2.53,-0.446),Vector3(0.084,0.126,0.058),DARK)
	k.box(Vector3(0,2.32,-0.47),Vector3(0.22,0.05,0.04),DARK)
	if id in [CREW,PATROL,DOCK,TOURIST]:
		k.box(Vector3(0,2.84,-0.32),Vector3(0.91,0.1,0.72),hat)
	if id in [CREW,DOCK]:
		for side:int in [-1,1]:
			k.box(Vector3(side*0.31,1.61,-0.36),Vector3(0.12,0.9,0.04),Kit.GOLD if id==DOCK else Kit.WHITE)
	if drink:
		k.drum(Vector3(0.73,1.56,-0.67),0.18,0.41,Kit.WHITE,Vector3.ZERO,false,0.22,8)
		k.drum(Vector3(0.73,1.8,-0.67),0.24,0.08,DARK,Vector3.ZERO,false,-1,8)
		k.box(Vector3(0,1.75,-0.36),Vector3(0.15,0.62,0.05),Kit.ORANGE)
	if id==PATROL:
		k.box(Vector3(0,2.98,-0.51),Vector3(0.19,0.2,0.09),Kit.GOLD)
		k.box(Vector3(-0.3,1.8,-0.36),Vector3(0.22,0.23,0.06),Kit.GOLD)
	if id==TOURIST:
		k.box(Vector3(0,1.52,0.49),Vector3(0.94,1,0.48),Kit.RED)
		k.box(Vector3(0,1.65,-0.43),Vector3(0.74,0.4,0.22),DARK)
		k.drum(Vector3(0,1.65,-0.61),0.15,0.21,Kit.SILVER,Kit.X,false,-1,8)
	if id==READER:
		k.box(Vector3(0,1.52,-0.68),Vector3(1.31,0.64,0.13),Color("ae4732"),Vector3(-0.62,0,0))
	return k._surface.commit()

func _put(id:int,p:Vector3,fwd:Vector3,seed_id:int,eye:Vector3) -> void:
	if counts[id]>=batches[id].instance_count or total>=MAX_CITIZENS or p.distance_squared_to(eye)>RANGE_SQUARED: return
	var mm:=batches[id]
	var moving:=id<READER
	var run:=id==RUNNER
	mm.set_instance_transform(counts[id],Transform3D(Basis.looking_at(fwd).scaled(Vector3.ONE*FIGURE_SCALE),p))
	mm.set_instance_custom_data(counts[id],Color(float(seed_id%61)*0.103,9.3 if run else 5.2,0.66 if run else (0.36 if moving else 0.0),1))
	counts[id]+=1
	total+=1

func _block(i:Vector2i,eye:Vector3) -> void:
	var start:=City.origin(i)
	var district:=City.district(i)
	var code:=i.x*347+i.y*109
	var land_use:=Grade.use_for(i)
	for side in 4:
		var horizontal:=side%2==0
		if i.x==9 and horizontal: continue
		var station:=horizontal and i.x in [2,6,8,11] and (i.y+(1 if side==2 else 0)) in [7,9]
		var fwd:Vector3=FACES[side]
		var inside:=fwd.cross(Vector3.UP)
		var a:=start+Vector3(60,0.38,60)-60*fwd-52.85*inside
		# Disjoint walks stay clear of lane crossings, lamp bases and staircases.
		for slot in 3:
			var serial:=code+side*53+slot*19
			var kind:=serial%7
			if slot==0:
				if district==4: kind=CREW if side%2==0 else DOCK
				elif district==0: kind=OFFICE if side%2==0 else PATROL
				elif land_use=="park": kind=RUNNER
			var lo:float=[22,42,76][slot]
			var hi:float=[39,57,98][slot]
			if station:
				if slot!=2: continue
				if side==0: lo=81
				else:
					lo=22
					hi=39
			if not horizontal and i.y==6 and slot==1: continue
			if horizontal and i.y==0 and side==0 and slot==1: continue
			if not horizontal and (i.x==0 and side==3 or i.x==14 and side==1) and slot==1: continue
			var span:=hi-lo
			var phase:=fposmod(serial*0.971+clock*(3.25 if kind==RUNNER else 1.65),span*2)
			var p:=a+fwd*(lo+pingpong(phase,span))
			p.y+=Grade.offset(p.x,p.z)
			_put(kind,p,fwd if phase<span else -fwd,serial,eye)
	if land_use not in ["lot","park"]: return
	var center:=start+Vector3(60,Grade.terrace(i)*1.2,60)
	if center.distance_squared_to(eye)>180*180: return
	if land_use=="park":
		for s:int in [-1,1]:
			var phase:=fposmod(clock*3.25+code+s*39,160)
			_put(RUNNER,center+Vector3(pingpong(phase,80)-40,0.32,s*26),Vector3.RIGHT if phase<80 else Vector3.LEFT,code,eye)
			_put(READER if s==1 else COFFEE,center+Vector3(16*s,SEAT_Y,30*s),Vector3.FORWARD*s,code,eye)
	elif i.y!=6:
		var seat:=start+Vector3(24+14*(code%6),Grade.terrace(i)*1.2+SEAT_Y,16)
		_put(READER if code%2==0 else COFFEE,seat,Vector3.FORWARD,code,eye)

func step(delta:float,at:Vector3,night:float) -> void:
	clock+=delta
	plastic.set_shader_parameter("clock",clock)
	plastic.set_shader_parameter("night",night)
	elapsed+=delta
	if elapsed<0.032: return
	elapsed=0.0
	total=0
	counts.fill(0)
	var cell:=Vector2i(floori((at.x-City.START.x)/City.EDGE),floori((at.z-City.START.z)/City.EDGE))
	# Visit nearest parcels first so the population cap never clears a nearby street.
	for radius in 5:
		for x in range(-radius,radius+1):
			for z in range(-radius,radius+1):
				if maxi(absi(x),absi(z))!=radius: continue
				var i:=cell+Vector2i(x,z)
				if i.x<0 or i.y<0 or i.x>=City.COUNT.x or i.y>=City.COUNT.y: continue
				if (City.origin(i)+Vector3(60,0,60)).distance_squared_to(at)>485*485: continue
				_block(i,at)
	for id in batches.size():
		batches[id].visible_instance_count=counts[id]
