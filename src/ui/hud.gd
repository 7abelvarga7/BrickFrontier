extends Control

const Layout := preload("res://src/ui/hud_layout.gd")
const Builder := preload("res://src/building/builder.gd")
const Inventory := preload("res://src/ui/inventory/inventory.gd")
var inventory := Inventory.new()
var builder: Builder
const Pad := preload("res://src/core/pad.gd")
const Ink := preload("res://src/world/palette.gd")
const Stream := preload("res://src/world/stream.gd")
const PAPER := Color("f4f8ff")
const MUTED := Color("bbcddd")
const PANEL := Color("0d1939e8")
const ACCENT := Color("ffcf47")
const MINT := Color("73e7bc")
const PRESETS := ["Low", "Iris Xe Balanced [Default]", "High"]

signal preset_selected(index: int)
signal resume_requested
signal reset_requested

signal sync_requested(mode: int)
signal reflections(enabled: bool)
signal restart
var pad_hint := ""
var workshop_id := -1
var workshop_status := ""
var workshop_cursor := ""
var profiler := false
var heading := 0.0
var point := Vector2.ZERO
var piece := ""
var gold := 0
var flags := 0
var hearts := 5
var mission := "First contact"
var hint := "Meet Nova outside Repairs."
var place := "TERRA PORT"
var mode := "CREATIVE"
var notice := ""
var markers: Array[Vector2] = [Vector2(-5,4),Vector2(0,-14),Vector2(8,-7),Vector2(9,-16)]
var controls := "WASD  Move     Space  Jump     F  Fly     V  View     Q  Part     Tab  Size     R T G  Rotate"
const Atlas:=preload("res://src/world/map_atlas.gd")
var atlas:Atlas
var survival_summary:=""
var refinery:=0.0
var menu := false
var selected := 1
var flying := false
var ready_to_build := false
var hover := false
var preset := 1
var _fps := 0
var _ms := 0.0
var _calls := 0
var _memory := 0.0
var _chunks := 0
var _settled := false
var _sample_start := Time.get_ticks_usec()
var _frames := 0
var _reset_btn:Button
var _resume_btn:Button
var _restart_btn:Button
var _overlay: Control
var _buttons: Array[Button] = []
var _font: Font

func _ready() -> void:
	get_viewport().size_changed.connect(_fit_viewport)
	_fit_viewport()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	_build_menu()
	add_child(inventory)
	inventory.visibility_changed.connect(queue_redraw)

func _fit_viewport() -> void:
	Layout.fit(self)

func bind_builder(source: Builder) -> void:
	builder = source
	inventory.builder = source
	inventory.bind(source.slots)

func build_input(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and not event.echo:
		if inventory.visible and event.keycode==KEY_ESCAPE:
			inventory.close()
			return true
		if inventory.visible and inventory.search.has_focus():
			if event.keycode==KEY_ENTER:
				for card in inventory.cards:
					if card.visible:
						card.pressed.emit()
						inventory.close()
						break
				return true
			return false
		if event.keycode in [KEY_I,KEY_TAB,KEY_Q]:
			if inventory.visible:
				inventory.close()
			else:
				inventory.open(false)
			return true
		if event.keycode==KEY_P:
			inventory._toggle()
			return true
		if event.keycode>=KEY_0 and event.keycode<=KEY_9:
			builder.activate(wrapi(event.keycode-KEY_1,0,10))
			return true
	if event is InputEventJoypadButton and event.pressed and event.device==Pad.device:
		if inventory.visible:
			if event.button_index in [JOY_BUTTON_B,JOY_BUTTON_START]:
				inventory.close()
				return true
			if event.button_index in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
				builder.activate(builder.active_slot+(1 if event.button_index==JOY_BUTTON_RIGHT_SHOULDER else -1))
				return true
		elif event.button_index==JOY_BUTTON_DPAD_DOWN and not Pad.held(JOY_BUTTON_BACK):
			inventory._toggle()
			return true
		elif event.button_index==JOY_BUTTON_DPAD_UP and not Pad.held(JOY_BUTTON_BACK):
			inventory.open(true)
			return true
	if event is InputEventMouseButton and event.pressed and not inventory.visible:
		if event.shift_pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var step := 1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
			builder.recolor(wrapi(builder.slot+step,1,Ink.COLORS.size()))
			return true
		match event.button_index:
			MOUSE_BUTTON_MIDDLE: builder.sample_target()
			MOUSE_BUTTON_WHEEL_UP: builder.activate(builder.active_slot-1)
			MOUSE_BUTTON_WHEEL_DOWN: builder.activate(builder.active_slot+1)
			_: return false
		return true
	return false

func _panel(color: Color, radius: int) -> StyleBoxFlat:
	return preload("res://src/ui/launchpad.gd").plate(color,radius)

func _box(rect: Rect2, color: Color, radius: int = 12) -> void:
	var key := Vector2i(color.to_rgba32(),radius)
	if not panel_cache.has(key):
		panel_cache[key] = _panel(color,radius)
	draw_style_box(panel_cache[key],rect)
	if rect.size.x>230 and rect.size.y>=44:
		for i in 3:
			var at:=rect.position+Vector2(rect.size.x-14-i*12,6)
			draw_circle(at+Vector2.DOWN,4,Color("00000055"))
			draw_circle(at,3.8,color.lightened(0.24))

func _text(x: float, baseline: float, text: String, px: int, color: Color = PAPER,
		width: float = -1.0, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(_font, Vector2(x, baseline), text, align, width, px, color)

func update_stats(world: Stream, slot: int, fly: bool, loaded: bool, hit: bool) -> void:
	if selected != slot or flying != fly or loaded != ready_to_build or hit != hover:
		selected = slot
		flying = fly
		ready_to_build = loaded
		hover = hit
		queue_redraw()
	if measuring:
		_sample_frame()
	_frames += 1
	if _frames%3==0:
		queue_redraw()
	var now := Time.get_ticks_usec()
	var elapsed := now - _sample_start
	if elapsed < 300000:
		return
	_fps = roundi(1000000.0 * _frames / elapsed)
	_ms = elapsed / (1000.0 * _frames)
	_sample_start = now
	_frames = 0
	_calls = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	_memory = Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	_chunks = world.active_chunks()
	_settled = world.is_settled()
	queue_redraw()

func _draw() -> void:
	if menu or inventory.visible:
		return
	var center := (size * 0.5).round()
	if workshop_id >= 0:
		_workshop(center)
		return
	_box(Rect2(32,32,420,128),PANEL,22)
	_text(55,65,"◆   EXPEDITION     /     %02d" % (flags+1),18,ACCENT)
	_text(55,105,mission,27)
	_text(55,139,hint,19,MUTED)
	_box(Rect2(center.x-215,38,430,64),PANEL,15)
	for i in range(-8,9):
		var a := roundi(heading*16/TAU)+i
		var x := center.x + (a-heading*16/TAU)*88
		if absf(x-center.x)<195:
			_text(x-31,63,["N","NE","E","SE","S","SW","W","NW"][wrapi(a,0,16)>>1] if a%2==0 else "·",18,PAPER,62,HORIZONTAL_ALIGNMENT_CENTER)
			draw_line(Vector2(x,72),Vector2(x,81),MUTED,2)
	draw_colored_polygon(PackedVector2Array([Vector2(center.x-9,32),Vector2(center.x+9,32),Vector2(center.x,44)]),ACCENT)
	if profiler:
		if not report.is_empty():
			_box(Rect2(32,356,425,68),PANEL)
			_text(47,384,report,17,PAPER)
			_text(47,409,"F8    Sample 15 seconds",16,ACCENT)
		_draw_stats()
	_box(Rect2(size.x-269,32,237,48),PANEL)
	_keycap(size.x-257,41,"M")
	_text(size.x-221,61,"Codex",17)
	_keycap(size.x-155,41,"Esc")
	_text(size.x-109,61,"Pause",17)
	var radar := Vector2(size.x-143,202)
	draw_circle(radar,104,PANEL)
	if atlas:
		atlas.radar(self,radar,point,heading)
		_text(size.x-244,337,"O  Atlas   /   Tier %d"%atlas.tier,17,ACCENT)
	if survival_summary:
		_box(Rect2(32,173,420,53),PANEL)
		_text(52,207,survival_summary,18,MINT)
	if refinery>0:
		_box(Rect2(center.x-180,207,360,38),PANEL)
		draw_rect(Rect2(center.x-170,217,340*clampf(refinery/100,0,1),16),MINT)
	for r: int in [35,68,98]:
		draw_arc(radar,r,0,TAU,64,Color("819ddc70"),2,true)
	for i in range(-3,4):
		var span := sqrt(98.0*98.0-i*i*24*24)
		for v: Vector2 in [Vector2.UP,Vector2.RIGHT]:
			var q := v.rotated(-heading)
			var mid := radar+q*i*24
			draw_line(mid-q.orthogonal()*span,mid+q.orthogonal()*span,Color("88bceb2f"),1.0)
	for m in markers.size():
		var d := (markers[m]-point).rotated(-heading).limit_length(91.0)
		if m==0:
			var gold_point := radar+d
			draw_colored_polygon(PackedVector2Array([gold_point+Vector2.UP*9,gold_point+Vector2.RIGHT*9,gold_point+Vector2.DOWN*9,gold_point+Vector2.LEFT*9]),ACCENT)
		else:
			draw_circle(radar+d,5,Color("67ecff"))
	draw_colored_polygon(PackedVector2Array([radar+Vector2(0,-12),radar+Vector2(8,9),radar+Vector2(0,5),radar+Vector2(-8,9)]),PAPER)
	_box(Rect2(32,size.y-136,268,104),PANEL,18)
	_text(51,size.y-97,place,20)
	_text(51,size.y-58,"♥ ".repeat(hearts),23,Color("ff566f"))
	_text(179,size.y-60,mode,15,MINT)
	_box(Rect2(size.x-245,size.y-97,210,65),PANEL,18)
	_text(size.x-222,size.y-51,"●  %d    ⚑  %d / 4" % [gold,flags],22,ACCENT)
	if notice:
		_box(Rect2(center.x-440,122,880,55),PANEL)
		_text(center.x-430,158,notice,20,PAPER,860,HORIZONTAL_ALIGNMENT_CENTER)
	if not ready_to_build:
		_box(Rect2(center.x - 160, center.y - 30, 320, 60), PANEL)
		_text(center.x - 160, center.y + 9, "Building the terrain…", 24, PAPER, 320, HORIZONTAL_ALIGNMENT_CENTER)
		return
	for axis: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		draw_line(center + axis * 4.0, center + axis * 12.0, Color("1721369e"), 5.0, true)
		draw_line(center + axis * 4.0, center + axis * 11.0, PAPER, 2.6, true)
	draw_circle(center, 2.0, ACCENT if hover else PAPER)
	_draw_bar(center.x)
	if context:
		_box(Rect2(center.x-520,size.y-(240 if building else 175),1040,49),PANEL)
		_text(center.x-515,size.y-(208 if building else 143),context,19,ACCENT,1030,HORIZONTAL_ALIGNMENT_CENTER)
	if book:
		_codex(center)

func _draw_stats() -> void:
	draw_set_transform(Vector2(0,77))
	_box(Rect2(32, 108, 352, 162), PANEL, 17)
	_text(52, 146, "%d FPS" % _fps, 26, MINT if _fps >= 60 else ACCENT)
	_text(184, 145, "%.2f ms / frame" % _ms, 20, PAPER, 179, HORIZONTAL_ALIGNMENT_RIGHT)
	draw_line(Vector2(52, 160), Vector2(364, 160), Color("39485c"))
	_text(52, 189, "%d draw calls" % _calls, 19, MUTED)
	var memory := "%.0f MiB" % _memory if _memory > 0 else "n/a"
	_text(191, 189, "Static  " + memory, 19, MUTED, 172, HORIZONTAL_ALIGNMENT_RIGHT)
	_text(52, 220, "%d chunks" % _chunks, 19)
	_text(211, 220, "Ready" if _settled else "Streaming…", 19, MINT if _settled else ACCENT, 152, HORIZONTAL_ALIGNMENT_RIGHT)
	var pixels := get_viewport().get_window().size
	var label: String = ["Low", "Balanced", "High"][preset]
	_text(52, 249, "%s   /   %d × %d" % [label, pixels.x, pixels.y], 17, MUTED)

	draw_set_transform(Vector2.ZERO)

func _keycap(x: float, y: float, key: String) -> void:
	var width := maxf(28,12+_font.get_string_size(key,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x)
	_box(Rect2(x,y+3,width,26),Color("90a1c3"),7)
	_box(Rect2(x,y,width,26),PAPER,7)
	_text(x,y+19,key,16,Color("152444"),width,HORIZONTAL_ALIGNMENT_CENTER)

func _draw_bar(mid: float) -> void:
	var y := size.y-86
	if building and builder:
		_box(Rect2(mid-457,y-98,914,90),PANEL,16)
		_text(mid-438,y-65,piece,18,PAPER,180)
		if Pad.active:
			_text(mid-438,y-42,"D-pad  ↑ Parts  ↓ Paint",15,MINT)
			_text(mid-438,y-23,"LB / RB   Select slot",14,MUTED)
		else:
			_text(mid-438,y-42,"I   Library     P   Paint",15,MINT)
			_text(mid-438,y-23,"Shift + Wheel   Color",14,MUTED)
		for index in 10:
			var item := builder.slots[index]
			var x := mid-246+index*68
			var active := index==builder.active_slot
			if active:
				_box(Rect2(x-3,y-91,66,77),MINT if builder.painting else ACCENT,10)
			_box(Rect2(x,y-88,60,71),Color("25385a"),8)
			var icon := inventory.baker.request(item.part_id,item.color_id)
			if icon:
				draw_texture_rect(icon,Rect2(x+2,y-87,56,56),false)
			_box(Rect2(x+7,y-31,28,8),Ink.COLORS[item.color_id],4)
			_text(x+40,y-22,str((index+1)%10),15,PAPER)
	var commands := (pad_hint if pad_hint else controls).split("   ",false)
	var total := 0.0
	for command in commands:
		var pair := command.strip_edges().split(" ",false,1)
		if pair.size()<2:
			continue
		total += maxf(28,12+_font.get_string_size(pair[0],HORIZONTAL_ALIGNMENT_LEFT,-1,16).x)+_font.get_string_size(pair[1],HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+28
	_box(Rect2(mid-total/2-10,y,total+20,53),PANEL,17)
	var x := mid-total/2+8
	for command in commands:
		var pair := command.strip_edges().split(" ",false,1)
		if pair.size()<2:
			continue
		_keycap(x,y+12,pair[0])
		x += maxf(28,12+_font.get_string_size(pair[0],HORIZONTAL_ALIGNMENT_LEFT,-1,16).x)+8
		_text(x,y+32,pair[1],17)
		x += _font.get_string_size(pair[1],HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+20

signal menu_action(action:String)
var _home:=VBoxContainer.new()
var _pages:Dictionary={}
var _page_name:="tools"
var _title_mode:=false
var _pending:=""
var _warning:=Label.new()
var _confirm:Button
var _status:=Label.new()
var _details:=Label.new()
var _walking:Array[Button]=[]
var _ssr:Button
var _prior_page:="tools"
var _prior_focus:Control

func title_settings(open:bool)->void:
	_title_mode=open
	_overlay.visible=open
	_home.visible=not open
	_restart_btn.visible=not open
	if open:
		_show_page("display")
		_buttons[preset].grab_focus()

func set_menu(open: bool) -> void:
	menu = open
	_overlay.visible = open
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
	if open:
		_title_mode=false
		_home.show()
		_restart_btn.show()
		_status.text=""
		_show_page("tools")
		_resume_btn.grab_focus()
	queue_redraw()

func configure_menu(on_foot:bool,reflecting:bool)->void:
	for button in _walking:
		button.disabled=not on_foot
	_details.text=place+"     /     "+mode if on_foot else "Exit your vehicle to use building tools"
	_ssr.set_pressed_no_signal(reflecting)
	_ssr.text="Screen space reflections   ·   "+("On" if reflecting else "Off")

func set_preset(index: int) -> void:
	preset = index
	for i in _buttons.size():
		_buttons[i].button_pressed = i == index
	queue_redraw()

func _show_page(id:String)->void:
	_page_name=id
	for key:String in _pages:
		var page:VBoxContainer=_pages[key]
		page.visible=key==id
		page.position.x=285 if _title_mode else 514
	_home.visible=not _title_mode and id!="confirm"
	if id=="confirm":
		var panel:VBoxContainer=_pages[id]
		panel.position.x=285

func _navigate(id:String)->void:
	_prior_focus=get_viewport().gui_get_focus_owner()
	_show_page(id)
	var page:VBoxContainer=_pages[id]
	for child in page.get_children():
		if child is Button and not child.disabled:
			child.grab_focus()
			break

func menu_back()->void:
	if _page_name=="audio":
		_navigate("display")
		return
	if _page_name=="confirm":
		_show_page(_prior_page)
	elif _title_mode or _page_name=="tools":
		resume_requested.emit()
		return
	else:
		_show_page("tools")
	if is_instance_valid(_prior_focus) and _prior_focus.is_visible_in_tree():
		_prior_focus.grab_focus()
	else:
		_resume_btn.grab_focus()

func _ask(action:String,caption:String)->void:
	_prior_page=_page_name
	_pending=action
	_warning.text="Unsaved progress will be lost.\nYour last save stays on disk."
	_confirm.text=caption
	_navigate("confirm")

func _page(card:Control,id:String,caption:String)->VBoxContainer:
	var stack:=VBoxContainer.new()
	card.add_child(stack)
	stack.position=Vector2(514,52)
	stack.size.x=670
	stack.add_theme_constant_override("separation",14)
	_pages[id]=stack
	_label(stack,caption,30,MINT)
	return stack

func _command(stack:VBoxContainer,caption:String,action:String,foot:=false)->Button:
	var button:=_button(stack,caption)
	button.pressed.connect(menu_action.emit.bind(action))
	if foot:_walking.append(button)
	return button

func _build_menu() -> void:
	var shade := ColorRect.new()
	shade.color = Color("09121fae")
	_overlay = shade
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := Panel.new()
	card.add_theme_stylebox_override("panel", _panel(Color("101e31"), 26))
	shade.add_child(card)
	card.name = "PausePanel"
	Layout.center_box(card,Vector2(1240,928))
	card.add_child(_home)
	_home.position=Vector2(52,52)
	_home.size.x=406
	_home.add_theme_constant_override("separation",14)
	_label(_home,"BRICK FRONTIER",38,ACCENT)
	_label(_home,"EXPEDITION   /   PAUSED",18,MUTED)
	_resume_btn=_button(_home,"Resume     ·     Esc")
	_resume_btn.add_theme_stylebox_override("normal",_panel(Color("bf242b"),12))
	_resume_btn.pressed.connect(resume_requested.emit)
	_command(_home,"Map    ·    O","map",true)
	_command(_home,"Missions    ·    J","missions",true)
	_button(_home,"Tools and travel").pressed.connect(_navigate.bind("tools"))
	_command(_home,"Advanced graphics   ·   F10","studio")
	_button(_home,"Display and controls").pressed.connect(_navigate.bind("display"))
	_button(_home,"World and saves").pressed.connect(_navigate.bind("world"))
	_button(_home,"Back to title").pressed.connect(_ask.bind("title","Return to title"))
	_button(_home,"Quit game").pressed.connect(_ask.bind("quit","Quit game"))
	_label(_home,"D-pad   Move     A   Select     B   Back",16,MUTED)
	_status.add_theme_color_override("font_color",ACCENT)
	_status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_home.add_child(_status)

	var tools:=_page(card,"tools","Tools and travel")
	_details.add_theme_color_override("font_color",ACCENT)
	tools.add_child(_details)
	_command(tools,"Inventory and paint   ·   I","inventory",true)
	_command(tools,"Vehicle workshop   ·   B","workshop",true)
	_command(tools,"Track builder   ·   N","rail",true)
	_command(tools,"Pilot outfitter   ·   U","suit",true)
	_command(tools,"Field guide   ·   M","guide",true)
	_command(tools,"Bricksburg shuttle   ·   F7","shuttle",true)
	_reset_btn=_button(tools, "Return to spawn")
	_reset_btn.pressed.connect(reset_requested.emit)
	_command(tools,"Toggle performance panel   ·   F3","stats")
	_command(tools,"Sample performance   ·   F8","sample")

	var worlds:=_page(card,"world","World and saves")
	_label(worlds,"SINGLE SAVE SLOT    /    FRONTIER",17,ACCENT)
	_command(worlds,"Save world   ·   F5","save")
	_button(worlds,"Load last save   ·   F9").pressed.connect(_ask.bind("load","Load last save"))
	_button(worlds,"New world").pressed.connect(_ask.bind("new","Start a new expedition"))
	_label(worlds,"WORLD RULES",17,MUTED)
	_command(worlds,"Switch Creative / Survival   ·   F6","mode",true)
	_command(worlds,"Cycle weather   ·   H","weather",true)
	_button(worlds,"Back").pressed.connect(menu_back)

	var confirm:=_page(card,"confirm","Leave this world?")
	_warning.add_theme_font_size_override("font_size",22)
	confirm.add_child(_warning)
	_button(confirm,"Cancel").pressed.connect(menu_back)
	_confirm=_button(confirm,"Continue")
	_confirm.pressed.connect(func()->void:
		var action:=_pending
		menu_back()
		menu_action.emit(action))

	var stack:=_page(card,"display","Display and controls")
	_label(stack, RenderingServer.get_current_rendering_method().to_upper()+"     /     VIEW DISTANCE", 17, ACCENT)
	for i in PRESETS.size():
		var btn := _button(stack, "%s     ·     %d chunks" % [PRESETS[i], [10, 16, 16][i]])
		btn.toggle_mode = true
		btn.pressed.connect(preset_selected.emit.bind(i))
		_buttons.append(btn)
	var sync := _button(stack, "VSync   ·   On [Default]")
	set_meta("vsync_button",sync)
	sync.set_meta("choice",0)
	sync.pressed.connect(func() -> void:
		var index := (int(sync.get_meta("choice"))+1)%3
		sync.set_meta("choice",index)
		sync.text = "VSync   ·   "+["On [Default]","Adaptive","Off"][index]
		sync_requested.emit(index))
	_ssr = _button(stack, "Screen space reflections   ·   Off")
	_ssr.toggle_mode = true
	_ssr.disabled = RenderingServer.get_current_rendering_method()!="forward_plus"
	_ssr.toggled.connect(func(on: bool) -> void:
		_ssr.text = "Screen space reflections   ·   "+("On" if on else "Off")
		reflections.emit(on))
	_command(stack,"Toggle fullscreen   ·   F11","fullscreen")
	_restart_btn=_button(stack,"Restart with "+("Mobile" if RenderingServer.get_current_rendering_method()=="forward_plus" else "Forward+"))
	_restart_btn.pressed.connect(restart.emit)
	_label(stack,"WASD   Move     Shift   Sprint     Space   Jump     F   Fly\nMouse   Break / place     1–0   Slots     R T G   Rotate\nCtrl+Z / Y   Undo / redo     V   Camera     E   Interact\nSticks   Move / look     A   Jump     Y   Interact\nD-pad   Parts / paint / tracks / garage     LB / RB   Slot",18,MUTED)
	_button(stack,"Sound and input").pressed.connect(_navigate.bind("audio"))
	var audio:=_page(card,"audio","Sound and input")
	_button(audio,"Back to display").pressed.connect(_navigate.bind("display"))
	_button(stack,"Back").pressed.connect(menu_back)
	_show_page("tools")
	shade.visible = false

func _label(stack: VBoxContainer, caption: String, px: int, color: Color) -> void:
	var item := Label.new()
	item.text = caption
	item.add_theme_font_size_override("font_size", px)
	item.add_theme_color_override("font_color", color)
	stack.add_child(item)

func _button(stack: VBoxContainer, caption: String) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 55
	button.size = Vector2(stack.size.x,55)
	var outline:=_panel(Color.TRANSPARENT,8)
	outline.set_border_width_all(3)
	outline.border_color=ACCENT
	button.add_theme_stylebox_override("focus",outline)
	button.add_theme_font_size_override("font_size", 21)
	button.add_theme_stylebox_override("normal", _panel(Color("24374e"), 12))
	button.add_theme_stylebox_override("hover", _panel(Color("38516d"), 12))
	button.add_theme_stylebox_override("pressed", _panel(Color("137961"), 12))
	stack.add_child(button)
	return button

var book := false
var tailoring := false
var building := true
var context := ""
var panel_cache: Dictionary = {}

func _codex(mid: Vector2) -> void:
	var p := mid-Vector2(530,338)
	_box(Rect2(p,Vector2(1060,676)),PANEL,25)
	_text(p.x+53,p.y+68,"Frontier field guide",36)
	_text(p.x+791,p.y+66,"M   /   Close",20,ACCENT)
	var lines := [
		"01     THE PORT",
		"E   Talk or board     X   Scan a vein     U   Pilot suit     F   Jetpack     V   Camera",
		"F5   Save     F9   Load     F6   Creative / Survival     H   Weather     F3   Profiler",
		"02     FABRICATION",
		"Left / right mouse   Break / place     I   Library   MMB   Pick   P   Paint     R T G   Rotate",
		"Ctrl + C / V   Copy nearby build / paste     Ctrl + Z / Y   History     C   Craft",
		"03     HANGAR",
		"B   Workshop     1–5   Starter     J   Module     Arrows + PgUp / PgDn   Move",
		"Space   Attach     Del   Remove     C   Color     P   Paste build     Enter   Launch",
		"Take skiff 4 above 65 m. Choose a world with O, then press Enter to descend.",
		"04     RAILWAY",
		"N   Track tool     Q   Segment     R   Heading     Space   Lay     K   Deploy",
		"E   Board at south loop     W / S   Drive / brake     L   Switch     H   Whistle"]
	for i in lines.size():
		_text(p.x+55,p.y+127+i*40,lines[i],21,ACCENT if i in [0,3,6,10] else PAPER)

var measuring := false
var report := "F8    Sample frame times and draw calls"
var frames := PackedFloat32Array()
var peak_calls := 0
var since := 0
var previous := 0

func begin_sample() -> void:
	profiler = true
	if DisplayServer.get_name()=="headless":
		report = "Requires a window and GPU renderer"
		return
	frames.clear()
	peak_calls = 0
	since = Time.get_ticks_usec()
	previous = since
	measuring = true

func _sample_frame() -> void:
	var now := Time.get_ticks_usec()
	var elapsed := (now-since)/1000000.0
	frames.append((now-previous)*0.001)
	previous = now
	peak_calls = maxi(peak_calls,int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	report = "Sampling   ·   %.1f / 15 seconds" % elapsed
	if elapsed>=15:
		measuring = false
		frames.sort()
		var p95 := frames[floori(frames.size()*0.95)]
		report = "%.1f FPS   /   p95 %.1f ms   /   peak %d calls" % [frames.size()/elapsed,p95,peak_calls]
		print("BrickFrontier   ",report,"   ",get_viewport().get_window().size,"   ",RenderingServer.get_current_rendering_method())

func _workshop(mid: Vector2) -> void:
	_box(Rect2(mid.x-600,18,1200,67),PANEL,16)
	_text(mid.x-580,46,notice,20,PAPER,1160,HORIZONTAL_ALIGNMENT_CENTER)
	_text(mid.x-550,72,workshop_cursor,17,MUTED)
	_text(mid.x-550,72,workshop_status,17,MINT if workshop_status.begins_with("Ready") else ACCENT,1100,HORIZONTAL_ALIGNMENT_RIGHT)
