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
var traffic:Node3D
var parcels:Dictionary={}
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
	// Gently shift weight while standing and lift the hips on each stride.
	VERTEX.y+=0.038*abs(gait)*INSTANCE_CUSTOM.z;
	float glance=0.18*sin(clock*1.35+INSTANCE_CUSTOM.x)*smoothstep(2.07,2.19,VERTEX.y);
	mat2 turn=mat2(vec2(cos(glance),sin(glance)),vec2(-sin(glance),cos(glance)));
	VERTEX.xz=turn*VERTEX.xz;
	NORMAL.xz=turn*NORMAL.xz;
}
void fragment(){
	ALBEDO=COLOR.rgb;
	ROUGHNESS=0.29;
	CLEARCOAT=0.22;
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
		var palm:=Vector3(side*0.73,1.32 if bent else 1.1,-0.59 if bent else -0.07)
		k.drum(Vector3(side*0.73,1.94,0),0.23,0.36,coat,Kit.Z,false,-1,8)
		k.drum(palm+Vector3(0,0.04,0.08),0.16,0.28,skin,Kit.Z,false,-1,8)
		for hook:int in [-1,1]:
			k.box(palm+Vector3(0,hook*0.136,-0.084),Vector3(0.26,0.12,0.2),skin,Vector3(hook*0.27,0,0))
	k._surface.set_uv(Vector2.ZERO)
	k.box(Vector3(0,1.57,0),Vector3(1.0,1.03,0.7),coat)
	for side:int in [-1,1]:
		k.box(Vector3(side*0.49,1.58,0),Vector3(0.16,0.97,0.68),coat,Vector3(0,0,-side*0.15))
		k.box(Vector3(side*0.154,1.97,-0.36),Vector3(0.27,0.13,0.05),Kit.WHITE,Vector3(0,0,side*0.57))
	k.box(Vector3(0,1.2,-0.371),Vector3(0.22,0.13,0.05),Kit.SILVER)
	k.drum(Vector3(0,2.1,0),0.3,0.16,skin,Vector3.ZERO,false,-1,10)
	k.box(Vector3(0,1.21,0),Vector3(1.12,0.13,0.72),Kit.WHITE if id in [CREW,RUNNER] else DARK)
	k.drum(Vector3(0,2.52,0),0.49,0.72,skin,Vector3.ZERO,false,-1,14)
	k.drum(Vector3(0,2.96,0),0.55,0.29,hat,Vector3.ZERO,false,0.44,10)
	for side:int in [-1,1]:
		k.drum(Vector3(side*0.18,2.55,-0.451),0.061,0.055,DARK,Kit.X,false,-1,8)
		k.box(Vector3(side*0.18,2.575,-0.483),Vector3(0.03,0.03,0.013),Kit.WHITE)
		k.box(Vector3(side*0.127,2.36,-0.471),Vector3(0.088,0.035,0.038),DARK,Vector3(0,0,side*0.57))
		if id in [OFFICE,CASUAL,COFFEE,READER]:
			k.box(Vector3(side*0.43,2.73,0.13),Vector3(0.19,0.42,0.54),hat)
			k.box(Vector3(side*0.21,2.87,-0.39),Vector3(0.46,0.18,0.22),hat,Vector3(0,0,0.17))
			k.box(Vector3(side*0.19,2.66,-0.461),Vector3(0.16,0.032,0.04),hat)
	if id in [READER,CASUAL]:
		k.box(Vector3(0,2.51,0.4),Vector3(0.83,0.92,0.34),hat)
	if id==RUNNER:
		k.drum(Vector3(0,2.79,0),0.51,0.13,Kit.WHITE,Vector3.ZERO,false,-1,12)
	if id==CREW:
		k.box(Vector3(0,3.095,0),Vector3(0.16,0.09,0.86),hat)
	k.box(Vector3(0,2.34,-0.49),Vector3(0.22,0.05,0.04),DARK)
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
	var moving:=id<READER and seed_id>=0
	var run:=id==RUNNER and moving
	mm.set_instance_transform(counts[id],Transform3D(Basis.looking_at(fwd).scaled(Vector3.ONE*FIGURE_SCALE),p))
	mm.set_instance_custom_data(counts[id],Color(float(seed_id%61)*0.103,_pace(id,absi(seed_id))*3.05 if moving else 1.0,0.66 if run else (0.36 if moving else 0.0),1))
	counts[id]+=1
	total+=1

func _pace(id:int,serial:int)->float:
	var variation:=float((serial*43)%31)*0.024
	return (2.92 if id==RUNNER else 1.05 if id==TOURIST else 1.36)+variation

# Near buildings use their authored south door reservations. Walk to the actual
# threshold, spend time indoors, then leave by the same route.
func _visitors(i:Vector2i,start:Vector3,code:int,eye:Vector3)->void:
	var entry:Dictionary=parcels.get(i,{})
	if entry.get("lod",2)!=0:return
	var lot:RefCounted=entry.rendered
	for band:AABB in lot.nav.bands.get("south_entry",[]):
		var x:=band.get_center().x
		var approach:=AABB(Vector3(x-0.44,0.04,band.end.z),Vector3(0.88,2.1,112.8-band.end.z))
		if not lot.nav.clear(approach,["south_entry"]):continue
		var serial:=code+int(x)*13
		var id:=serial%6
		var step_in:=band.position.z+0.67
		var length:=112.8-step_in
		if length<1.0:continue
		var seconds:=length/_pace(id,serial)
		var phase:=fposmod(clock+serial*0.83,seconds*2+9+serial%12)
		var inbound:=phase<seconds
		if not inbound and phase<seconds+7+serial%12:continue
		var travel:=phase if inbound else seconds-(phase-seconds-7-serial%12)
		var z:=112.8-length*clampf(travel/seconds,0,1)
		var at:=start+Vector3(x,0,z)
		at.y+=Grade.sample_height(at.x,at.z)+0.04+0.34*smoothstep(112,112.8,z)
		if lot.district in [2,3] and band.size.x>=6:
			at.y+=0.44*(1.0-smoothstep(step_in,step_in+1.5,z))
		_put(id,at,Vector3.FORWARD if inbound else Vector3.BACK,serial if travel>0 else -serial,eye)

func _passengers(eye:Vector3)->void:
	if not is_instance_valid(traffic):return
	for stop:Dictionary in traffic.curb_stops:
		var t:float=stop.progress
		if t>=0.92:continue
		var door:Vector3=stop.door
		var toward:Vector3=stop.facing
		var serial:int=stop.serial
		var along:=toward.cross(Vector3.UP)
		var at:=door-along*maxf(0.0,0.46-t)*6.3
		at.y=City.START.y+Grade.offset(at.x,at.z)+0.38
		var board:=clampf((t-0.56)/0.36,0,1)
		# The walk ends on the curb. Transfer into the stationary car only
		# during its dwell and rise onto the passenger step at the door.
		if board>0:
			at+=toward*board*stop.reach
			at.y+=0.32*smoothstep(0.68,1.0,board)-0.16*smoothstep(0.0,0.36,board)
		_put(posmod(serial,6),at,along if t<0.46 else toward,serial if t<0.46 or board>0 else -serial,eye)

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
			var pace:=_pace(kind,serial)
			var walk:=span/pace
			var leg:=walk+(0.22 if kind==RUNNER else 0.9+0.63*(serial%5))
			var phase:=fposmod(serial*0.971+clock,leg*2)
			var forward:=phase<leg
			var t:=phase if forward else phase-leg
			var p:=a+fwd*(lo+clampf(t*pace,0,span) if forward else hi-clampf(t*pace,0,span))
			p.y+=Grade.offset(p.x,p.z)
			var heading:=fwd if forward else -fwd
			if t>walk:heading=heading.rotated(Vector3.UP,0.78*sin(PI*(t-walk)/(leg-walk)))
			_put(kind,p,heading,serial if t<=walk else -serial-1,eye)
	if land_use not in ["lot","park"]: return
	var center:=start+Vector3(60,Grade.terrace(i)*1.2,60)
	if center.distance_squared_to(eye)>180*180: return
	if land_use=="park":
		for s:int in [-1,1]:
			var phase:=fposmod(clock*_pace(RUNNER,code+39*s)+code+s*39,160)
			_put(RUNNER,center+Vector3(pingpong(phase,80)-40,0.32,s*26),Vector3.RIGHT if phase<80 else Vector3.LEFT,code,eye)
			_put(READER if s==1 else COFFEE,center+Vector3(16*s,SEAT_Y,30*s),Vector3.FORWARD*s,code,eye)
	elif i.y!=6:
		_visitors(i,start,code,eye)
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
	_passengers(at)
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
