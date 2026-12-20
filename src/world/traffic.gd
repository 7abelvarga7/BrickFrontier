extends Node3D
# Each block has a clockwise curb lane. Neighbours supply opposing traffic.
const Kit := preload("res://src/world/kit.gd")
const WHITE := Color("e4e6de")
const BLACK := Color("202735")
const SKY := Color("669ec1")
const PAINT := ["48778e","252836","282b32","8e463a","458e79","edb338","ac3434","c6d6c6","be3d3d","de922a","3184b7"]
const LENGTH := [4.1,6.1,3.8,5.6,5.4,6.3,8.0,9.0,9.0,7.4,10.0]
const COATS := ["ee842e","374357","234775","719585","e7e8e4"]
const LEVEL := 13.42
var lights: Array = []
var batches: Array[MultiMesh] = []
var counts := PackedInt32Array()
var elapsed := 0.0
var accumulator := 0.0
var circuits: Dictionary = {}
var plastic := ShaderMaterial.new()
var glass := ShaderMaterial.new()

func _batch(k: Kit, capacity: int, pane: Kit = null) -> void:
	var mesh := k._surface.commit()
	mesh.surface_set_material(0,plastic)
	if pane and pane.count:
		pane._surface.commit(mesh)
		mesh.surface_set_material(1,glass)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = capacity
	mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	batches.append(mm)
	counts.append(0)

func _vehicle(id: int) -> void:
	var k := Kit.new()
	var g := Kit.new()
	var tint := Color(PAINT[id])
	var d: float = LENGTH[id] * 0.5
	var w := 0.46 if id==2 else (1.18 if id>=6 else 0.99)
	var rail := id==10
	var bus := id>=7 and id!=9
	var floor_y := 0.2 if rail else 0.55
	k.box(Vector3(0,floor_y,0),Vector3(w*2,0.42,d*2),BLACK)
	k.box(Vector3(0,1,0),Vector3(w*1.98,0.64,d*1.96),WHITE if id==1 or rail else tint)
	for side: int in [-1,1]:
		k.box(Vector3(0,0.8,side*d),Vector3(w*1.94,0.19,0.16),Kit.SILVER)
		for end: int in [-1,1]:
			var x := 0.0 if id==2 else side*w
			var z := end*(d-0.8)
			if not rail and (id!=2 or side==1):
				k.drum(Vector3(x,0.52,z),0.52,0.4,BLACK,Kit.Z,false,-1,10)
				k.drum(Vector3(x+side*0.21,0.52,z),0.29,0.05,Kit.SILVER,Kit.Z,false,-1,8)
			k.box(Vector3(side*w*0.68,1.1,end*d),Vector3(w*0.43,0.23,0.12),Color("fff0b7") if end<0 else Kit.RED,Vector3.ZERO,true)
	if id==2:
		k.drum(Vector3(0,2.4,0),0.45,0.73,BLACK)
		k.box(Vector3(0,1.75,0),Vector3(0.82,1,0.85),Color("293f61"))
		g.box(Vector3(0,1.8,-1),Vector3(0.89,0.9,0.1),SKY,Vector3(0.32,0,0))
	else:
		var low := -d+0.2 if id>=5 else -d+1.4
		var high := low+2.1 if id in [5,6,9] else d-(0.22 if bus or id==0 else 1.0)
		var h := 1.55 if id>=5 else 1.02
		for layer in (2 if id==8 else 1):
			var y := 1.3+h/2+layer*(h+0.21)
			for s: int in [-1,1]:
				g.box(Vector3(s*w*0.9,y,(low+high)/2),Vector3(0.06,h,high-low),SKY)
				for m in (6 if bus else 2):
					k.box(Vector3(s*w*0.91,y,lerpf(low,high,m/5.0 if bus else float(m))),Vector3(0.14,h,0.13),tint)
				g.box(Vector3(0,y,low if s<0 else high),Vector3(w*1.78,h,0.08),SKY)
			if id!=4:
				k.box(Vector3(0,y+h/2+0.09,(low+high)/2),Vector3(w*1.97,0.21,high-low+0.18),WHITE if bus else tint)
			k.box(Vector3(0,y-0.25,low+1.35),Vector3(w*1.45,0.62,0.37),BLACK)
			k.drum(Vector3(-0.4,y,low+0.95),0.26,0.52,Kit.GOLD,Vector3.ZERO,false,-1,8)
		if id in [5,6,9]:
			var cargo_h := 1.0 if id==9 else 2.25
			k.box(Vector3(0,1.3+cargo_h/2,(high+d)/2),Vector3(w*2,cargo_h,d-high-0.2),tint)
			for j in 4:
				k.box(Vector3(0,1.3+cargo_h/2,high+0.45+j*(d-high)/4),Vector3(w*2.08,cargo_h,0.12),tint.darkened(0.15))
		if id==1:
			k.box(Vector3(0,0.95,-d-0.13),Vector3(1.34,0.54,0.15),BLACK)
			for s: int in [-1,1]:
				k.box(Vector3(s*0.4,2.64,0),Vector3(0.78,0.28,0.45),Kit.RED if s<0 else Kit.BLUE,Vector3.ZERO,true)
		for s: int in [-1,1]:
			k.drum(Vector3(0.52*s,1.34,-d+0.45),0.21,0.13,tint)
	_batch(k,64,g)

func _ready() -> void:
	glass.shader = load("res://src/world/glass.gdshader")
	plastic.shader = load("res://src/world/traffic.gdshader")
	for i in 11:
		_vehicle(i)
	for i in 5:
		var k := Kit.new()
		var coat := Color(COATS[i])
		for side: int in [-1,1]:
			k.box(Vector3(0.28*side,0.49,0.11*side),Vector3(0.52,0.98,0.68),BLACK)
			k.box(Vector3(0.73*side,1.46,-0.1*side),Vector3(0.32,0.93,0.46),coat)
			k.drum(Vector3(0.73*side,0.97,-0.1*side),0.18,0.22,Kit.GOLD,Kit.Z,false,-1,6)
		k.box(Vector3(0,1.53,0),Vector3(1.12,1.08,0.72),coat)
		k.box(Vector3(0,1.43,0),Vector3(1.14,0.13,0.74),WHITE if i==0 else BLACK)
		k.drum(Vector3(0,2.47,0),0.48,0.8,WHITE if i==4 else Kit.GOLD,Vector3.ZERO,false,-1,10)
		k.drum(Vector3(0,2.93,0),0.55,0.29,coat if i!=1 else BLACK,Vector3.ZERO,false,-1,10)
		k.box(Vector3(0,2.53,-0.436),Vector3(0.62,0.34 if i==4 else 0.11,0.12),BLACK)
		_batch(k,100)
	for phase in 3:
		var k := Kit.new()
		k.drum(Vector3(0,2,0),0.14,4,BLACK)
		k.box(Vector3(0,4,0),Vector3(0.76,1.82,0.44),BLACK)
		for j in 3:
			var hue: Color = [Color("42e689"),Kit.GOLD,Kit.RED][j]
			k.drum(Vector3(0,3.45+j*0.55,-0.25),0.21,0.12,hue if phase==j else hue.darkened(0.85),Kit.X,phase==j,-1,8)
		_batch(k,220)
	var dots := Kit.new()
	for side: int in [-1,1]:
		for end: int in [-1,1]:
			dots.box(Vector3(side*0.75,0.9,end*2),Vector3(0.37,0.29,1.5),WHITE if end<0 else Kit.RED,Vector3.ZERO,true)
	_batch(dots,600)

func _put(id: int, pos: Vector3, dir: Vector3) -> void:
	if counts[id]>=batches[id].instance_count:
		return
	batches[id].set_instance_transform(counts[id],Transform3D(Basis.looking_at(dir),pos))
	counts[id]+=1

func _phase(horizontal: bool) -> int:
	var t := fposmod(elapsed+(0.0 if horizontal else 10.0),20.0)
	return 0 if t<7.5 else (1 if t<9.0 else 2)

func _block(key: Vector2i, origin: Vector3, camera: Vector3, dt: float) -> void:
	var seed_id := key.x*17+key.y*43
	if not circuits.has(key):
		var init := PackedFloat32Array()
		for j in 5:
			init.append(float(j*96+seed_id%96))
		circuits[key]=init
	var cars: PackedFloat32Array = circuits[key]
	for i in 5:
		var u := cars[i]
		var side := floori(u/120.0)
		var t := fmod(u,120.0)
		var fwd: Vector3 = [Vector3.RIGHT,Vector3.BACK,Vector3.LEFT,Vector3.FORWARD][side]
		var inward := fwd.cross(Vector3.UP)
		var corner := origin+Vector3(60,0,60)-60*(fwd+inward)
		var pos := corner+fwd*(8+t*104/110)+inward*3
		if t>110:
			var a := (t-110)*PI/20
			pos = corner+fwd*(112+5*sin(a))+inward*(8-5*cos(a))
			fwd = fwd*cos(a)+inward*sin(a)
		var id := (seed_id+i)%10
		_put(id,pos,fwd)
		if pos.distance_squared_to(camera)<2500:
			lights.append(pos+fwd*5+Vector3.UP)
		var gap := fposmod(cars[(i+1)%5]-u,480.0)
		var move := minf(dt*10,maxf(0,gap-12))
		if t<100 and _phase(side%2==0)!=0:
			move=minf(move,100-t)
		if (pos+fwd*6).distance_squared_to(camera)>36:
			cars[i]=fmod(u+move,480)
	for s in 4:
		var fwd: Vector3 = [Vector3.RIGHT,Vector3.BACK,Vector3.LEFT,Vector3.FORWARD][s]
		var inward := fwd.cross(Vector3.UP)
		var start := origin+Vector3(60,0.16,60)-60*(fwd+inward)
		_put(16+_phase(s%2==0),start+fwd*110+inward*6.6,-fwd)
		for j in 2:
			var phase := fposmod(seed_id+j*101+s*37+elapsed*1.9,202)
			var pos := start+fwd*(9.5+pingpong(phase,101))+inward*(7.12+j*0.52)
			_put(11+(seed_id+s+j)%5,pos,fwd if phase<101 else -fwd)

func _express(camera: Vector3, night: float) -> void:
	for lane in 6:
		var sign_x := 1 if lane>=3 else -1
		var fwd := Vector3.RIGHT*sign_x
		for i in 88:
			# Equal time spacing, stretched time in the two toll lanes.
			var u := fposmod(elapsed*24+lane*205+i*60,5280)
			var offset := 53*sign_x
			var x := u-0.5*clampf(u-270-offset,0,120)-0.5*clampf(u-1410-offset,0,120)
			var pos := Vector3(960+sign_x*(x-900),23.2,-70+4*lane)
			if u>=1920:
				var v:=u-1920
				if v<780:
					pos=Vector3(960+sign_x*900,23.2,-60-v)
					fwd=Vector3.FORWARD
				elif v<2580:
					pos=Vector3(960+sign_x*(1680-v),23.2,-840)
					fwd=Vector3.LEFT*sign_x
				else:
					pos=Vector3(960-sign_x*900,23.2,-840+v-2580)
					fwd=Vector3.BACK
				pos+=fwd.cross(Vector3.UP)*(1.5+3*(lane%3))
			var d := pos.distance_squared_to(camera)
			if d<160000:
				_put((i+lane*3)%10,pos,fwd)
			elif night>0.05 and d<1690000:
				_put(19,pos,fwd)

func _trains(camera: Vector3) -> void:
	const ARC := PI*10
	const HALF := 1600+2*ARC
	for track in 2:
		var direction := 1 if track==0 else -1
		for train in 4:
			for car in 4:
				var u := fposmod((elapsed*25-11*car)*direction+train*HALF/2+track*325,HALF*2)
				var flip := 1 if u<HALF else -1
				u = fmod(u,HALF)
				var x := 200.0+minf(u,1400)
				var z := clampf(u-1400-ARC,0,200)
				var a := clampf((u-1400)/20,0,PI/2)+clampf((u-1600-ARC)/20,0,PI/2)
				var tangent := Vector3(cos(a),0,sin(a))*flip
				var pos := Vector3(900,21.2,120)+Vector3(x-900+20*sin(a),0,z-100-20*cos(a))*flip
				pos += tangent.cross(Vector3.UP)*direction*2.5
				if pos.distance_squared_to(camera)<160000:
					_put(10,pos,tangent*direction)

func step(delta: float, camera: Vector3, night: float) -> void:
	accumulator+=delta
	if accumulator<0.03:
		return
	var dt := minf(accumulator,0.12)
	accumulator=0
	elapsed+=dt
	lights.clear()
	counts.fill(0)
	plastic.set_shader_parameter("night",night)
	var active: Dictionary = {}
	for x in 15:
		for z in 14:
			var start := Vector3(60+120*x,LEVEL,-840+120*z)
			if (start+Vector3(60,0,60)).distance_squared_to(camera)<160000:
				var key := Vector2i(x,z)
				_block(key,start,camera,dt)
				active[key]=circuits[key]
	circuits=active
	_express(camera,night)
	_trains(camera)
	for i in batches.size():
		batches[i].visible_instance_count=counts[i]
