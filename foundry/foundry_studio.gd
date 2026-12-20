class_name FoundryStudio
extends CanvasLayer

const Loader := preload("res://foundry/foundry_loader.gd")
const RECIPES := {
	"Old West":"old_west_canyon_town", "Middle Zealand":"middle_zealand_village",
	"Luna":"luna_moon_base", "Alien":"alien_crystal_marsh"
}
var game: Node
var metrics := Label.new()
var content := VBoxContainer.new()
var prior_mouse: Input.MouseMode
var refresh := 0.0

func _ready() -> void:
	game = get_parent()
	layer = 20
	process_mode = PROCESS_MODE_ALWAYS
	prior_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	var panel := PanelContainer.new()
	add_child(panel)
	panel.position = Vector2(24,44)
	var margin := MarginContainer.new()
	panel.add_child(margin)
	for side: String in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,14)
	margin.add_child(content)
	var bar := _row()
	var title := Label.new()
	title.text = "FoundryStudio"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size",21)
	bar.add_child(title)
	_button(bar,"Close   F10",_close)
	content.add_child(metrics)
	var times := _row()
	for i in 4:
		_button(times,["Dawn","Noon","Golden","Night"][i],_time.bind([0.26,0.5,0.71,0.0][i]))
	var weather := _row()
	for i in 3:
		_button(weather,["Clear","Rain","Snow"][i],_weather.bind(i))
	var repair := _button(content,"Repair Current Block",_repair)
	repair.disabled = game.survival or not is_instance_valid(game.city)
	content.add_child(HSeparator.new())
	var preview := Label.new()
	preview.text = "WorldRecipe    /    Lots · Flora · Tiles"
	for label: String in RECIPES:
		var loader := Loader.read("res://data/foundry/recipes/"+RECIPES[label]+".json")
		preview.text += "\n"+label+"    "
		if loader == null:
			preview.text += "Unavailable"
			continue
		var chunk: Dictionary = loader.chunk(Vector2i.ZERO)
		preview.text += "%d · %d · %d" % [chunk.lots.size(),chunk.flora.size(),chunk.tiles.size()]
	content.add_child(preview)

func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	content.add_child(row)
	return row

func _button(parent: Control, caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _time(value: float) -> void:
	game.climate.time = value
	game.climate.tick = 1.0
	game.climate.step(0.0,game.player.position,game.sun,game.sky_env,game.skyline,game.port)

func _weather(value: int) -> void:
	game.climate.set_weather(value)
	_time(game.climate.time)

func _repair() -> void:
	game._repair_block()
	_close()

func _process(dt: float) -> void:
	refresh -= dt
	if refresh > 0.0: return
	refresh = 0.25
	metrics.text = "%d FPS   ·   %d draws   ·   %.1f static MB" % [Engine.get_frames_per_second(),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.MEMORY_STATIC)/1e6]

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_F10,KEY_ESCAPE]:
		get_viewport().set_input_as_handled()
		_close()

func _close() -> void:
	queue_free()

func _exit_tree() -> void:
	get_tree().paused = false
	Input.mouse_mode = prior_mouse
