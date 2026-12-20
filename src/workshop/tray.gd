extends CanvasLayer
const Catalog := preload("res://src/core/brick_catalog.gd")
const Baker := preload("res://src/ui/thumbnail_baker.gd")
signal action(key: int, shift: bool)
signal select(id: int)
var baker := Baker.new()
var grid := GridContainer.new()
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
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.set_corner_radius_all(r)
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

func _ready() -> void:
	layer = 8
	add_child(baker)
	var dock := PanelContainer.new()
	add_child(dock)
	dock.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	dock.offset_left = 32
	dock.offset_top = 152
	dock.offset_bottom = -128
	dock.offset_right = 351
	dock.add_theme_stylebox_override("panel",skin(NIGHT,18))
	var column := VBoxContainer.new()
	dock.add_child(column)
	column.add_child(title)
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
	add_child(classes)
	classes.set_anchors_preset(Control.PRESET_CENTER_TOP)
	classes.position += Vector2(-380,97)
	for i in 5:
		var b := pill(classes,["Rover","Bush plane","Speedboat","Star skiff","Helicopter"][i],KEY_1+i)
		b.custom_minimum_size.x = 149
		models.append(b)
	var toolbar := HBoxContainer.new()
	add_child(toolbar)
	toolbar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	toolbar.position += Vector2(-580,-85)
	for pair: Array in [["↶ Undo",KEY_Z],["↷ Redo",KEY_Y],["↻ Turn",KEY_R],["⇆ Mirror",KEY_M],["◉ Balance",KEY_I],["+ Fit",KEY_F],["Stack",KEY_X],["Bay",KEY_V],["Bare frame",KEY_BACKSPACE],["Restore",KEY_HOME],["▶ Launch",KEY_ENTER],["× Exit",KEY_B]]:
		pill(toolbar,pair[0],pair[1],pair[1]==KEY_BACKSPACE)
	buttons[KEY_HOME].text = "View"
	buttons[KEY_ENTER].add_theme_stylebox_override("normal",skin(Color("09776b")))
	add_child(status)
	status.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	status.position += Vector2(-530,-145)
	status.custom_minimum_size.x = 1060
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
		btn.tooltip_text = entry.label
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

func update_info(index: int, bay: int, id: int, tint: int, mirror: bool, inspect: bool, loose: int) -> void:
	if color!=tint or id!=selected:
		selected = id
		color = tint
		refresh_icons()
	title.text = "  BAY %d   /   %s" % [bay+1,Catalog.get_part(selected).get("label","Brick")]
	for i in models.size():
		models[i].add_theme_color_override("font_color",ACTIVE if i==index else PAPER)
	buttons[KEY_M].add_theme_color_override("font_color",ACTIVE if mirror else PAPER)
	buttons[KEY_I].add_theme_color_override("font_color",ACTIVE if inspect else PAPER)
	status.text = "Left   Attach     Right   Remove     Middle   Sample     Drag middle   Orbit     Wheel   Zoom"
	if inspect:
		status.text = "Gold   Mass       Cyan   Thrust       Pink   Lift at 30 m/s"
	if loose:
		status.text = "%d disconnected   ·   Check red mounts     |     " % loose + status.text
	status.modulate = Color("ffac8d") if loose else PAPER
