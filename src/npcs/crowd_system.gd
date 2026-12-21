extends Node3D
const City := preload("res://src/core/city_contract.gd")
const Grade := preload("res://src/world/elevation_map.gd")
const Kit := preload("res://src/world/kit.gd")
enum { CREW, OFFICE, PATROL, CASUAL, DOCK, TOURIST, RUNNER, READER, COFFEE }
const FIGURE_SCALE := 0.62
const DARK := Color("202936")
const FACES := [Vector3.RIGHT,Vector3.BACK,Vector3.LEFT,Vector3.FORWARD]
const RANGE_SQUARED := 400.0*400.0
const MAX_CITIZENS := 400
var batches:Array[MultiMesh]=[]
var counts:=PackedInt32Array()
var total:=0
var clock:=0.0
var last_traffic:=-1.0
var elapsed:=0.0
var traffic:Node3D
var parcels:Dictionary={}
var plastic:=ShaderMaterial.new()
const Pilot:=preload("res://src/player/pilot.gd")
const _hip_y:=11.2*0.084
const SHOULDER:=24.99*0.084
const STYLES:=[[1],[0,4,8],[2],[0,3,4,5,6,7,8,9,10],[1,3],[9,3,6],[11,3],[5,7,10],[0,4,6]]
const PRINTS:=[[0,4],[1,13,14],[2],[5,6,7,8,9,12,15],[10,4],[11],[7,8],[12,6],[3]]
var hat_batches:Array[MultiMesh]=[]
var hat_counts:=PackedInt32Array()
var _head_box:AABB
var _torso_box:AABB
var _shoe_cut_y:float
var _motion:=1.0

func _ready()->void:
	var pilot:=Pilot.new()
	var parts:=pilot.outfit if pilot._load_outfit() else _fallback()
	pilot.free()
	_head_box=parts.head.get_aabb()
	_torso_box=parts.torso.get_aabb()
	var leg:AABB=parts.leg_r.get_aabb()
	_shoe_cut_y=leg.position.y+leg.size.y*0.23
	plastic.shader=Shader.new()
	plastic.shader.code="""shader_type spatial;
uniform float clock;
uniform float night;
uniform float hip_y;
uniform float shoulder_y;
uniform float shoe_cut;
uniform sampler2D u_palette : source_color, filter_nearest;
uniform sampler2D u_faces : source_color, filter_nearest;
uniform sampler2D u_torsos : source_color, filter_nearest;
varying flat int part;
varying flat int variant;
varying vec3 rest;
mat2 rot(float a){
	return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
}
void vertex(){
	part=int(round(UV2.x));
	variant=int(floor(INSTANCE_CUSTOM.x));
	rest=VERTEX;
	float seed=fract(INSTANCE_CUSTOM.x)*6.283185;
	float speed=INSTANCE_CUSTOM.y;
	float sit=1.0-INSTANCE_CUSTOM.w;
	float stride=smoothstep(0.0,8.0,speed)*INSTANCE_CUSTOM.z;
	float run=smoothstep(7.5,14.4,speed)*INSTANCE_CUSTOM.z;
	float phase=seed+clock*min(22.0,speed*1.35+5.0*smoothstep(0.0,1.0,speed));
	float cycle=sin(phase);
	float sway=cos(phase)*stride;
	float breath=sin(clock*2.1+seed);
	float lean=(-0.095*stride-0.123*run+0.013*breath)*(1.0-sit);
	if(part==2 || part==3 || part==4 || part==8){
		bool arm=part!=2;
		float pivot=arm?shoulder_y:hip_y;
		float pose=UV2.y*cycle*(0.66*stride+0.33*run)+0.14*run+(arm?0.08+breath*0.034:-lean);
		if(UV2.y>1.5){pose=1.0+0.025*breath;}
		mat2 hinge=rot(mix(pose,arm?1.0:1.48,sit));
		VERTEX.yz=hinge*(VERTEX.yz-vec2(pivot,0.0))+vec2(pivot,0.0);
		NORMAL.yz=hinge*NORMAL.yz;
	}
	if(part>=5 && part<=7){
		mat2 nod=rot(mix(-lean*0.65,-0.065,sit));
		mat2 glance=rot(-sin(clock*1.2+seed)*0.085*(1.0-stride)*(1.0-sit));
		VERTEX.yz=nod*(VERTEX.yz-vec2(2.43,0.0))+vec2(2.43,0.0);
		NORMAL.yz=nod*NORMAL.yz;
		VERTEX.xz=glance*VERTEX.xz;
		NORMAL.xz=glance*NORMAL.xz;
	}
	mat2 roll=rot(0.043*sway);
	VERTEX.xy=roll*VERTEX.xy;
	NORMAL.xy=roll*NORMAL.xy;
	VERTEX.yz=rot(lean)*VERTEX.yz;
	NORMAL.yz=rot(lean)*NORMAL.yz;
	VERTEX.y+=abs(sway)*(0.02+0.065*run)-0.045*stride*cycle*cycle;
}
vec3 dye(int row,int col){return texelFetch(u_palette,ivec2(col,row),0).rgb;}
ivec2 tile(int n,vec2 uv){
	return ivec2(n%4,n/4)*128+ivec2(clamp(uv,vec2(0.0),vec2(0.9999))*128.0);
}
void fragment(){
	int design=variant%16;
	int person=variant/16;
	vec3 color=dye(0,design);
	vec4 ink=vec4(0.0);
	if(part==0 && rest.z<0.0){ink=texelFetch(u_torsos,tile(design,UV),0);}
	if(part==1 || part==2){color=rest.y<shoe_cut?dye(4,person%6):dye(1,person%10);}
	if(part==4 || part==5){color=vec3(1.0,0.59,0.045);}
	if(part==5 && rest.z<0.0 && UV.x>0.0 && UV.x<1.0){ink=texelFetch(u_faces,tile(person%12,UV),0);}
	if(part==6){color=dye(2,person%10);}
	if(part==7){color=dye(3,design==2?1:(design==0?0:person%10));}
	if(part==8){color=COLOR.rgb;}
	ALBEDO=mix(color,ink.rgb,ink.a);
	ROUGHNESS=0.29;
	CLEARCOAT=0.22;
	EMISSION=ALBEDO*night*0.07;
}"""
	plastic.set_shader_parameter("hip_y",_hip_y)
	plastic.set_shader_parameter("shoulder_y",SHOULDER)
	plastic.set_shader_parameter("shoe_cut",_shoe_cut_y)
	_atlases()
	counts.resize(9)
	hat_counts.resize(12)
	for id in 9:batches.append(_batch(_figure(parts,id),128))
	for style in 12:hat_batches.append(_batch(_hat(parts.hair,style),192))

func _batch(mesh:Mesh,capacity:int)->MultiMesh:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=mesh
	mm.instance_count=capacity
	mm.visible_instance_count=0
	var node:=MultiMeshInstance3D.new()
	node.multimesh=mm
	node.material_override=plastic
	node.extra_cull_margin=1.0
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return mm

func _fallback()->Dictionary:
	var parts:Dictionary={}
	var k:=Kit.new()
	k.drum(Vector3(0,2.88,0),0.55,0.94,Kit.GOLD,Vector3.ZERO,false,-1,20)
	k.drum(Vector3(0,3.39,0),0.29,0.14,Kit.GOLD)
	parts.head=k._surface.commit()
	k=Kit.new()
	k.orb(Vector3(0,3.32,0.06),Vector3(1.29,0.58,1.32),DARK)
	k.orb(Vector3(0,3.04,0.39),Vector3(1.22,0.76,0.63),DARK)
	parts.hair=k._surface.commit()
	k=Kit.new()
	k.box(Vector3(0,1.77,0),Vector3(1.16,1.24,0.8),Kit.WHITE)
	for s:int in [-1,1]:
		k.box(Vector3(s*0.57,1.76,0),Vector3(0.13,1.2,0.79),Kit.WHITE,Vector3(0,0,s*0.105))
	k.drum(Vector3(0,2.4,0),0.31,0.18,Kit.WHITE)
	parts.torso=k._surface.commit()
	k=Kit.new()
	k.box(Vector3(0,1.05,0),Vector3(1.34,0.22,0.81),DARK)
	parts.hips=k._surface.commit()
	for s:int in [-1,1]:
		var suffix:="_r" if s<0 else "_l"
		k=Kit.new()
		k.box(Vector3(s*0.336,0.5,0),Vector3(0.64,0.94,0.68),DARK)
		k.box(Vector3(s*0.336,0.12,-0.1),Vector3(0.64,0.24,0.9),DARK)
		parts["leg"+suffix]=k._surface.commit()
		k=Kit.new()
		k.orb(Vector3(s*0.78,SHOULDER,0),Vector3.ONE*0.5,Kit.WHITE)
		k.drum(Vector3(s*0.81,1.75,0),0.22,0.72,Kit.WHITE)
		parts["arm"+suffix]=k._surface.commit()
		k=Kit.new()
		k.drum(Vector3(s*0.81,1.26,-0.06),0.17,0.3,Kit.GOLD,Kit.Z)
		for hook:int in [-1,1]:
			k.box(Vector3(s*0.81,1.26+hook*0.14,-0.19),Vector3(0.25,0.1,0.22),Kit.GOLD)
		parts["hand"+suffix]=k._surface.commit()
	return parts

func _piece(st:SurfaceTool,mesh:Mesh,id:int,hinge:=0.0)->void:
	for surface in mesh.get_surface_count():
		var arrays:=mesh.surface_get_arrays(surface)
		var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
		var indices:PackedInt32Array=[]
		if arrays[Mesh.ARRAY_INDEX]!=null:indices=arrays[Mesh.ARRAY_INDEX]
		for n in (vertices.size() if indices.is_empty() else indices.size()):
			var i:=n if indices.is_empty() else indices[n]
			var v:=vertices[i]
			var uv:=Vector2.ZERO
			if id==5:
				var local:=v-_head_box.get_center()
				uv=Vector2(0.5+atan2(local.x,-local.z)/2.35,0.5-local.y/_head_box.size.y*1.25)
			elif id==0:
				var local:=v-_torso_box.get_center()
				uv=Vector2(0.5+local.x/_torso_box.size.x,0.5-local.y/_torso_box.size.y)
			st.set_uv(uv)
			st.set_uv2(Vector2(id,hinge))
			st.set_color(arrays[Mesh.ARRAY_COLOR][i] if id==8 and arrays[Mesh.ARRAY_COLOR]!=null else Color.WHITE)
			st.set_normal(normals[i])
			st.add_vertex(v)

func _figure(parts:Dictionary,id:int)->Mesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_piece(st,parts.torso,0)
	_piece(st,parts.hips,1)
	_piece(st,parts.head,5)
	var held:=id in [OFFICE,COFFEE,READER]
	for s:int in [-1,1]:
		var suffix:="_r" if s<0 else "_l"
		var swing:=2.0 if held and (s==1 or id==READER) else float(s)
		_piece(st,parts["leg"+suffix],2,-s)
		_piece(st,parts["arm"+suffix],3,swing)
		_piece(st,parts["hand"+suffix],4,swing)
	if held:
		var k:=Kit.new()
		var palm:Vector3=parts.hand_l.get_aabb().get_center()
		if id==READER:
			palm.x=0
			k.box(palm,Vector3(1.6,0.13,0.8),Kit.RED,Vector3(-0.4,0,0))
			k.box(palm+Vector3(0,0.075,0),Vector3(1.53,0.05,0.73),Kit.WHITE,Vector3(-0.4,0,0))
		else:
			var axis:=Vector3.UP.rotated(Vector3.RIGHT,-1.0)
			k.drum(palm+axis*0.08,0.16,0.43,Kit.WHITE,Vector3(-1,0,0),false,0.21,10)
			k.drum(palm+axis*0.32,0.22,0.07,DARK,Vector3(-1,0,0))
		_piece(st,k._surface.commit(),8,2.0)
	st.index()
	return st.commit()

func _hat(hair:Mesh,style:int)->Mesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if style==0:
		_piece(st,hair,6)
	else:
		var k:=Kit.new()
		var crown:=Vector3(0,_head_box.end.y-0.18,0)
		var soft:=style in [4,5,6,7,10]
		if style==11:_piece(st,hair,6)
		elif style in [2,9]:
			k.drum(crown+Vector3.UP*0.15,0.59,0.43,DARK,Vector3.ZERO,false,0.69 if style==2 else 0.46,16)
		else:
			k.orb(crown+Vector3.UP*0.09,Vector3(1.32,0.73,1.34),DARK)
		if style in [1,8,9,11]:
			k.drum(crown,0.92 if style==9 else 0.67,0.15 if style==8 else 0.09,DARK,Vector3.ZERO,false,-1,16)
		if style in [2,3,11]:
			k.box(crown+Vector3(0,-0.03,-0.61),Vector3(1,0.08,0.62),DARK,Vector3(-0.12,0,0))
		if style==1:k.box(crown+Vector3.UP*0.32,Vector3(0.16,0.31,0.98),DARK)
		if style==8:k.orb(crown+Vector3.UP*0.49,Vector3.ONE*0.28,DARK)
		if soft:
			k.orb(crown+Vector3(0,-0.25,0.38),Vector3(1.22,0.96,0.72),DARK)
			if style==4:k.orb(crown+Vector3(-0.19,0.03,-0.44),Vector3(0.96,0.41,0.52),DARK)
			if style==6:k.orb(crown+Vector3(0,-0.49,0.83),Vector3(0.55,1.22,0.55),DARK)
			if style==7:
				for n in 10:k.orb(crown+Vector3(0.53,0.1,0).rotated(Vector3.UP,n*TAU/10),Vector3.ONE*0.69,DARK)
			if style in [5,10]:
				for s:int in [-1,1]:
					for n in (3 if style==10 else 1):
						k.orb(crown+Vector3(s*(0.49+0.07*(n%2)),-0.29-n*0.39,0.14),Vector3(0.39,0.93,0.87),DARK)
		_piece(st,k._surface.commit(),6 if soft else 7)
	st.index()
	return st.commit()

static var textures:Dictionary={}
func _atlases()->void:
	if textures.is_empty():
		var palette:=Image.create(16,5,false,Image.FORMAT_RGBA8)
		var rows:=["ff7921 344561 204478 23796e d36c34 9658ae b43943 35a6c0 355c97 292938 e8aa38 da5645 488366 77bedd edefee 993f62",
			"26354d 315073 466582 523e3a 193443 727484 282936 475d52 764339 345a8a",
			"43291c 201821 854331 bb602f ebba61 484047 b0a59a 633b26 382328 953d2b",
			"ffbb26 172d54 b83736 245686 f0dbac 37906d d16722 893a69 534660 e3e8ec",
			"191e28 4b352d 782f2a e2e1d6 273753 373338"]
		for y in rows.size():
			var colors:=String(rows[y]).split(" ")
			for x in 16:palette.set_pixel(x,y,Color(colors[x%colors.size()]))
		var faces:=Image.create(512,384,false,Image.FORMAT_RGBA8)
		var shirts:=Image.create(512,512,false,Image.FORMAT_RGBA8)
		for n in 12:_face(faces,n)
		for n in 16:_shirt(shirts,n)
		textures={"u_palette":ImageTexture.create_from_image(palette),"u_faces":ImageTexture.create_from_image(faces),"u_torsos":ImageTexture.create_from_image(shirts)}
	for key:String in textures:plastic.set_shader_parameter(key,textures[key])

func _rect(img:Image,n:int,x:int,y:int,w:int,h:int,c:=DARK)->void:
	img.fill_rect(Rect2((n%4)*128+x,(n>>2)*128+y,w,h),c)

func _dot(img:Image,n:int,x:int,y:int,r:int,c:=DARK)->void:
	for dy in range(-r,r+1):
		var dx:=floori(sqrt(r*r-dy*dy))
		_rect(img,n,x-dx,y+dy,2*dx+1,1,c)

func _face(img:Image,n:int)->void:
	var skin:=Color("ffca3c")
	var brown:=Color("663826")
	if n==10:
		_dot(img,n,64,78,38,brown)
		_dot(img,n,64,69,32,skin)
	for s:int in [-1,1]:
		var x:=64+s*24
		if n in [2,3]:
			_dot(img,n,x,57,20)
			if n==3:_dot(img,n,x,57,16,skin)
			_rect(img,n,59,52,10,5)
		if n==6 and s==1:_rect(img,n,x-9,55,18,4)
		else:
			_dot(img,n,x,57,7)
			_dot(img,n,x-2,54,2,Color.WHITE)
		if n in [7,9,11]:
			for j in 22:_rect(img,n,x-11+j,35+(s*(11-j)/3 if n==11 else 0),1,4)
		if n==8:
			for j in 3:_dot(img,n,x+s*(j*6+2),71+5*(j%2),2,brown)
		if n==4:
			for j in 23:_dot(img,n,64+s*j,77+j/4,5,brown)
	if n==5:_dot(img,n,64,103,10,brown)
	if n==7:
		_dot(img,n,64,87,11)
		_dot(img,n,64,87,6,brown)
	elif n==9:_rect(img,n,48,88,32,4)
	else:
		for x in range(-23,24):
			var y:=92-roundi(x*x*0.018)
			_rect(img,n,64+x,y,1,4)
			if n in [1,11]:
				_rect(img,n,64+x,81,1,y-80)
				if y>86:_rect(img,n,64+x,84,1,y-85,Color.WHITE)

func _shirt(img:Image,n:int)->void:
	var ivory:=Color("f7f3df")
	var gold:=Color("ffbf30")
	var navy:=Color("293656")
	match n:
		0,4,10:
			for x:int in [29,86]:_rect(img,n,x,0,13,128,ivory if n==0 else navy)
			_rect(img,n,0,83,128,12,ivory if n==0 else navy)
			if n==4:_rect(img,n,28,47,72,81,navy)
			_rect(img,n,55,81,18,15,gold)
		1,12,14:
			for y in 72:
				var w:=28-y/3
				_rect(img,n,64-w,y,w*2,1,ivory if n!=14 else navy)
				_rect(img,n,56-w,y,8,1,navy)
				_rect(img,n,64+w,y,8,1,navy)
			if n==1:_rect(img,n,58,8,12,58,Color("d32839"))
			for y:int in [79,99,119]:_dot(img,n,64,y,4,gold)
			if n==14:
				_rect(img,n,89,52,7,30,Color.RED)
				_rect(img,n,77,66,33,23,navy)
		2,13:
			_rect(img,n,62,0,4,128)
			for x:int in [20,79]:_rect(img,n,x,56,29,6)
			if n==2:
				_dot(img,n,94,46,13,gold)
				_dot(img,n,94,46,6,navy)
				_rect(img,n,0,108,128,15)
			else:_rect(img,n,89,37,5,31,navy)
		3:
			for x:int in [38,83]:_rect(img,n,x,0,7,49,ivory)
			_rect(img,n,25,40,78,88,ivory)
			_dot(img,n,64,74,16,Color("286549"))
		5:
			for x:int in [46,78]:_rect(img,n,x,0,5,49,ivory)
			_rect(img,n,25,79,78,35,navy)
		6,7,15:
			for y in range(10,128,24):
				_rect(img,n,0,y,128,5 if n==15 else 10,ivory if n==7 else navy)
				if n==6:_rect(img,n,y,0,9,128,Color("4a193caa"))
			if n==15:_rect(img,n,60,0,8,128,ivory)
		8:
			for y in 44:
				for s:int in [-1,1]:_rect(img,n,83+s*(16-y/3),31+y,8,1,ivory)
			for y:int in [103,116]:_rect(img,n,0,y,128,6,ivory)
		9:
			for y in 128:_rect(img,n,30+y/2,y,7,1,ivory)
			_rect(img,n,74,63,35,6,gold)
		11:
			for x:int in [33,88]:_rect(img,n,x,0,7,58)
			_rect(img,n,24,52,80,46)
			_dot(img,n,64,75,20,ivory)
			_dot(img,n,64,75,15,navy)
			_dot(img,n,59,70,4,Color.WHITE)

func _emit(id:int,pose:Transform3D,serial:int,moving:float,sit:float)->void:
	serial=absi(serial)
	var styles:Array=STYLES[id]
	var prints:Array=PRINTS[id]
	var style:int=styles[(serial/7+serial)%styles.size()]
	var design:int=prints[(serial/5+serial)%prints.size()]
	var person:=(serial*17+serial/11)%12
	var data:=Color(design+16*person+float(serial%8)*0.125,_pace(id,serial)*4.2,moving,1.0-sit)
	var mm:=batches[id]
	mm.set_instance_transform(counts[id],pose)
	mm.set_instance_custom_data(counts[id],data)
	counts[id]+=1
	total+=1
	var hat:=hat_batches[style]
	if hat_counts[style]<hat.instance_count:
		hat.set_instance_transform(hat_counts[style],pose)
		hat.set_instance_custom_data(hat_counts[style],data)
		hat_counts[style]+=1

func _put(id:int,p:Vector3,fwd:Vector3,seed_id:int,eye:Vector3)->void:
	if counts[id]>=batches[id].instance_count or total>=MAX_CITIZENS or p.distance_squared_to(eye)>RANGE_SQUARED:return
	var moving:=_motion if id<READER and seed_id>=0 else 0.0
	_emit(id,Transform3D(Basis.looking_at(fwd).scaled(Vector3.ONE*FIGURE_SCALE),p),absi(seed_id),moving,float(id>=READER))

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
		if absf(Grade.sample_height(start.x+x,start.z+band.end.z)-Grade.sample_height(start.x+x,start.z+112.8))>1.2:continue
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

# The driver and the approaching pedestrian use the same head, coat, limbs
# and gait phase. A single per-instance channel folds the rig into the seat.
const UNIFORMS:=[CASUAL,CREW,DOCK,PATROL]
const Road:=preload("res://src/vehicles/fleet/road.gd")

func _driver(ride:Array,serial:int,t:float,leaving:bool)->void:
	var pose:Transform3D=ride[1]
	var model:int=ride[2]
	var bus:=model in [7,8]
	var kind:int=UNIFORMS[posmod(serial,UNIFORMS.size())]
	if total>=MAX_CITIZENS or counts[kind]>=batches[kind].instance_count:return
	var hip:=Vector3(0.69,1.58,-3.84) if bus else Vector3(0.36,1.42,Road.cab_front(model)+0.95)
	hip*=Road.VEHICLE_SCALE
	var sit:=smoothstep(0.33,1.45,t)
	var size:=lerpf(FIGURE_SCALE,0.49 if not bus else 0.56,sit)
	var seat:=pose*hip-Vector3.UP*(size*_hip_y)
	var heading:=-pose.basis.z
	var point:=seat
	if t<1.45:
		# Approach the trailing edge from the sidewalk, then turn into the
		# opening. The incoming commuter waits until the previous one clears.
		var curb:=pose*Vector3(3.43,0,hip.z+0.74)
		var walk:=-1.0 if leaving else 1.0
		curb-=heading*walk*maxf(0.0,-t)*1.58
		curb.y=City.START.y+Grade.offset(curb.x,curb.z)+0.38
		var step:=pose*Vector3(1.71,0.035,hip.z+0.60)
		point=curb.lerp(step,smoothstep(0,0.7,t)).lerp(seat,smoothstep(0.7,1.45,t))
		var side:=-pose.basis.x*walk
		heading=heading.slerp(side,smoothstep(-0.15,0.18,t)).slerp(-pose.basis.z,sit)
	var moving:=1.0-smoothstep(0.38,0.76,t)
	_emit(kind,Transform3D(Basis.looking_at(heading).scaled(Vector3.ONE*size),point),absi(serial),moving,sit)

func _drivers()->void:
	for ride:Array in traffic.drivers:
		if traffic.taken.get(ride[0],-1.0)>traffic.elapsed:continue
		var age:float=ride[3]
		var serial:int=ride[4]
		if age<0:
			_driver(ride,serial,2.0,false)
		else:
			var previous:=serial-int(age>=traffic.CHANGE_TIME/2)
			_driver(ride,previous,1.95-age,true)
			_driver(ride,previous+1,age-3.78,false)

func _passengers(eye:Vector3)->void:
	if not is_instance_valid(traffic):return
	_drivers()
	traffic.skyline.passengers(self,eye)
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

# Distances run clockwise from the NW corner. Keep whole walks connected
# across corners, splitting only at river banks, stairs and overpass pillars.
const SIDE:=106.0
const LOOP:=4*SIDE
var walks:Dictionary={}
func _routes(i:Vector2i)->Array[Vector2]:
	var gaps:Array[Vector2]=[]
	for side in 4:
		var base:=side*SIDE
		if i.x==9 and side%2==0:
			gaps.append(Vector2(base-3,base+SIDE+3))
		elif side%2==0 and i.x in [2,6,8,11] and i.y+(1 if side==2 else 0) in [7,9]:
			gaps.append(Vector2(base+47,base+90) if side==0 else Vector2(base+16,base+59))
		elif side==0 and i.y==0:
			gaps.append(Vector2(base+14,base+92))
		elif side%2==1 and i.y==6:
			gaps.append(Vector2(base+31,base+78))
		elif (side==3 and i.x==0 or side==1 and i.x==14) and i.y<6:
			gaps.append(Vector2(base+44,base+62))
	var routes:Array[Vector2]=[]
	if gaps.is_empty():
		routes.append(Vector2(0,LOOP))
	for index in gaps.size():
		var a:=gaps[index].y
		var b:=gaps[(index+1)%gaps.size()].x+(LOOP if index==gaps.size()-1 else 0.0)
		if b-a>65:routes.append(Vector2(a,b-a))
	return routes

var _delays:Dictionary={}
var _tick:=0.0
var _walker:=Vector3.INF

func _walk(center:Vector3,heights:Vector4,u:float,sign_dir:float,id:int,serial:int,eye:Vector3,turn:float,key:Vector4i,speed:float)->void:
	var side:=floori(u/SIDE)%4
	var t:=fmod(u,SIDE)
	var fwd:Vector3=FACES[side]
	var inside:=fwd.cross(Vector3.UP)
	var lane:=7.45 if sign_dir>0 else 7.05
	if turn>=0:lane=lerpf(lane,14.5-lane,smoothstep(0,1,turn))
	var extent:=60.0-lane
	var tangent:=extent-1.0
	var p:=center+fwd*((t-53)*tangent/52.0)-inside*extent
	if t<1 or t>105:
		var first:Vector3=FACES[(side+3)%4] if t<1 else fwd
		var second:=first.cross(Vector3.UP)
		var angle:=(t+1 if t<1 else t-105)*PI/4
		p=center+(first-second)*tangent+first*sin(angle)-second*cos(angle)
		fwd=first*cos(angle)+second*sin(angle)
	var along:Vector3=FACES[side]
	var fraction:=clampf(((p-center).dot(along)+48)/96,0,1)
	p.y+=lerpf(heights[side],heights[(side+1)%4],fraction)
	var heading:=fwd*sign_dir
	if turn>=0:heading=heading.rotated(Vector3.UP,PI*smoothstep(0,1,turn))
	if turn<0 and _walker.is_finite():
		var delta:=_walker-p
		if absf(delta.y)<2.0:
			delta.y=0
			if delta.length_squared()<1.45*1.45 and delta.normalized().dot(heading)>0.25:
				_delays[key]=float(_delays.get(key,0.0))+_tick
				speed=0.0
	_motion=speed
	_put(id,p,heading,serial,eye)
	_motion=1.0

func _block(i:Vector2i,eye:Vector3) -> void:
	var start:=City.origin(i)
	var district:=City.district(i)
	var code:=i.x*347+i.y*109
	var land_use:=Grade.use_for(i)
	if not walks.has(i):
		var corners:=Vector4(Grade.junction(i),Grade.junction(i+Vector2i.RIGHT),Grade.junction(i+Vector2i.ONE),Grade.junction(i+Vector2i.DOWN))*1.2
		walks[i]=[_routes(i),corners]
	var sidewalk:=start+Vector3(60,0.38,60)
	for route:Vector2 in walks[i][0]:
		var people:=roundi(route.y*12/LOOP)
		for slot in people:
			if total>=MAX_CITIZENS:return
			var serial:=code+int(route.x)*17+slot*19
			var kind:=serial%7
			if slot%3==0:
				if district==4:kind=CREW if slot%2==0 else DOCK
				elif district==0:kind=OFFICE if slot%2==0 else PATROL
				elif land_use=="park":kind=RUNNER
			var pace:=_pace(kind,serial)
			var direction:=1.0 if serial%2 else -1.0
			var key:=Vector4i(i.x,i.y,int(route.x),slot)
			var speed:=1.0
			var phase:=(clock-float(_delays.get(key,0.0)))*pace+code*0.971+slot*route.y/people
			var u:=direction*phase
			var turn:=-1.0
			if route.y<LOOP:
				var wait:=float(1+serial%2)*0.85*pace
				var duration:=route.y+1.6
				var leg:=duration+wait
				phase=fposmod(phase+(leg if direction<0 else 0.0),2*leg)
				direction=1.0 if phase<leg else -1.0
				var distance:=fmod(phase,leg)
				var edge:=minf(distance,duration-distance)
				speed=smoothstep(0.0,1.6,edge)
				# Integrate the speed ramp so the feet and world motion stop together.
				var q:=clampf(edge/1.6,0.0,1.0)
				var ramp:=1.6*q*q*q*(1.0-0.5*q)
				var travel:=distance-0.8
				if edge<1.6:travel=ramp if distance<1.6 else route.y-ramp
				if distance>duration:turn=(distance-duration)/wait
				u=route.x+(travel if direction>0 else route.y-travel)
			_walk(sidewalk,walks[i][1],fposmod(u,LOOP),direction,kind,serial,eye,turn,key,speed)
	if land_use not in ["lot","park"]: return
	var center:=start+Vector3(60,Grade.terrace(i)*1.2,60)
	if center.distance_squared_to(eye)>180*180: return
	if land_use=="park":
		for s:int in [-1,1]:
			# Two parallel runs joined by semicircular turns on the park path.
			var leg:=76.0+PI*1.6
			var phase:=fposmod(clock*_pace(RUNNER,code+78+39*s)+code+s*39,2*leg)
			var d:=1.0 if phase<leg else -1.0
			var travel:=fmod(phase,leg)
			var a:=maxf(0,travel-76)/1.6
			var point:=center+Vector3(d*(minf(travel,76)-38+1.6*sin(a)),0.32,s*26-d*1.6*cos(a))
			point.y=City.START.y+Grade.sample_height(point.x,point.z)+0.32
			_put(RUNNER,point,Vector3(cos(a),0,sin(a))*d,code+78+39*s,eye)
			var seat:=center+Vector3(16*s,0,30*s)
			seat.y=City.START.y+Grade.sample_height(seat.x,seat.z)+0.88-_hip_y*FIGURE_SCALE
			_put(READER if s==1 else COFFEE,seat,Vector3.FORWARD*s,code,eye)
	elif i.y!=6:
		_visitors(i,start,code,eye)
		var entry:Dictionary=parcels.get(i,{})
		if entry.get("lod",2)!=0:return
		var benches:Array=entry.rendered.nav.bands.get("bench",[])
		if benches.is_empty():return
		var bench:AABB=benches[code%benches.size()]
		var seat:=start+bench.get_center()
		seat.y=center.y+0.84-_hip_y*FIGURE_SCALE
		_put(READER if code%2==0 else COFFEE,seat,Vector3.FORWARD,code,eye)

func step(delta:float,at:Vector3,night:float) -> void:
	clock+=delta
	plastic.set_shader_parameter("clock",clock)
	plastic.set_shader_parameter("night",night)
	elapsed+=delta
	# Follow the exact traffic render tick so fast cars never leave drivers behind.
	if is_instance_valid(traffic):
		if traffic.elapsed==last_traffic:return
		last_traffic=traffic.elapsed
	elif elapsed<0.032:return
	_tick=elapsed
	_walker=Vector3.INF
	if is_instance_valid(traffic):
		var walker:Variant=traffic.get("walker")
		if walker is Vector3:_walker=walker
		elif walker is Node3D:_walker=walker.global_position
	elapsed=0.0
	total=0
	counts.fill(0)
	hat_counts.fill(0)
	_passengers(at)
	var cell:=Vector2i(floori((at.x-City.START.x)/City.EDGE),floori((at.z-City.START.z)/City.EDGE))
	# Visit nearest parcels first so the population cap never clears a nearby street.
	for radius in 5:
		for x in range(-radius,radius+1):
			for z in range(-radius,radius+1):
				if total>=MAX_CITIZENS:break
				if maxi(absi(x),absi(z))!=radius: continue
				var i:=cell+Vector2i(x,z)
				if i.x<0 or i.y<0 or i.x>=City.COUNT.x or i.y>=City.COUNT.y: continue
				if (City.origin(i)+Vector3(60,0,60)).distance_squared_to(at)>485*485: continue
				_block(i,at)
	for id in batches.size():
		batches[id].visible_instance_count=counts[id]
	for style in hat_batches.size():
		hat_batches[style].visible_instance_count=hat_counts[style]
