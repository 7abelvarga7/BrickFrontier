extends Control

signal embark(resume:bool)
signal options
const SUN:=Color("ffcd35")
const MILK:=Color("fff4db")
var survival:=false
var first:Button
var hint:=Label.new()

static func plate(color:Color,radius:int=7)->StyleBoxFlat:
	var style:=StyleBoxFlat.new()
	style.bg_color=color
	style.set_corner_radius_all(mini(8,radius))
	if color.a>0:
		style.border_width_top=2
		style.border_width_bottom=4
		style.border_color=color.lightened(0.23)
		style.shadow_color=Color(0,0.02,0.09,0.52)
		style.shadow_offset=Vector2(0,4)
		style.shadow_size=2
	return style

func _ready()->void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var deck:=Control.new()
	add_child(deck)
	preload("res://src/ui/hud_layout.gd").center_box(deck,Vector2(1920,1080))
	deck.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var stack:=VBoxContainer.new()
	deck.add_child(stack)
	stack.position=Vector2(164,450)
	stack.size.x=556
	stack.add_theme_constant_override("separation",19)
	var saved:=FileAccess.file_exists("user://saves/frontier.sav") or FileAccess.file_exists("user://saves/frontier.bak")
	for i in 4:
		if i==0 and not saved:continue
		var b:=Button.new()
		stack.add_child(b)
		if not first:first=b
		b.custom_minimum_size=Vector2(556,78)
		b.text=["Continue expedition","New expedition","Settings and controls","Quit"][i]
		b.add_theme_font_size_override("font_size",27)
		var ink:=Color("bf242b") if b==first else Color("174d89")
		b.add_theme_stylebox_override("normal",plate(ink))
		b.add_theme_stylebox_override("hover",plate(ink.lightened(0.14)))
		b.add_theme_stylebox_override("pressed",plate(ink.darkened(0.25)))
		var edge:=plate(Color.TRANSPARENT)
		edge.set_border_width_all(4)
		edge.border_color=SUN
		edge.expand_margin_left=6
		edge.expand_margin_right=6
		edge.expand_margin_top=6
		edge.expand_margin_bottom=6
		b.add_theme_stylebox_override("focus",edge)
		match i:
			0,1:b.pressed.connect(embark.emit.bind(i==0))
			2:b.pressed.connect(options.emit)
			3:b.pressed.connect(get_tree().quit)
	var mode:=Button.new()
	stack.add_child(mode)
	stack.move_child(mode,2 if saved else 1)
	mode.custom_minimum_size=Vector2(556,65)
	mode.add_theme_stylebox_override("normal",plate(Color("15725f")))
	mode.add_theme_font_size_override("font_size",22)
	mode.text="New world mode   /   Creative"
	mode.pressed.connect(func()->void:
		survival=not survival
		mode.text="New world mode   /   "+("Survival" if survival else "Creative"))
	stack.add_child(hint)
	hint.text="J   Rebuild the Star Skiff   ·   Find 6 parts and refine fuel\nF5 saves progress   /   F9 loads your save"
	hint.add_theme_font_size_override("font_size",18)
	hint.add_theme_color_override("font_color",MILK)
	first.grab_focus()

func _brick(at:Vector2,w:int,ink:Color)->void:
	draw_rect(Rect2(at,Vector2(w,33)),ink.darkened(0.36))
	draw_rect(Rect2(at,Vector2(w-2,28)),ink)
	draw_line(at,at+Vector2(w-2,0),ink.lightened(0.3),2)
	for x in range(10,w-8,32):
		draw_rect(Rect2(at+Vector2(x,-7),Vector2(14,7)),ink.lightened(0.12))

func _draw()->void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("0d2347"))
	draw_set_transform(size*0.5-Vector2(960,540))
	for i in 26:
		draw_rect(Rect2(860,42*i,1060,42),Color("164e93").lerp(Color("ff9962"),i/25.0))
	draw_circle(Vector2(1430,405),237,SUN)
	draw_circle(Vector2(1430,405),222,Color("ffe994"))
	for layer in 2:
		for i in 11:
			var x:=860+i*98
			var start:=7+layer*7+posmod(i*13+layer*7+i*i,9)
			var ink:=Color("406b91") if layer==0 else Color("152f57")
			for j in range(start,34):
				var corner:=Vector2(x,j*33)
				_brick(corner,98,ink)
				for k in 3:
					if (i+j*3+k*7)%5<2:draw_rect(Rect2(corner+Vector2(12+k*28,7),Vector2(15,14)),MILK if layer else SUN)
	for x in range(25,840,56):
		for y in range(20,1080,56):
			draw_circle(Vector2(x,y+3),15,Color("0a1c38"))
			draw_circle(Vector2(x,y),15,Color("10294f"))
	for i in 4:
		_brick(Vector2(164+i*96,162),96,[Color("ea3942"),SUN,Color("24be91"),Color("3baaff")][i])
	draw_string(ThemeDB.fallback_font,Vector2(164,308),"BRICK",HORIZONTAL_ALIGNMENT_LEFT,630,96,MILK)
	draw_string(ThemeDB.fallback_font,Vector2(164,408),"FRONTIER",HORIZONTAL_ALIGNMENT_LEFT,680,94,SUN)
	for i in 12:_brick(Vector2(860+i*96,828),96,Color("0d2347"))
	for i in 3:
		var at:=Vector2(1000+i*244,735)
		draw_rect(Rect2(at,Vector2(240,90)),MILK)
		draw_rect(Rect2(at+Vector2(0,66),Vector2(240,16)),Color("d62f33"))
		for j in 5:draw_rect(Rect2(at+Vector2(10+45*j,12),Vector2(38,40)),Color("174d89"))
