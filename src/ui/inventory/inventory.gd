extends ColorRect

const Layout := preload("res://src/ui/hud_layout.gd")
const Catalog := preload("res://src/core/brick_catalog.gd")
const Baker := preload("res://src/ui/thumbnail_baker.gd")
const Ink := preload("res://src/world/palette.gd")
const Hotbar := preload("res://src/ui/hotbar/hotbar.gd")
const Builder := preload("res://src/building/builder.gd")
const GOLD := Color("ffcb51")
const TEAL := Color("63ead2")
var baker := Baker.new()
var builder: Builder
var slots: Array[Dictionary]
var category := -1
var _last_filter := ""
var feature:=OptionButton.new()
var results:=Label.new()
var search := LineEdit.new()
var grid := GridContainer.new()
var tabs: Array[Button] = []
var cards: Array[Button] = []
var _matches:Array[Card] = []
var swatches: Array[Button] = []
var wells: Array[Button] = []
var status := Label.new()
var scroll := ScrollContainer.new()
var paint: Button
var empty := Label.new()
var old_mouse := Input.MOUSE_MODE_CAPTURED

class Card extends Button:
	var entry: Dictionary
	var socket := -1
	var catalog_id := -1
	signal dropped(index: int, data: Dictionary)

	func _get_drag_data(_at: Vector2) -> Variant:
		var picture := TextureRect.new()
		picture.texture = icon
		picture.custom_minimum_size = Vector2(72,72)
		set_drag_preview(picture)
		return entry.duplicate()

	func _can_drop_data(_at: Vector2, data: Variant) -> bool:
		return socket>=0 and Hotbar.valid(data)

	func _drop_data(_at: Vector2, data: Variant) -> void:
		dropped.emit(socket,data)

func bind(records: Array[Dictionary]) -> void:
	slots = records
	builder.slot_changed.connect(_refresh)
	if builder.bus:
		baker.thumbnail_ready.connect(builder.bus.thumbnail_ready.emit)
	_refresh(builder.active_slot,slots[builder.active_slot])

func _style(bg: Color, outline := Color.TRANSPARENT) -> StyleBoxFlat:
	var style:=preload("res://src/ui/launchpad.gd").plate(bg)
	if outline.a>0:
		style.set_border_width_all(3)
		style.border_color=outline
	return style

func _skin(button: Button, shade := Color("23395a")) -> void:
	button.add_theme_font_size_override("font_size",17)
	button.add_theme_stylebox_override("normal",_style(shade))
	button.add_theme_stylebox_override("hover",_style(shade.lightened(0.13),TEAL))
	button.add_theme_stylebox_override("pressed",_style(shade.lightened(0.14),GOLD))
	button.add_theme_stylebox_override("focus",_style(Color.TRANSPARENT,TEAL))

func _row(parent: Control, y: float, gap := 9) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.position = Vector2(40,y)
	row.add_theme_constant_override("separation",gap)
	parent.add_child(row)
	return row

func _button(parent: Control, caption: String, width: int, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(width,44)
	_skin(button)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _card(parent: Control, dimensions: Vector2) -> Card:
	var card := Card.new()
	card.custom_minimum_size = dimensions
	card.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	card.expand_icon = true
	card.clip_text = true
	card.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_skin(card)
	card.add_theme_font_size_override("font_size",15)
	parent.add_child(card)
	return card

func _ready() -> void:
	hide()
	color = Color("050e20cc")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(baker)
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel",_style(Color("0d1d37"),Color("314768")))
	add_child(panel)
	panel.name = "LibraryPanel"
	Layout.center_box(panel,Vector2(1400,948))
	var header := _row(panel,30,18)
	var title := Label.new()
	title.text = "PART LIBRARY"
	title.add_theme_font_size_override("font_size",31)
	title.custom_minimum_size.x = 275
	header.add_child(title)
	search.placeholder_text = "Name or part number"
	search.clear_button_enabled = true
	search.custom_minimum_size = Vector2(345,50)
	search.add_theme_font_size_override("font_size",19)
	header.add_child(search)
	search.text_changed.connect(_query)
	for item:String in ["Any feature","Studded","Clear","Light source","Moving"]:
		feature.add_item(item)
	feature.custom_minimum_size.x=197
	feature.add_theme_stylebox_override("normal",_style(Color("195489")))
	feature.item_selected.connect(func(_index:int)->void:_filter())
	header.add_child(feature)
	results.position=Vector2(1164,720)
	results.add_theme_font_size_override("font_size",19)
	results.add_theme_color_override("font_color",GOLD)
	panel.add_child(results)
	paint = _button(header,"Paint mode",205,_toggle)
	_button(header,"Done    Esc",184,close)
	var tab_row := _row(panel,100)
	for i in range(-1,Catalog.CATEGORIES.size()):
		tabs.append(_button(tab_row,"All" if i==-1 else Catalog.CATEGORIES[i],138,_category.bind(i)))
	panel.add_child(scroll)
	scroll.position = Vector2(40,162)
	scroll.size = Vector2(1320,470)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	grid.columns = 9
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",8)
	scroll.add_child(grid)
	scroll.follow_focus = true
	scroll.get_v_scroll_bar().value_changed.connect(_visible_rows)
	empty.text = "No matching parts. Try a different name or category."
	empty.position = Vector2(40,220)
	empty.add_theme_font_size_override("font_size",21)
	panel.add_child(empty)
	for id in Catalog.ids():
		var card := _card(grid,Vector2(136,144))
		card.catalog_id = id
		card.text = Catalog.get_part(id).label
		card.pressed.connect(_choose.bind(id))
		card.mouse_entered.connect(_inspect.bind(id))
		card.focus_entered.connect(_inspect.bind(id))
		cards.append(card)
	var palette := _row(panel,651,10)
	for id in range(1,Ink.COLORS.size()):
		var button := _button(palette,"",50,_color.bind(id))
		button.tooltip_text = Ink.LABELS[id] if id<Ink.LABELS.size() else "#"+Ink.COLORS[id].to_html(false)
		_skin(button,Ink.COLORS[id])
		swatches.append(button)
	status.position = Vector2(40,720)
	status.add_theme_font_size_override("font_size",20)
	status.add_theme_color_override("font_color",TEAL)
	panel.add_child(status)
	var bar := _row(panel,765,11)
	for i in 10:
		var socket := _card(bar,Vector2(122,126))
		socket.socket = i
		socket.dropped.connect(_drop)
		socket.pressed.connect(_slot.bind(i))
		wells.append(socket)

func open(controller: bool) -> void:
	old_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show()
	_refresh(builder.active_slot,slots[builder.active_slot])
	if controller:
		tabs[category+1].grab_focus()
	else:
		search.grab_focus()
		search.select_all()

func close() -> void:
	if visible:
		hide()
		Input.mouse_mode = old_mouse
		builder.aim()

func _slot(index: int) -> void:
	builder.activate(index)

func _drop(index: int, entry: Dictionary) -> void:
	builder.painting = false
	builder.assign(index,entry)

func _color(id: int) -> void:
	builder.recolor(id)

func _choose(id: int) -> void:
	_drop(builder.active_slot,{"part_id":id,"color_id":builder.slot,"rotation":0})

func _toggle() -> void:
	builder.painting = not builder.painting
	_refresh(builder.active_slot,slots[builder.active_slot])

func _query(value: String) -> void:
	if not value.is_empty():
		category = -1
	_filter()

func _category(id: int) -> void:
	search.clear()
	category = id
	_filter()

func _inspect(id:int)->void:
	var part:=Catalog.get_part(id)
	var span:Vector3i=part.extent
	status.text="Slot %d    /    %s    ·    %d × %d studs    ·    %d plates high    ·    %.1f kg" % [(builder.active_slot+1)%10,part.label,span.x,span.z,span.y,part.mass]

func _filter() -> void:
	var signature := "%d:%d:%d:%s" % [category,builder.slot,feature.selected,search.text]
	if signature==_last_filter:
		return
	_last_filter = signature
	var query := search.text.strip_edges().to_lower().replace("x","×")
	var flag:int=[0,Catalog.STUDS,Catalog.CLEAR,Catalog.EMISSIVE,Catalog.MOVING][feature.selected]
	var count := 0
	_matches.clear()
	for i in tabs.size():
		tabs[i].add_theme_stylebox_override("normal",_style(Color("125968") if i==category+1 else Color("23395a")))
	for i in cards.size():
		var card := cards[i] as Card
		var id := card.catalog_id
		var part := Catalog.get_part(id)
		card.visible = (flag==0 or (int(part.flags)&flag)!=0) and (category==-1 or category==part.category) and (query.is_empty() or query in card.text.to_lower().replace("x","×") or query==str(id))
		if card.visible:
			count += 1
			card.entry = {"part_id":id,"color_id":builder.slot,"rotation":0}
			card.tooltip_text = "%s   ·   %s   ·   #%d" % [card.text,part.extent,id]
			card.icon = baker.swatch(builder.slot)
			_matches.append(card)
	results.text="%d / %d parts" % [count,cards.size()]
	empty.visible = count==0
	var focus := get_viewport().gui_get_focus_owner()
	if not focus or not scroll.is_ancestor_of(focus):
		scroll.scroll_vertical = 0

	_visible_rows(scroll.scroll_vertical)

func _visible_rows(offset:float)->void:
	if not visible or _matches.is_empty(): return
	var pitch:=_matches[0].custom_minimum_size.y+grid.get_theme_constant("v_separation")
	var first:=maxi(0,floori(offset/pitch)-1)*grid.columns
	var limit:=mini(_matches.size(),(ceili((offset+scroll.size.y)/pitch)+1)*grid.columns)
	for i in range(first,limit):
		var card:=_matches[i]
		card.icon=baker.request(card.catalog_id,builder.slot)

func _refresh(index: int, entry: Dictionary) -> void:
	for i in wells.size():
		var socket := wells[i] as Card
		socket.entry = slots[i]
		socket.text = "%d   %s" % [(i+1)%10,Catalog.get_part(slots[i].part_id).label]
		socket.tooltip_text = socket.text
		socket.icon = baker.request(slots[i].part_id,slots[i].color_id)
		socket.add_theme_stylebox_override("normal",_style(Color("28476b"),GOLD if i==index else Color.TRANSPARENT))
	if not visible:
		return
	status.text = "Slot %d   ·   %s      /      Click a part to equip or drag to a slot.     LB / RB   Change slot" % [(index+1)%10,Catalog.get_part(entry.part_id).label]
	paint.text = "Paint   ON" if builder.painting else "Paint   OFF"
	var picked:=_style(Color("195489"),GOLD)
	var normal:=_style(Color("23395a"))
	for card:Card in cards:
		card.add_theme_stylebox_override("normal",picked if card.catalog_id==entry.part_id else normal)
	for i in swatches.size():
		swatches[i].add_theme_stylebox_override("normal",_style(Ink.COLORS[i+1],GOLD if i+1==entry.color_id else Color.TRANSPARENT))
	_filter()
