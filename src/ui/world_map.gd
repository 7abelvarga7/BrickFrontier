extends Control
const Atlas:=preload("res://src/world/map_atlas.gd")
const Pad:=preload("res://src/core/pad.gd")
const Layout:=preload("res://src/ui/hud_layout.gd")
signal jump(point:Vector2)
var atlas:Atlas
var center:=Vector2.ZERO
var player:=Vector2.ZERO
var goal:=Vector2.ZERO
var zoom:=1.5
var can_jump:=false
var dragging:=false
var _hint:=""

func _ready()->void:
	mouse_filter=MOUSE_FILTER_STOP
	get_viewport().size_changed.connect(_resize)
	_resize()

func _resize()->void:Layout.fit(self)

func set_waypoint(point:Vector2)->void:
	atlas.set_waypoint(point)
	queue_redraw()

func _pin(point:Vector2)->void:
	if atlas.waypoint.distance_to(point)*zoom<26:set_waypoint(Vector2.INF)
	else:set_waypoint(point)

func _screen(point:Vector2)->Vector2:
	return size*0.5+(point-center)*zoom

func _jump(point:Vector2)->void:
	if not can_jump:
		_hint="Activate a relay to unlock pad travel"
		return
	if atlas.planet==0:
		for i:int in atlas.discovered:
			if point.distance_to(Atlas.PADS[i])*zoom<45:
				jump.emit(Atlas.PADS[i])
				return
	_hint="Center on a discovered green pad"

func handle(event:InputEvent)->void:
	if event is InputEventMouseButton:
		var p:=center+(get_local_mouse_position()-size*0.5)/zoom
		if event.button_index==MOUSE_BUTTON_LEFT:
			dragging=event.pressed
			if event.double_click:_jump(p)
		if event.pressed:
			match event.button_index:
				MOUSE_BUTTON_RIGHT:_pin(p)
				MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
					zoom=clampf(zoom*(1.22 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1/1.22),0.45,8)
					center=p-(get_local_mouse_position()-size*0.5)/zoom
	elif event is InputEventMouseMotion and dragging:center-=event.relative/scale/zoom
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index==JOY_BUTTON_A:_pin(center)
		if event.button_index==JOY_BUTTON_X:_jump(center)
	elif event is InputEventKey and event.pressed:
		if event.keycode==KEY_ENTER:_jump(center)
		if event.keycode==KEY_DELETE:set_waypoint(Vector2.INF)

func _process(dt:float)->void:
	center+=Pad.move()*dt*750/zoom
	center=center.clamp(Atlas.ORIGIN,Atlas.ORIGIN+Vector2(Atlas.DIM*Atlas.PIXEL))
	zoom=clampf(zoom*exp(Pad.drive()*dt*2),0.45,8)
	queue_redraw()

func _label(at:Vector2,value:String,px:=21,color:=Color.WHITE)->void:
	draw_string(ThemeDB.fallback_font,at+Vector2(2,2),value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color("071223"))
	draw_string(ThemeDB.fallback_font,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func _draw()->void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("0b192c"))
	draw_texture_rect(atlas.texture,Rect2(_screen(Atlas.ORIGIN),Vector2(Atlas.DIM*Atlas.PIXEL)*zoom),false)
	if atlas.planet==0:
		for i in Atlas.PADS.size():
			var p:=_screen(Atlas.PADS[i])
			if atlas.discovered.has(i):draw_circle(p,12,Color("43e49f"))
			if i==0 or atlas.tier>=3:_label(p+Vector2(18,6),Atlas.LABELS[i])
	if atlas.tier>=4:
		for dots:PackedVector2Array in [atlas.cars,atlas.trains,atlas.veins]:
			for p:Vector2 in dots:draw_circle(_screen(p),4,Color("3dddff") if dots==atlas.veins else Color.WHITE)
	for ring:Dictionary in atlas.rings:
		var radius:=float(ring.radius)*zoom
		draw_circle(_screen(ring.center),radius,Color("ffce3924"))
		draw_arc(_screen(ring.center),radius,0,TAU,64,Color("ffce39"),3,true)
	draw_circle(_screen(goal),9,Color("ffce39"))
	if atlas.waypoint.is_finite():
		draw_dashed_line(_screen(player),_screen(atlas.waypoint),Color("ff619d"),3,12)
		draw_circle(_screen(atlas.waypoint),10,Color("ff619d"))
	draw_circle(_screen(player),9,Color.WHITE)
	draw_arc(size*0.5,15,0,TAU,32,Color.WHITE,2)
	draw_rect(Rect2(0,0,size.x,98),Color("102640f5"))
	_label(Vector2(50,60),"FIELD ATLAS   /   TIER %d"%atlas.tier,30,Color("ffce39"))
	_label(Vector2(530,58),"White   You & traffic     Gold   Quest / search     Green   Pad     Pink   Waypoint     Blue   Fuel")
	_label(Vector2(size.x-195,58),"Esc / B   Close")
	draw_rect(Rect2(0,size.y-92,size.x,92),Color("102640f5"))
	_label(Vector2(48,size.y-52),"Drag / LS   Pan       Wheel / RT / LT   Zoom       RMB / A   Toggle waypoint       Double click / X   Travel       Delete   Clear")
	_label(Vector2(48,size.y-20),_hint,18,Color("ffce39"))
