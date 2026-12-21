extends Node3D
const Letters:=preload("res://src/world/signage/boards.gd")
const Layout := preload("res://src/ui/hud_layout.gd")
const Foliage := preload("res://src/assets/bricks/foliage.gd")
const Sites := preload("res://src/world/settlements/foundations.gd")
const Districts := preload("res://data/blueprints/settlements.gd")
var waypoints: Array[Sprite3D] = []
var glazing := K.new()
const K := preload("res://src/world/kit.gd")
const Print := preload("res://src/world/prints.gd")
const Pilot := preload("res://src/player/pilot.gd")
const Terrain := preload("res://src/world/terrain.gd")
const Grid := preload("res://src/core/grid.gd")
const Stream := preload("res://src/world/stream.gd")
var coins: Array[Node3D] = []
var lamps: Array[Vector3] = []
var people: Array[Node3D] = []
var props := K.new()
var rocket: Node3D
var rover: Node3D
var road := Color("465570")
var world: Stream
var walls := StaticBody3D.new()
var skiff := Node3D.new()
var beacon := Vector3(9,0,-16)
var signs: Array[Sprite3D] = []
var finish := ShaderMaterial.new()

func _solid(p: Vector3, size: Vector3) -> void:
	world.protected.append(AABB(p+position-size/2,size))
	Stream.collider(walls,AABB(p-size/2,size))

func lamp(p: Vector3, _col: Color) -> void:
	lamps.append(p+position)

func shop(side: int, label: String, trim: Color) -> void:
	var p := Vector3(side*10.5,0,-1)
	var cream := Color("e6c095" if side<0 else "85a5ad")
	for col in 8:
		var b:=p+Vector3((col-3.5)*1.0,6.45,2.77)
		props.box(b,Vector3(0.82,0.22,0.43),K.GOLD if col%2 else K.INK)
	for edge:int in [-1,1]:
		var duct:=p+Vector3(edge*5.12,2.9,-1.45)
		props.drum(duct,0.32,5.8,K.SILVER)
		for j in 3:
			props.drum(duct+Vector3.UP*(2*j-2),0.38,0.24,trim)
	props.box(p+Vector3(0,3,-2.8),Vector3(10,6,0.4),cream)
	for edge: int in [-1,1]:
		props.box(p+Vector3(edge*4.8,3,0),Vector3(0.4,6,6),cream)
		props.box(p+Vector3(edge*3.6,7,-1),Vector3(1.6,1.4,3),K.SILVER)
		for vent in 4:
			props.box(p+Vector3(edge*3.6,6.6+vent*0.25,0.54),Vector3(1.4,0.14,0.08),K.INK)
	props.box(p+Vector3(0,5.25,0),Vector3(10,1.45,6),cream)
	props.box(p+Vector3(0,0.53,0),Vector3(10,1.06,6),cream)
	_solid(p+Vector3.UP*3,Vector3(10,6,6))
	for i in 5:
		var x := float(i-2)*1.75
		Print.add(self,"screen",p+Vector3(x,2.97,-2.54),Vector2(1.35,1.19))
		glazing.box(p+Vector3(x,3,2.82),Vector3(1.7,3.2,0.06),Color("b8e3f0"))
		props.box(p+Vector3(x+0.87,3,2.91),Vector3(0.1,3.2,0.2),K.INK)
		props.drum(p+Vector3(x,1.55,0),0.7,1,K.INK)
		props.box(p+Vector3(x,2.5,0),Vector3(1,1,1),trim)
		props.drum(p+Vector3(x,3.1,0),0.3,0.2,K.WHITE)
		props.box(p+Vector3(x,4.4,0),Vector3(1.5,0.15,0.5),Color("ffe3a2"),Vector3.ZERO,true)
	props.box(p+Vector3(0,1.05,3.2),Vector3(10,1.17,0.78),trim)
	props.box(p+Vector3(0,1.7,3.28),Vector3(10,0.18,1.04),K.INK)
	props.box(p+Vector3.UP*6.26,Vector3(10.37,0.42,6.46),trim)
	for i in 13:
		props.box(p+Vector3((i-6)*0.8,4.98,3.57),Vector3(0.798,0.37,1.69),trim if i%2==0 else K.WHITE,Vector3(0.34,0,0))
	props.box(p+Vector3(0,7.22,2.31),Vector3(8.55,1.83,0.49),K.INK)
	Print.add(self,label,p+Vector3(0,7.22,2.57),Vector2(7.6,1.78))
	lamp(p+Vector3(0,3,4),K.CYAN)
	for j in 10:
		var x := float(j)-4.5
		props.box(p+Vector3(x,5.82,-0.5),Vector3(0.98,0.52,4.96),trim)
		props.drum(p+Vector3(x,6.57,-1.5),0.29,0.2,K.WHITE)
		props.drum(p+Vector3(x,6.57,-0.5),0.29,0.2,trim)
	for sign_side: int in [-1,1]:
		for level in 5:
			props.box(p+Vector3(sign_side*4.65,0.6+level*1.2,3.04),Vector3(0.87,1.18,0.53),K.INK if level%2 else trim)
	Print.add(self,"pad",p+Vector3(side*5.012,3.05,0),Vector2.ONE*4.6,Vector3(0,side*PI/2,0))

func populate(stream: Stream, planet := 0) -> void:
	world = stream
	add_child(walls)
	road = [Color("465570"),Color("7e88a5"),Color("98483b"),Color("4b387e")][planet]
	position.y = Terrain.GROUND*Grid.HEIGHT
	finish.shader = K.Toy
	for i in range(-10,12):
		for j in 5:
			props.box(Vector3((j-2)*2,0.015,i*2),Vector3(1.977,0.05,1.977),road.lightened((i+j+17)%4*0.025))
		for side: int in [-1,1]:
			props.box(Vector3(4.88*side,0.1,i*2),Vector3(0.24,0.2,1.99),K.WHITE)
			props.box(Vector3(4.5*side,0.06,i*2),Vector3(0.16,0.04,1.37),K.GOLD)
			if i%3 == 0:
				props.box(Vector3(4.81*side,0.23,i*2),Vector3(0.14,0.07,0.72),K.CYAN,Vector3.ZERO,true)
	Print.add(self,"lane",Vector3(0,0.063,-5),Vector2(5,0.35),-K.X)
	props.drum(Vector3(0,0.1,3.4),3.94,0.1,K.INK,Vector3.ZERO,false,-1,48)
	Print.add(self,"pad",Vector3(0,0.18,3.4),Vector2.ONE*7.85,-K.X)
	_refinery()
	shop(-1,"REPAIRS",Color("b95c36"))
	shop(1,"SUPPLY",Color("30657e"))
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://src/world/glass.gdshader")
	glazing.bake(self,glass)
	for side: int in [-1,1]:
		var flag := Vector3(side*6.1,0,12.4)
		props.drum(flag+Vector3.UP*1.81,0.076,3.55,K.WHITE)
		props.drum(flag+Vector3.UP*0.19,0.49,0.35,K.INK)
		props.orb(flag+Vector3.UP*3.64,Vector3.ONE*0.28,K.GOLD)
		Print.add(self,"flag",flag+Vector3(side*1.34,2.73,0),Vector2(2.63,1.57))
		for i in 3:
			var crate := Vector3(side*(8.8+i*1.75),1.02,6.3+i%2*1.5)
			props.box(crate,Vector3.ONE*1.66,K.INK)
			props.box(crate,Vector3(1.71,1.46,1.49),K.GOLD)
			Print.add(self,"hazard",crate+Vector3(0,0,0.84),Vector2(1.39,0.56))
			_solid(crate,Vector3.ONE*1.66)
		for z: int in [-10,5]:
			var post := Vector3(side*5.7,0,z)
			props.drum(post+Vector3.UP*3,0.16,6.0,K.WHITE)
			props.drum(post+Vector3.UP*0.55,0.28,1.0,K.INK)
			props.box(post+Vector3(-side,6,0),Vector3(2.6,0.32,0.74),K.INK)
			props.box(post+Vector3(-side*1.5,5.79,0),Vector3(1.29,0.14,0.65),K.WHITE,Vector3.ZERO,true)
			lamp(post+Vector3(-side,5.56,0),Color("ffeabd"))
		for j in 2:
			var outcrop := Vector3(side*(8+j*10),0,10-j*21)
			var gem: Color = [K.CYAN,K.BLUE,K.GOLD,Color("ff28db")][planet]
			for i in 5:
				var offset := Vector3(cos(i*4.0),0,sin(i*4.0))*1.1
				props.drum(outcrop+offset+Vector3.UP*0.5,1.1,1.0,road,Vector3.ZERO,false,0.73,6)
				props.drum(outcrop+offset+Vector3.UP*1.7,0.68,2+i*0.3,gem,offset*0.28,true,0,5)
			lamp(outcrop+Vector3.UP*2,gem)
	for i in 10:
		var coin := Node3D.new()
		add_child(coin)
		coin.position = Vector3((-1 if i%2 else 1)*3,1.13,13-i*2.7)
		var k := K.new()
		k.drum(Vector3.ZERO,0.47,0.19,K.GOLD,K.X)
		k.drum(Vector3.ZERO,0.32,0.26,Color("ff9516"),K.X)
		k.bake(coin)
		coins.append(coin)
	for i in 3:
		var npc := Pilot.new()
		add_child(npc)
		npc.position = [Vector3(-5,0.18,4.2),Vector3(6.8,0.18,4.6),Vector3(-6.5,0.18,-7)][i]
		npc.rotation.y = PI + (0.3 if i==0 else -0.3)
		npc.dress([K.ORANGE,K.BLUE,K.CYAN][i],false,false,false,false,true,[K.ORANGE,K.BLUE,K.CYAN][i],[Color("713521"),Color("211d2b"),Color("db8736")][i])
		npc.scale = Vector3.ONE * 0.62
		people.append(npc)
		var nameplate := Letters.plate("NOVA",3.3,0.44)
		nameplate.modulate = K.GOLD
		nameplate.position = npc.position+Vector3.UP*2.7
		nameplate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(nameplate)
		signs.append(nameplate)
	props.drum(Vector3(0,0.13,-14),5.4,0.26,K.INK,Vector3.ZERO,false,-1,48)
	props.drum(Vector3(0,0.28,-14),5.15,0.05,K.SILVER,Vector3.ZERO,false,-1,48)
	for i in 24:
		props.drum(Vector3(5*cos(i*PI/12),0.35,-14+5*sin(i*PI/12)),0.13,0.12,K.ORANGE if i%2 else K.CYAN,Vector3.ZERO,true)
	props.drum(beacon+Vector3.UP*2,0.46,4,K.INK)
	props.orb(beacon+Vector3.UP*4.2,Vector3.ONE*1.4,K.CYAN,true)
	match planet:
		1:
			if world.generation>=2: _moth()

		2:
			if world.generation>=2: _vault()
			for i in 5:
				var panel := Vector3(-17+i*7,3,-26)
				props.drum(panel-Vector3.UP*1.4,0.19,3.2,K.SILVER)
				for j in 4:
					props.box(panel+Vector3.RIGHT*(j-1.5)*1.46,Vector3(1.4,0.24,4.7),K.BLUE,Vector3(0.4,0,0))
		3:
			if world.generation>=2: _vesper()
			for side: int in [-1,1]:
				for i in 6:
					var tip := Vector3(side*(19+i%2*3),5,i*5-12)
					props.drum(tip-Vector3.UP*2.5,0.31,5,Color("8f42df"))
					props.drum(tip,2.4,2.7,Color("f73fc7"),Vector3.ZERO,true,0.3,7)
	if planet==0:
		_coast()
	_street_details(planet)
	_orbit()
	props.bake(self,finish)
	_starters()

func _starters() -> void:
	var k := K.new()
	k.drum(Vector3(0,5,0),1.63,7.6,K.WHITE)
	k.drum(Vector3(0,10.2,0),1.64,2.8,K.RED,Vector3.ZERO,false,0.09)
	k.drum(Vector3(0,3.2,0),1.65,0.43,K.RED)
	k.drum(Vector3(0,6.6,1.6),0.81,0.25,K.INK,K.X)
	k.drum(Vector3(0,6.6,1.75),0.62,0.12,K.CYAN,K.X,true)
	for i in 4:
		var a := i*PI/2
		k.box(Vector3(1.68*cos(a),1.75,1.68*sin(a)),Vector3(0.48,3.6,1.25),K.RED,Vector3(0,PI/2-a,0))
	for side:int in [-1,1]:
		var pod:=Vector3(side*1.72,3.8,0)
		k.drum(pod,0.56,4.35,K.SILVER)
		k.drum(pod+Vector3.UP*2.7,0.56,1.1,K.GOLD,Vector3.ZERO,false,0.12)
		k.drum(pod+Vector3.DOWN*2.32,0.63,0.48,K.INK)
		for h:int in [-1,1]:
			k.drum(pod+Vector3.UP*h,0.6,0.26,K.RED)
	k.drum(Vector3.UP*8.46,1.67,0.38,K.INK)
	k.drum(Vector3.UP*0.9,1.16,0.85,K.INK)
	rocket = k.bake(self)
	rocket.position = Vector3(-7.6,0.2,-15.6)
	add_child(skiff)
	skiff.position = Vector3(0,1.82,-14)
	const Plans := preload("res://src/vehicles/design.gd")
	Plans.model(Plans.starter(3),skiff)
	k = K.new()
	k.box(Vector3(0,1.26,0),Vector3(3.1,0.97,4.6),K.WHITE)
	k.box(Vector3(0,2.03,0),Vector3(2.87,1.06,2.52),K.INK)
	k.box(Vector3(0,2.66,0),Vector3(3,0.23,2.68),K.ORANGE)
	for i: int in [-1,1]:
		k.drum(Vector3(i,1.4,2.35),0.31,0.14,K.CYAN,K.X,true)
		for j: int in [-1,1]:
			k.drum(Vector3(i*1.65,0.89,j*1.44),0.87,0.65,K.INK,K.Z)
			k.drum(Vector3(i*1.65,0.89,j*1.44),0.51,0.7,K.ORANGE,K.Z)
	rover = k.bake(self)
	rover.position = Vector3(8,0.19,-7)

func animate(point: Vector3, dt: float) -> int:
	var count := 0
	for coin in coins:
		if coin.visible:
			coin.rotate_y(dt*3)
			if coin.global_position.distance_to(point+Vector3.UP)<1.75:
				count += 1
				coin.hide()
	for i in signs.size():
		var dist := people[i].global_position.distance_to(point)
		signs[i].visible = dist < (28 if i==0 else 10) and Layout.label_visible(get_viewport().get_camera_3d(),signs[i].global_position)
		if signs[i].visible: Letters.set_plate(signs[i],"%s  ·  %d m" % [["Nova","Pax","Sol"][i],roundi(dist)],3.3,0.44)
	for label in waypoints:
		label.visible = label.global_position.distance_to(point)<48.0 and Layout.label_visible(get_viewport().get_camera_3d(),label.global_position)
	return count

const DOCKS := [Vector3(30,66,-23),Vector3(-37,68.4,-42),Vector3(7,63.6,-67)]

func foundation(cell: Vector3i) -> bool:
	if cell.y!=Terrain.GROUND-1:
		return false
	var base := Grid.macro(cell)
	var patch := Rect2i(base.x,base.z,Grid.MACRO,Grid.MACRO)
	return patch.intersects(Rect2i(-5,-21,10,44)) or patch.intersects(Rect2i(-16,-4,32,8)) or patch.intersects(Rect2i(-14,4,28,5))

func _orbit() -> void:
	var k := K.new()
	for p: Vector3 in DOCKS:
		k.drum(p+Vector3.LEFT*4+Vector3.UP*1.4,0.21,2.8,K.SILVER)
		k.orb(p+Vector3.LEFT*4+Vector3.UP*3,Vector3.ONE*0.75,K.GOLD,true)
		for i in 12:
			k.drum(p+Vector3(3*cos(i*PI/6),0.09,3*sin(i*PI/6)),0.14,0.14,K.CYAN,Vector3.ZERO,true)
	k.bake(self).position.y = -position.y

func _coast() -> void:
	# Accents inside the port are fused into the same static surface as the shops.
	var rng := RandomNumberGenerator.new()
	rng.seed = 137
	for i in 156:
		var side := -1 if i%2==0 else 1
		var p := Vector3(side*rng.randf_range(6.1,18.6),0.12,rng.randf_range(8.9,20))
		for j in 3:
			props.box(p+Vector3(j*0.18,0.22,0),Vector3(0.14,rng.randf_range(0.37,0.78),0.16),Color("1c9544") if j%2 else Color("50c83f"),Vector3(0,0,(1-j)*0.39))
		if i%6==0:
			props.drum(p+Vector3.UP*0.66,0.26,0.14,K.GOLD if i%4 else K.WHITE)
	for side: int in [-1,1]:
		for i in 3:
			var p := Vector3(side*(18+i*2),0,7-i*9)
			Foliage.pine(props,p,10.8 if i==1 else 8.4)

func _label(parent: Node3D, text: String, p: Vector3, color: Color) -> void:
	var label := Letters.plate(text,7.8,0.52)
	label.position = p
	label.modulate = color
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(label)
	waypoints.append(label)

func _street_details(planet: int) -> void:
	for i: int in (Sites.CENTERS[planet].size() if world.generation>=2 else 0):
		var p: Vector2i = Sites.CENTERS[planet][i]
		var guide := Pilot.new()
		add_child(guide)
		guide.position = Vector3(p.x-1,0.4,p.y)
		guide.dress(K.GOLD,false,false,true,false,true,K.GOLD,Color("584037"))
		_label(self,Districts.DISTRICTS[planet][i][0],guide.position+Vector3.UP*4.2,K.GOLD)
	_label(self,"TERRA LINE" if planet==0 else "TRANSIT",Vector3(-16,7,18),K.CYAN)
	_label(self,"WORKSHOP",Vector3(0,1.6,-19.5),K.GOLD)
	for i in 6:
		for side: int in [-1,1]:
			var p := Vector3(side*4.87,0.16,-11.5-i)
			props.box(p,Vector3(0.44,0.26,0.94),K.GOLD if i%2 else K.INK)
	for side: int in [-1,1]:
		for i in 4:
			var p := Vector3(20+side*0.6,0.6+1.2*i,13)
			props.box(p,Vector3(1.18,1.19,1.15),K.INK if i%2 else K.GOLD)
			props.drum(p+Vector3.UP*0.65,0.3,0.1,K.INK)
	props.box(Vector3(17,5.14,13),Vector3(8.7,0.72,1.1),K.GOLD)
	for i in 8:
		props.box(Vector3(13.5+i,5.91,13),Vector3(0.73,0.85,0.45),K.ORANGE,Vector3(0,0,0.6 if i%2 else -0.6))
	props.box(Vector3(17,6.42,13),Vector3(8.7,0.24,1.1),K.INK)
	props.box(Vector3(14,3.53,13),Vector3(0.19,2.52,0.19),K.INK)
	props.box(Vector3(14.36,2.34,13),Vector3(0.93,0.19,0.19),K.GOLD)
	if planet==0:
		_label(self,"BRICKSBURG   ·   F7",Vector3(5,5.6,10),K.GOLD)
		_label(self,"DOWNTOWN   →",Vector3(52,5,4),K.CYAN)
		for side: int in [-1,1]:
			var foot := Vector3(side*5.4,0,-19.5)
			props.box(foot+Vector3.UP*0.45,Vector3(1.4,0.9,1.65),K.INK)
			props.box(foot+Vector3.UP*7.75,Vector3(1.33,1.6,1.28),K.ORANGE)
			props.box(foot+Vector3(0,7.65,0.74),Vector3(0.94,0.46,0.21),K.CYAN,Vector3.ZERO,true)
			props.box(foot+Vector3.UP*4,Vector3(0.6,8,0.6),K.SILVER)
			for bay in 5:
				props.box(foot+Vector3.UP*(1+bay*1.4),Vector3(0.76,0.5,0.76),K.GOLD)
		props.box(Vector3(0,8,-19.5),Vector3(11.6,1.4,0.66),K.INK)
		var gate := Letters.plate("CAPE SPACE   /   BAYS 01–05",10.2,0.94)
		gate.position = Vector3(0,8,-19.15)
		gate.modulate = K.GOLD
		add_child(gate)

# Vesper Exchange straddles the original Orchid Harbor approach.
func _vesper()->void:
	var pink:=Color("ff299d")
	var jade:=Color("62ffba")
	var shell:=Color("342852")
	_label(self,"VESPER",Vector3(32,10,0),K.CYAN)
	for row:int in [-7,-6,-5,-4,-3,-2,-1,1,2,3,4,5,6,7]:
		var district:=K.new()
		var z:=signi(row)*(absi(row)*18-7)
		var hue:Color=[K.CYAN,pink,jade][(absi(row)-1)%3]
		for col in 4:
			var x:=34+col*15
			var p:=Vector3(x,0,z)
			var n:=absi(hash(Vector2i(x,z)))
			var tiers:=3+n%6+int(col==2)*3
			var trim:=pink if row<0 else K.CYAN
			var skin:=shell.lerp(K.INK,float(n%7)/7)
			var front:=Vector3.FORWARD*signi(row)
			district.box(p,Vector3(13,0.12,14),skin)
			district.box(p+front*6.8+Vector3.UP*0.08,Vector3(12,0.07,0.13),hue,Vector3.ZERO,true)
			_solid(p+Vector3.UP*2,Vector3(10,4,10))
			district.box(p+Vector3.UP*2,Vector3(10,4,10),skin)
			for j in range(-4,5,2):
				var bay:=p+front*5.06+Vector3(j,1.66,0)
				district.box(bay,Vector3(1.72,2.9,0.12),K.BLUE.darkened(0.52))
				district.box(bay+Vector3.UP*1.4+front*0.1,Vector3(1.7,0.23,0.18),trim if j else hue,Vector3.ZERO,true)
				district.box(bay+Vector3.UP*1.9+front*0.6,Vector3(1.95,0.26,1.5),K.SILVER if j%4 else skin)
				for k in 3:
					if n & (1<<(k+j+4)):
						district.box(bay+front*0.1+Vector3(0,k*0.34,0),Vector3(0.84-k*0.21,0.12,0.1),hue,Vector3.ZERO,true)
			var crown:=p+Vector3.UP*4
			for floor_id in tiers:
				var r:=4.6-float(floor_id/3)*0.58
				var ring:=floor_id%3==2
				district.drum(crown+Vector3.UP*2,r,4,skin,Vector3.ZERO,false,r-0.15,8)
				district.drum(crown+Vector3.UP*0.23,r+0.28,0.44,K.SILVER if ring else K.INK,Vector3.ZERO,false,-1,8)
				district.drum(crown+Vector3.UP*0.54,r+0.17,0.14,hue if ring else trim,Vector3.ZERO,true,-1,8)
				for face in 8:
					var a:=(face+0.5)*PI/4
					district.pose=Transform3D(Basis(Vector3.UP,a),crown)
					for slot:int in [-1,0,1]:
						var lit:bool=(n+face*7+slot*3+floor_id*11)%13<5
						district.box(Vector3(slot*r*0.22,2.35,r*0.924),Vector3(r*0.17,2.36,0.17),hue if lit else K.INK,Vector3.ZERO,lit)
					district.pose=Transform3D.IDENTITY
				crown.y+=4
			_solid(p+Vector3.UP*(2+tiers*2),Vector3(7,tiers*4,7))
			district.drum(crown+Vector3.UP*2,3,4,skin,Vector3.ZERO,false,0.6,8)
			for side:int in [-1,1]:
				district.drum(crown+Vector3(side*2,3,0),0.19,6,trim,Vector3.ZERO,true)
			district.orb(crown+Vector3.UP*5,Vector3.ONE*1.9,hue,true)
			var bar:=p+front*5.84+Vector3(-2.8,0.55,0)
			district.box(bar,Vector3(3.2,1,1.1),K.INK)
			district.box(bar+Vector3.UP*0.52,Vector3(3.4,0.14,1.2),trim,Vector3.ZERO,true)
			for k in 6:
				var vial:=bar+Vector3(k*0.47-1.18,0.85,0)
				district.drum(vial,0.16,0.5,hue if k%2 else K.GOLD,Vector3.ZERO,true,-1,6)
				district.drum(vial+Vector3.UP*0.3,0.1,0.13,K.SILVER)
			for k in 4:
				var vent:=p-front*4+Vector3(5.05,1+k*0.66,0)
				district.box(vent,Vector3(0.35,0.32,2),K.SILVER,Vector3(0,0,-0.28))
			var mast:=p+front*5.45+Vector3(4,7,0)
			district.box(mast,Vector3(1.7,5,0.42),K.INK)
			for k in 6:
				district.box(mast+front*0.25+Vector3(0,k*0.68-1.7,0),Vector3(1.15,0.19,0.12),hue,Vector3(0,0,sin(n+k)*0.7),true)
			for k in 3:
				district.drum(crown+Vector3.UP*(6+k),2.5+k*0.55,0.16,trim,Vector3.ZERO,true,-1,8)
			if col<3 and (col+row)%2==0:
				var span:=p+Vector3(7.5,9,0)
				district.box(span,Vector3(9,1,3),K.INK)
				_solid(span,Vector3(9,1,3))
				for side:int in [-1,1]:
					district.box(span+Vector3(0,0.55,side*1.5),Vector3(9,0.2,0.2),hue,Vector3.ZERO,true)
		district.bake(self,finish)
	for x:int in [34,64,79]:
		var arch:=Vector3(x,11,0)
		props.box(arch,Vector3(2,1,16),shell)
		_solid(arch,Vector3(2,1,16))
		for i in 13:
			props.box(arch+Vector3(0,-0.56,i-6),Vector3(1.8,0.16,0.64),pink if i%3 else K.CYAN,Vector3.ZERO,true)

func _moth()->void:
	_label(self,"MOTH VALE",Vector3(-42,8,0),K.GOLD)
	for side:int in [-1,1]:
		var kit:=K.new()
		for i in 20:
			var p:=Vector3(-34-14*(i%4),0,side*(15+17*(i/4)))
			var n:=i+20*int(side>0)
			var hue:Color=[Color("ff836d"),Color("67edc8"),Color("c399ff"),K.GOLD,Color("53cbff")][n%5]
			var h:=4.5+float(n*7%6)
			var cap:=p+Vector3.UP*h
			var front:=Vector3.FORWARD*side
			kit.drum(p+Vector3.UP*0.18,5,0.36,K.INK,Vector3.ZERO,false,4.7,12)
			kit.drum(p+Vector3.UP*h/2,3,h,K.WHITE,Vector3.ZERO,false,1.9,9)
			_solid(p+Vector3.UP*h/2,Vector3(5,h,5))
			kit.orb(cap,Vector3(10,4+n%3,9),hue)
			_solid(cap,Vector3(8,3,7))
			for j in 12:
				var a:=j*TAU/12
				var v:=Vector3(sin(a),0,cos(a))
				var eye:=cap+v*Vector3(4.8,0,4.3)
				kit.orb(eye,Vector3.ONE*1.25,K.INK)
				kit.orb(eye+v*0.32,Vector3.ONE*0.86,K.GOLD if j%3 else K.CYAN,true)
				kit.orb(p+v*4.44+Vector3.UP*0.4,Vector3.ONE*0.48,hue)
			for j in 4+n%4:
				var tip:=cap+Vector3(sin(j*0.72+n)*j*0.45,2+j*0.85,cos(j*0.72+n)*j*0.45)
				kit.drum(tip,2.7-j*0.34,1.1,hue if j%2 else K.INK,Vector3.ZERO,false,2.4-j*0.34,8)
				kit.orb(tip+Vector3.UP*0.68,Vector3.ONE*0.94,K.CYAN,true)
			for k in 5:
				var pot:=p+Vector3(-4.6,0.48,k*1.35-2.7)
				kit.drum(pot,0.4,0.9,K.INK,Vector3.ZERO,false,0.62,7)
				for m in 3:
					var stalk:=pot+Vector3((m-1)*0.32,0.95+0.24*sin(k+n+m),0)
					kit.drum(stalk,0.07,1.2,K.SILVER)
					kit.orb(stalk+Vector3.UP*0.64,Vector3(0.48,0.76,0.48),hue if m!=1 else K.GOLD,true)
			var door:=p+front*2.7+Vector3.UP*1.72
			kit.orb(door,Vector3(3.2,3.8,1.3),hue)
			kit.orb(door+front*0.32,Vector3(2.5,3.4,1.1),K.INK)
			kit.orb(door+front*0.86,Vector3.ONE*0.56,K.GOLD,true)
			for j in 5:
				kit.drum(p+front*(5.6+j*1.32)+Vector3.UP*0.05,0.62,0.1,hue,Vector3.ZERO,false,-1,6)
			for k in 10:
				var a:=TAU*k/10
				var bud:=cap+Vector3(3.6*cos(a),1.6,3.2*sin(a))
				kit.orb(bud,Vector3(1,1.8,1),K.WHITE)
				kit.orb(bud+Vector3.UP*0.84,Vector3.ONE*0.55,hue,true)
			for k in 5:
				var arch:=p+front*6+Vector3(k-2,2.7+sin(k*PI/4),0)
				kit.orb(arch,Vector3.ONE*1.1,hue,true)
				if k==0 or k==4: kit.drum(arch-Vector3.UP*1.35,0.22,2.7,K.INK)
			for j in 7:
				var root_pos:=p+Vector3(5.4,0,j-3)
				var length:=1.4+sin(n+j)*0.9
				kit.drum(root_pos+Vector3.UP*length/2,0.12,length,K.INK)
				kit.orb(root_pos+Vector3.UP*length,Vector3(0.65,1,0.65),hue,true)
		kit.bake(self,finish)

func _vault()->void:
	_label(self,"SUN VAULT",Vector3(18,9,-74),K.GOLD)
	for i in 3:
		var b:=K.new()
		var p:Vector3=[Vector3(-61,0,-78),Vector3(60,0,-104),Vector3(0,0,-144)][i]
		var c:Color=[K.CYAN,K.GOLD,Color("ff438f")][i]
		for j in 6:
			b.drum(p+Vector3.UP*(j+0.5),17-j,1,K.INK if j%2 else K.SILVER,Vector3.ZERO,false,-1,8)
		_solid(p+Vector3.UP*3,Vector3(23,6,23))
		for s:int in [-1,1]:
			for j in 16:
				var x:=10.0+sin(j*0.36)*3 if i==0 else (12-j*0.63 if i==1 else 9.0)
				var q:=p+Vector3(s*x,8+j*4,0)
				b.box(q,Vector3(5,4,7),K.INK)
				_solid(q,Vector3(5,4,7))
				b.box(q+Vector3.UP*1.7,Vector3(5.3,0.38,7.3),c,Vector3.ZERO,true)
				b.box(q+Vector3(0,0,3.55),Vector3(1+j%4,2,0.3),K.GOLD)
		var eye:=p+Vector3.UP*(78 if i!=1 else 86)
		b.orb(eye,Vector3.ONE*12,c,true)
		for j in 48:
			var a:=TAU*j/48
			var r:=17.0+sin(a*(i+3))*3
			b.box(eye+Vector3(cos(a),sin(a),0)*r,Vector3(7 if j%3 else 13,2.6,4),K.INK if j%3 else c,Vector3(0,0,a),j%3==0)
		for j in 24:
			var a:=j*TAU/24
			var axis:=Vector3(sin(a),0,cos(a))
			if absf(axis.x)<0.24: continue
			var altar:=p+axis*15
			var height:=6+3*cos(a*6)
			b.drum(altar+Vector3.UP*(2+height/2),1.1,height,K.INK,Vector3.ZERO,false,0.5,6)
			_solid(altar+Vector3.UP*(2+height/2),Vector3(1.4,height,1.4))
			for k in 4:
				b.drum(altar+Vector3.UP*(height+0.5+k*0.38),0.82,0.14,c,Vector3.ZERO,true,-1,6)
			b.orb(altar+Vector3.UP*(height+2.6),Vector3.ONE*1.35,c,true)
		b.bake(self,finish)

const REFINERY:=Vector3(-18.5,0,-8)
const MED_POD:=Vector3(-13.8,0,3.8)
var gauge:Node3D
var bubbles:AudioStreamPlayer3D

func _refinery()->void:
	var p:=REFINERY
	props.box(p+Vector3.UP*0.2,Vector3(5,0.4,2.4),K.INK)
	props.box(p+Vector3(0,1.1,0.45),Vector3(1.7,1.6,1.1),K.SILVER)
	props.box(p+Vector3(0,1.55,1.03),Vector3(1.6,0.55,0.1),K.INK)
	_solid(p+Vector3.UP*1.35,Vector3(5,2.7,2.4))
	for side:int in [-1,1]:
		var tank:=p+Vector3(1.53*side,1.9,-0.28)
		props.drum(tank,0.61,2.8,K.BLUE,Vector3.ZERO,true)
		glazing.drum(tank,0.73,2.84,Color("98e7ff"))
		for y:float in [-1.4,0.0,1.4]:
			props.drum(tank+Vector3.UP*y,0.8,0.19,K.SILVER)
		for j in 8:
			props.box(tank+Vector3(0,0.31*j-1.09,0.74),Vector3(0.24 if j%2 else 0.44,0.07,0.06),K.CYAN,Vector3.ZERO,true)
	var k:=K.new()
	k.box(Vector3(0.68,0,0),Vector3(1.36,0.29,0.08),K.CYAN,Vector3.ZERO,true)
	gauge=k.bake(self)
	gauge.position=p+Vector3(-0.68,1.55,1.12)
	gauge.hide()
	var label:=Letters.plate("E   REFINE",3.9,0.64)
	add_child(label)
	label.position=p+Vector3.UP*4
	waypoints.append(label)
	props.box(MED_POD+Vector3.UP*0.95,Vector3(1.62,1.9,0.82),K.WHITE)
	_solid(MED_POD+Vector3.UP*0.95,Vector3(1.62,1.9,0.82))
	for span:Vector3 in [Vector3(1.1,0.28,0.1),Vector3(0.28,1.1,0.1)]:
		props.box(MED_POD+Vector3(0,1,0.43),span,K.RED,Vector3.ZERO,true)
	var med:=Letters.plate("E   HEAL  3",3.4,0.53)
	add_child(med)
	med.position=MED_POD+Vector3.UP*2.6
	waypoints.append(med)

func refining(progress:float,running:bool)->void:
	if not gauge:return
	gauge.visible=running
	gauge.scale.x=maxf(progress,0.01)
	if running and not bubbles:
		bubbles=AudioStreamPlayer3D.new()
		var wav:=AudioStreamWAV.new()
		wav.format=AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate=11025
		var bytes:=PackedByteArray()
		bytes.resize(22050)
		for i in 11025:
			var t:=float(i%2205)/11025
			var hz:=180+float(i/2205%3)*110
			bytes.encode_s16(2*i,int(6800*sin(TAU*t*(hz+t*1400))*sin(PI*t*5)*exp(-17*t)))
		wav.data=bytes
		wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
		wav.loop_end=11025
		bubbles.stream=wav
		bubbles.position=REFINERY+Vector3.UP*1.4
		if AudioServer.get_bus_index("SFX")>=0:bubbles.bus="SFX"
		add_child(bubbles)
	if bubbles and bubbles.playing!=running:bubbles.playing=running
