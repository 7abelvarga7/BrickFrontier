extends CanvasLayer
const Layout := preload("res://src/ui/hud_layout.gd")
var surface := Control.new()
const Catalog := preload("res://src/core/brick_catalog.gd")
const Baker := preload("res://src/ui/thumbnail_baker.gd")
signal recipe(index:int)
signal action(key: int, shift: bool)
signal select(id: int)
var baker := Baker.new()
var grid := GridContainer.new()
signal bay_selected(index:int)
var bays:Array[Button]=[]
var capacity:=ProgressBar.new()
var models: Array[Button] = []
var status := Label.new()
var buttons: Dictionary = {}
var title := Label.new()
var color := 1
var tab := 5
var selected := 60
const ACTIVE := Color("ffc959")
const PAPER := Color("f5faff")
const NIGHT := Color("10213afa")

func skin(tint: Color, r := 13) -> StyleBoxFlat:
	var style:=preload("res://src/ui/launchpad.gd").plate(tint,r)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 7
	style.content_margin_bottom = 7
	return style

func pill(parent: Control, label: String, key: int, shift := false) -> Button:
	var btn := Button.new()
	btn.text = label
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(93,44)
	btn.add_theme_stylebox_override("normal",skin(NIGHT))
	btn.add_theme_stylebox_override("hover",skin(Color("235798")))
	btn.add_theme_color_override("font_color",PAPER)
	btn.pressed.connect(func() -> void: action.emit(key,shift))
	parent.add_child(btn)
	buttons[key] = btn
	return btn

func _fit_viewport() -> void:
	Layout.fit(surface)

func _ready() -> void:
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(surface)
	get_viewport().size_changed.connect(_fit_viewport)
	_fit_viewport()
	layer = 8
	add_child(baker)
	var dock := PanelContainer.new()
	surface.add_child(dock)
	dock.name = "PartsDock"
	dock.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	dock.offset_left = 32
	dock.offset_top = 152
	dock.offset_bottom = -166
	dock.offset_right = 351
	dock.add_theme_stylebox_override("panel",skin(NIGHT,18))
	var column := VBoxContainer.new()
	dock.add_child(column)
	column.add_child(title)
	var factory:=MenuButton.new()
	factory.text="Road models   ▾"
	factory.tooltip_text="Replace current rover bay • Undo to restore"
	factory.focus_mode=Control.FOCUS_NONE
	factory.get_popup().add_item("Factory rover",0)
	var names:=preload("res://src/vehicles/coachwork.gd").TITLES
	for i in names.size():
		factory.get_popup().add_item(names[i],i+1)
	factory.get_popup().add_separator("City fleet")
	var fleet:=preload("res://src/vehicles/fleet/road.gd").NAMES
	for i in fleet.size():factory.get_popup().add_item(fleet[i],10+i)
	factory.get_popup().id_pressed.connect(recipe.emit)
	column.add_child(factory)
	var row:=HBoxContainer.new()
	column.add_child(row)
	for i in 3:
		var b:=Button.new()
		b.text="Bay %d"%(i+1)
		b.custom_minimum_size=Vector2(90,40)
		b.focus_mode=Control.FOCUS_NONE
		b.pressed.connect(bay_selected.emit.bind(i))
		b.add_theme_stylebox_override("hover",skin(Color("2476af")))
		row.add_child(b)
		bays.append(b)
	capacity.max_value=256
	capacity.custom_minimum_size.y=12
	capacity.show_percentage=false
	capacity.add_theme_stylebox_override("background",preload("res://src/ui/launchpad.gd").plate(Color("061938")))
	capacity.add_theme_stylebox_override("fill",preload("res://src/ui/launchpad.gd").plate(Color("38deb8")))
	column.add_child(capacity)
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.add_theme_color_override("font_color",ACTIVE)
	title.add_theme_font_size_override("font_size",21)
	var tabs := OptionButton.new()
	for name_text: String in Catalog.CATEGORIES:
		tabs.add_item(name_text)
	tabs.selected = tab
	tabs.item_selected.connect(category)
	tabs.focus_mode = Control.FOCUS_NONE
	column.add_child(tabs)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	grid.columns = 3
	scroll.add_child(grid)
	category(tab)
	var line := HBoxContainer.new()
	column.add_child(line)
	pill(line,"Paint",KEY_L)
	pill(line,"Color",KEY_C)
	pill(line,"Paste",KEY_P)
	var classes := HBoxContainer.new()
	surface.add_child(classes)
	classes.name = "VehicleClasses"
	classes.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	classes.alignment = BoxContainer.ALIGNMENT_CENTER
	classes.offset_top = 96
	classes.offset_bottom = 140
	classes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 5:
		var b := pill(classes,["Rover","Bush plane","Speedboat","Star skiff","Helicopter"][i],KEY_1+i)
		b.custom_minimum_size.x = 149
		models.append(b)
	var toolbar := HBoxContainer.new()
	surface.add_child(toolbar)
	toolbar.name = "WorkshopToolbar"
	toolbar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	toolbar.alignment = BoxContainer.ALIGNMENT_CENTER
	toolbar.offset_top = -84
	toolbar.offset_bottom = -40
	toolbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for pair: Array in [["↶ Undo",KEY_Z],["↷ Redo",KEY_Y],["↻ Turn",KEY_R],["⇆ Mirror",KEY_M],["◉ Balance",KEY_I],["+ Fit",KEY_F],["Stack",KEY_X],["Bay",KEY_V],["Bare frame",KEY_BACKSPACE],["Restore",KEY_HOME],["▶ Launch",KEY_ENTER],["× Exit",KEY_B]]:
		pill(toolbar,pair[0],pair[1],pair[1]==KEY_BACKSPACE)
	buttons[KEY_HOME].text = "View"
	buttons[KEY_ENTER].add_theme_stylebox_override("normal",skin(Color("09776b")))
	surface.add_child(status)
	status.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	status.offset_left = -615
	status.offset_right = 615
	status.offset_top = -145
	status.offset_bottom = -101
	status.clip_text = true
	status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_stylebox_override("normal",skin(NIGHT))

func category(index: int) -> void:
	tab = index
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	for id in Catalog.ids(index):
		var entry := Catalog.get_part(id)
		var btn := Button.new()
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(90,102)
		btn.text = entry.label
		btn.tooltip_text = "%s   /   %.1f kg   /   %s"%[entry.label,entry.mass,entry.extent]
		btn.add_theme_font_size_override("font_size",13)
		btn.clip_text = true
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		btn.expand_icon = true
		btn.icon = baker.request(id,color)
		btn.set_meta("part",id)
		btn.pressed.connect(select.emit.bind(id))
		grid.add_child(btn)
	refresh_icons()

func refresh_icons() -> void:
	for child in grid.get_children():
		var id: int = child.get_meta("part")
		(child as Button).icon = baker.request(id,color)
		child.add_theme_stylebox_override("normal",skin(Color("176298") if id==selected else Color("203957")))

func bay_info(active:int,used:int,undo_ok:bool,redo_ok:bool)->void:
	for i in bays.size():
		bays[i].add_theme_stylebox_override("normal",skin(Color("1667ad") if active==i else Color("273952")))
	buttons[KEY_Z].disabled=not undo_ok
	buttons[KEY_Y].disabled=not redo_ok
	capacity.value=used
	capacity.tooltip_text="%d / 256 pieces"%used
	capacity.modulate=Color("ff8257") if used>112 else PAPER

func update_info(index: int, bay: int, id: int, tint: int, mirror: bool, inspect: bool, loose: int) -> void:
	if color!=tint or id!=selected:
		selected = id
		color = tint
		refresh_icons()
	title.text = "  BAY %d   /   %s" % [bay+1,Catalog.get_part(selected).get("label","Brick")]
	for i in models.size():
		models[i].add_theme_stylebox_override("normal",skin(Color("0e6f80") if i==index else NIGHT))
		models[i].add_theme_color_override("font_color",ACTIVE if i==index else PAPER)
	buttons[KEY_M].add_theme_color_override("font_color",ACTIVE if mirror else PAPER)
	buttons[KEY_I].add_theme_color_override("font_color",ACTIVE if inspect else PAPER)
	status.text = "Left   Attach     Shift+left   Paint brick     Right   Remove     Middle   Sample / orbit     Wheel   Zoom"
	if inspect:
		status.text = "Gold   Mass       Cyan   Thrust       Pink   Lift at 30 m/s"
	if loose:
		status.text = "%d disconnected   ·   Check red mounts     |     " % loose + status.text
	status.modulate = Color("ffac8d") if loose else PAPER
