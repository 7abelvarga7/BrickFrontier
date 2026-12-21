extends Node3D
const Kit:=preload("res://src/world/kit.gd")
const Terrain:=preload("res://src/world/terrain.gd")
const PALETTES:=[[Color("2585cf"),Color("57ae61")],[Color("9d9fb2"),Color("cccad8")],[Color("dc4b23"),Color("fcab37")],[Color("8b66dc"),Color("f1ae93")],[Color("ff7524"),Color("ffd84c")]]
var selected:=0
var planets:Array[Node3D]=[]
var camera:=Camera3D.new()
var clock:=0.0
var journey:=-1.0
var origin:=0
var target:=Vector3.ZERO
var ship:Node3D
var streaks:Node3D
var caption:=Label.new()
var relays:Array=[]
var survival:=false
var fuel:=0
var warning:=""

func select(id:int)->void:
	selected=posmod(id,4)
	warning=""
	if is_inside_tree():_card()

func cycle(direction:int)->void:
	select(selected+direction)
	if selected==origin:select(selected+direction)

func _globe(id:int,r:int)->Node3D:
	var k:=Kit.new()
	for y in range(-r,r+1):
		for z in range(-r,r+1):
			var w:=r*r-y*y-z*z
			if w<0:continue
			var x:=floori(sqrt(w))
			var color:Color=PALETTES[id][posmod(y+z*z/4,5)/3]
			if id==0 and absi(y)>=r-1:color=Color.WHITE
			k.box(Vector3(0,y,z),Vector3(x*2+1,1,1),color,Vector3.ZERO,id==4)
			if y>=0 and w<2*y+2:
				k.drum(Vector3(0,y+0.56,z),0.3,0.16,color,Vector3.ZERO,id==4,-1,8)
	if id==3:
		var blocks:Dictionary={}
		for n in 104:
			var a:=TAU*n/104
			var p:=Vector3(10*cos(a),sin(a)*2,10*sin(a)).round()
			if blocks.has(p):continue
			blocks[p]=true
			k.box(p,Vector3(1,0.35,1),Kit.GOLD)
	if id==0:
		for n in 7:k.box(Vector3(5,2*sin(n*1.7),n-3),Vector3(1,1,2),Kit.WHITE)
		k.box(Vector3(-8,2,1),Vector3.ONE*2.4,Kit.WHITE)
		k.box(Vector3(-8,2,1),Vector3(3,1.5,1.5),Kit.SILVER)
	if id!=4:
		k.box(Vector3(0,-1,r+2),Vector3(4,0.5,4),Kit.SILVER)
		for s:int in [-1,1]:k.box(Vector3(1.6*s,-0.5,r+3),Vector3.ONE*0.6,Kit.CYAN,Vector3.ZERO,true)
	return k.bake(self)

func _ready()->void:
	position.y=4800
	add_child(camera)
	camera.environment=Environment.new()
	camera.environment.background_mode=Environment.BG_COLOR
	camera.environment.background_color=Color("050c23")
	camera.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color=Color.WHITE
	camera.environment.ambient_light_energy=0.8
	camera.far=350
	camera.current=true
	var k:=Kit.new()
	for id in 4:
		planets.append(_globe(id,5 if id!=3 else 6))
		for n in 100:
			var a:=n*TAU/100
			k.drum(Vector3(cos(a),0,sin(a))*(19+16*id),0.28,0.18,Color("79aacd"),Vector3.ZERO,true,-1,6)
	_globe(4,9)
	var rng:=RandomNumberGenerator.new()
	rng.seed=739
	for i in 550:
		var ray:=Vector3(rng.randf_range(-1,1),rng.randf_range(-1,1),rng.randf_range(-1,1)).normalized()
		k.box(ray*138,Vector3.ONE*rng.randf_range(0.13,0.49),Kit.WHITE,Vector3.ZERO,true)
	k.bake(self)
	k=Kit.new()
	k.box(Vector3.ZERO,Vector3(2,1,4),Kit.WHITE)
	k.box(Vector3.ZERO,Vector3(5,0.5,2),Kit.RED)
	k.box(Vector3(0,0,3),Vector3(1,1,4),Kit.CYAN,Vector3.ZERO,true)
	ship=k.bake(self)
	ship.hide()
	k=Kit.new()
	for i in 74:
		var v:=Vector2.RIGHT.rotated(i*2.4)*rng.randf_range(3.0,12.0)
		k.box(Vector3(v.x,v.y,-rng.randf_range(4.0,18.0)),Vector3(0.035,0.035,rng.randf_range(2.0,7.0)),Kit.CYAN if i%3==0 else Kit.WHITE,Vector3.ZERO,true)
	streaks=k.bake(camera)
	streaks.hide()
	var layer:=CanvasLayer.new()
	add_child(layer)
	layer.add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	caption.offset_top=-150
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size",21)
	caption.add_theme_constant_override("outline_size",6)
	_card()
	_process(0.0)

func _card()->void:
	var names:=PackedStringArray()
	for i in 4:
		var planet_name:String=Terrain.NAMES[i]
		names.append("[ "+planet_name+" ]" if i==selected else planet_name)
	var name_line:="   /   ".join(names)
	caption.text="%s\n%s    ·    %.2f g    ·    %s    ·    Relay %s    ·    Star-Fuel %d / %d\n%s"%[
		name_line,Terrain.NAMES[selected],Terrain.GRAVITY[selected],["Azurite","Cobalt","Gold","Violet crystal"][selected],
		"online" if selected in relays else "offline",int(survival and selected!=0),fuel,
		warning if warning else "Click / A D / O / LB RB   Select      Enter / A   Travel      Esc / B   Return"]

func _process(dt:float)->void:
	clock+=dt
	for i in 4:
		var a:=i*1.6+clock*(0.15-0.025*i)
		planets[i].position=Vector3(cos(a),0,sin(a))*(19+i*16)
		planets[i].rotation.y=clock*0.21
	var p:=planets[selected].position
	var eye:=p*0.62+Vector3(0,45,58)
	var aim:=p*0.74
	if journey>=0:
		ship.show()
		streaks.show()
		streaks.position.z=fmod(journey*32,7.0)
		streaks.scale.z=0.25+smoothstep(0,0.45,journey)*0.75
		var t:=smoothstep(0.45,2.52,journey)
		var a:=planets[origin].position
		var b:=p
		var curve:=Vector3.UP*(7+24*sin(PI*t))
		ship.position=a.lerp(b,t)+curve
		ship.look_at(global_position+ship.position+(b-a)+Vector3.UP*24*cos(PI*t))
		aim=ship.position
		eye=aim+Vector3(8,7,14)
		caption.text="BOOST IGNITION" if journey<0.45 else "IN TRANSIT   /   "+str(Terrain.NAMES[selected])+"      Space   Skip"
	else:
		var n:=get_viewport().get_mouse_position()
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			for i in 4:
				if i!=origin and not camera.is_position_behind(planets[i].global_position) and camera.unproject_position(planets[i].global_position).distance_to(n)<52:select(i)
	var weight:=1.0 if dt==0 else 1.0-exp(-dt*5.0)
	camera.position=camera.position.lerp(eye,weight)
	target=target.lerp(aim,weight)
	camera.look_at(global_position+target)
