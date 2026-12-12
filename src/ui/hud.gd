extends Control

const Ink := preload("res://src/world/palette.gd")
const Stream := preload("res://src/world/stream.gd")
const PAPER := Color("f4f8ff")
const MUTED := Color("bbcddd")
const PANEL := Color("101e31ed")
const ACCENT := Color("ffcf47")
const MINT := Color("73e7bc")
const PRESETS := ["Low", "Iris Xe Balanced [Default]", "High"]

signal preset_selected(index: int)
signal resume_requested
signal reset_requested

var profiler := true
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
var _overlay: Control
var _buttons: Array[Button] = []
var _font: Font

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	_build_menu()

func _panel(color: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	return style

func _box(rect: Rect2, color: Color, radius: int = 12) -> void:
	draw_style_box(_panel(color, radius), rect)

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
	_frames += 1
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
	if menu:
		return
	var center := (size * 0.5).round()
	_box(Rect2(32, 32, 352, 66), PANEL, 17)
	_box(Rect2(51, 47, 37, 36), ACCENT, 8)
	for point: Vector2 in [Vector2(63, 59), Vector2(76, 59), Vector2(63, 72), Vector2(76, 72)]:
		draw_circle(point + Vector2.DOWN, 4.8, Color("c08418"))
		draw_circle(point, 4.5, Color("ffe994"))
	_text(103, 74, "BrickFrontier", 26)
	_text(252, 73, "CREATIVE", 17, ACCENT, 112, HORIZONTAL_ALIGNMENT_RIGHT)
	if profiler:
		_draw_stats()
	_box(Rect2(size.x - 341, 32, 309, 52), PANEL, 14)
	_text(size.x - 320, 65, "F3   Profiler      Esc   Settings", 20)
	if not ready_to_build:
		_box(Rect2(center.x - 160, center.y - 30, 320, 60), PANEL)
		_text(center.x - 160, center.y + 9, "Building the terrain…", 24, PAPER, 320, HORIZONTAL_ALIGNMENT_CENTER)
		return
	for axis: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		draw_line(center + axis * 4.0, center + axis * 12.0, Color("1721369e"), 5.0, true)
		draw_line(center + axis * 4.0, center + axis * 11.0, PAPER, 2.6, true)
	draw_circle(center, 2.0, ACCENT if hover else PAPER)
	_draw_bar(center.x)

func _draw_stats() -> void:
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

func _draw_bar(mid: float) -> void:
	var y := size.y - 132.0
	_box(Rect2(mid - 380, y, 760, 100), PANEL, 20)
	for slot in range(1, 11):
		var x := mid - 368 + (slot - 1) * 74
		var color: Color = Ink.COLORS[slot]
		var active := slot == selected
		_box(Rect2(x, y + 10, 69, 80), ACCENT if active else Color("28394c"), 13)
		_box(Rect2(x + 15, y + 29, 39, 24), color.darkened(0.37), 5)
		_box(Rect2(x + 15, y + 21, 39, 19), color, 5)
		draw_circle(Vector2(x + 34.5, y + 26), 9, color.darkened(0.23))
		draw_circle(Vector2(x + 34.5, y + 23), 9, color.lightened(0.14))
		_text(x, y + 79, str(slot % 10), 18, PANEL if active else PAPER, 69, HORIZONTAL_ALIGNMENT_CENTER)
	_box(Rect2(mid - 171, y - 54, 342, 43), PANEL, 12)
	_text(mid - 151, y - 25, Ink.LABELS[selected], 21, PAPER)
	_text(mid + 10, y - 25, "1 × 1   /   3 plates", 17, MUTED, 141, HORIZONTAL_ALIGNMENT_RIGHT)
	_box(Rect2(32, size.y - 125, 354, 92), PANEL, 15)
	_text(52, size.y - 90, "LMB   Break     RMB   Place", 20)
	_text(52, size.y - 56, "Flying   /   F to land" if flying else "Walking   /   F to fly", 19, MINT)

func set_menu(open: bool) -> void:
	menu = open
	_overlay.visible = open
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
	if open:
		_buttons[preset].grab_focus()
	queue_redraw()

func set_preset(index: int) -> void:
	preset = index
	for i in _buttons.size():
		_buttons[i].button_pressed = i == index
	queue_redraw()

func _build_menu() -> void:
	var shade := ColorRect.new()
	shade.color = Color("09121fae")
	_overlay = shade
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := Panel.new()
	card.add_theme_stylebox_override("panel", _panel(Color("101e31"), 26))
	shade.add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.size = Vector2(730, 736)
	card.position -= card.size * 0.5
	var stack := VBoxContainer.new()
	card.add_child(stack)
	stack.position = Vector2(44, 35)
	stack.size.x = 642
	stack.add_theme_constant_override("separation", 12)
	_label(stack, "Graphics settings", 34, PAPER)
	_label(stack, "MOBILE RENDERER     /     VIEW DISTANCE", 17, MINT)
	for i in PRESETS.size():
		var btn := _button(stack, "%s     ·     %d chunks" % [PRESETS[i], [10, 16, 16][i]])
		btn.toggle_mode = true
		btn.pressed.connect(preset_selected.emit.bind(i))
		_buttons.append(btn)
	_label(stack, "Controls", 27, PAPER)
	_label(stack, "WASD   Move      Shift   Sprint      Space   Jump\nF   Toggle flight      Space / Ctrl   Rise / descend\nLeft click   Break      Right click   Place      Wheel / 1–0   Color\nCtrl+Z / Ctrl+Y   Undo / redo      F3   Profiler      F11   Fullscreen", 20, MUTED)
	_button(stack, "Return to spawn").pressed.connect(reset_requested.emit)
	_button(stack, "Resume     ·     Esc").pressed.connect(resume_requested.emit)
	_label(stack, "Creative test world   ·   Edits last until you close the game.", 17, MUTED)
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
	button.custom_minimum_size.y = 57
	button.add_theme_font_size_override("font_size", 21)
	button.add_theme_stylebox_override("normal", _panel(Color("24374e"), 12))
	button.add_theme_stylebox_override("hover", _panel(Color("38516d"), 12))
	button.add_theme_stylebox_override("pressed", _panel(Color("137961"), 12))
	stack.add_child(button)
	return button
