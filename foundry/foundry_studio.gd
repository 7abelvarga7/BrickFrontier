class_name FoundryStudio
extends CanvasLayer

const Profile := preload("res://foundry/studio_profile.gd")
const Loader := preload("res://foundry/foundry_loader.gd")
const RECIPES := {
	"Old West":"old_west_canyon_town", "Middle Zealand":"middle_zealand_village",
	"Luna":"luna_moon_base", "Alien":"alien_crystal_marsh"
}
const ACCENT := Color("78ebce")
const MUTED := Color("a8bfd3")
const TABS := ["Scene","Grade","Surface","Quality"]
var game: Node
var metrics := Label.new()
var content := VBoxContainer.new()
var scroll := ScrollContainer.new()
var tabs: Array[Button]=[]
var prior_mouse: Input.MouseMode
var refresh := 0.0
var original: Dictionary
var values: Dictionary
var old_time: float
var old_weather: int
var tab:=0
var dirty:=false
var clock:HSlider
var status:=Label.new()
var hud_visible:bool
var ghost_visible:bool
var rain_mode:Node.ProcessMode

static func restore(owner_game:Node)->void:
	Profile.restore(owner_game)

func _ready() -> void:
	game = get_parent()
	layer = 20
	process_mode = PROCESS_MODE_ALWAYS
	prior_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	hud_visible=game.hud.visible
	ghost_visible=game.builder.preview.visible
	rain_mode=game.climate.rain.process_mode
	game.hud.hide()
	game.builder.preview.hide()
	game.climate.rain.process_mode=PROCESS_MODE_ALWAYS
	original=Profile.read(game)
	values=original.duplicate()
	old_time=game.climate.time
	old_weather=game.climate.weather
	var panel := PanelContainer.new()
	add_child(panel)
	panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	panel.offset_left=-542
	panel.offset_right=-24
	panel.offset_top=28
	panel.offset_bottom=-28
	var frame:=StyleBoxFlat.new()
	frame.bg_color=Color("0c1a2af5")
	frame.set_corner_radius_all(18)
	frame.set_content_margin_all(22)
	frame.set_border_width_all(1)
	frame.border_color=Color("466177")
	panel.add_theme_stylebox_override("panel",frame)
	var stack:=VBoxContainer.new()
	stack.add_theme_constant_override("separation",13)
	panel.add_child(stack)
	var bar:=_row(stack)
	var title:=_label(bar,"FoundryStudio",Color.WHITE,29)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_label(bar,"LIVE EDIT",ACCENT,16)
	stack.add_child(metrics)
	metrics.modulate=MUTED
	var nav:=_row(stack)
	var group:=ButtonGroup.new()
	for i in TABS.size():
		var button:=_button(nav,TABS[i],_page.bind(i))
		button.toggle_mode=true
		button.button_group=group
		tabs.append(button)
	stack.add_child(HSeparator.new())
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.follow_focus=true
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	stack.add_child(scroll)
	content.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation",12)
	scroll.add_child(content)
	stack.add_child(HSeparator.new())
	status.text="LB / RB   Tabs      B   Revert      F10   Save & close"
	status.modulate=MUTED
	stack.add_child(status)
	var actions:=_row(stack)
	_button(actions,"Reset",_reset)
	_button(actions,"Revert",_cancel)
	_button(actions,"Save & close",_close).modulate=ACCENT
	_page(0)
	tabs[0].grab_focus()

func _page(index:int)->void:
	tab=wrapi(index,0,TABS.size())
	tabs[tab].set_pressed_no_signal(true)
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	scroll.scroll_vertical=0
	match tab:
		0: _scene()
		1: _grade()
		2: _surface()
		3: _quality()

func _scene()->void:
	_heading("SUN PATH")
	var times := _row(content)
	for i in 4:
		_button(times,["Dawn","Noon","Golden","Night"][i],_time.bind([0.26,0.5,0.71,0.0][i]))
	clock=_slider("Time of day","time",1.0,game.climate.time*1440.0,0,1439)
	_toggle("Freeze clock after closing","freeze")
	_slider("Day speed","speed",0.05)
	_heading("WEATHER & AIR")
	var weather := _row(content)
	for i in 3:
		var b:=_button(weather,["Clear","Rain","Snow"][i],_weather.bind(i))
		if i==game.climate.weather: b.modulate=ACCENT
	_slider("Haze","haze")
	_slider("Fog start (m)","fog_depth_begin",5)
	_slider("Fog end (m)","fog_depth_end",10)
	_heading("SKY & LIGHT")
	_slider("Sun azimuth °","bearing",1)
	_slider("Light warmth","warmth")
	_slider("Cloud cover","clouds")
	_slider("Wind speed","wind",0.05)
	_slider("Starlight","stars")
	_slider("Sun halo","halo")
	_slider("Aerial perspective","fog_aerial_perspective")
	_heading("CITY MAINTENANCE")
	var repair:=_button(content,"Repair Current Block",_repair)
	repair.disabled=game.survival or not is_instance_valid(game.city)
	_label(content,"WorldRecipe     /     Lots · Flora · Tiles",MUTED)
	for label:String in RECIPES:
		var loader:=Loader.read("res://data/foundry/recipes/"+RECIPES[label]+".json")
		var stats:="Unavailable"
		if loader:
			var chunk:Dictionary=loader.chunk(Vector2i.ZERO)
			stats="%d  ·  %d  ·  %d"%[chunk.lots.size(),chunk.flora.size(),chunk.tiles.size()]
		_label(_row(content),label+"     "+stats)

func _grade()->void:
	_heading("FILM LOOKS")
	var looks:=_row(content)
	for i in 3:
		_button(looks,["Daylight","Amber","Midnight"][i],_look.bind(i))
	_heading("HDR TONE MAPPING")
	_select("Curve","tonemap_mode",["Linear","Reinhard","Filmic","ACES"])
	_slider("Exposure","tonemap_exposure")
	_slider("White point","tonemap_white",0.1)
	_heading("COLOR GRADE")
	_slider("Contrast","adjustment_contrast",0.005)
	_slider("Brightness","adjustment_brightness")
	_slider("Saturation","adjustment_saturation")
	_heading("HIGHLIGHTS")
	_toggle("Glow","glow_enabled")
	_slider("Intensity","glow_intensity")
	_slider("Bloom","glow_bloom")
	_slider("Glow strength","glow_strength")
	_slider("HDR scale","glow_hdr_scale")
	_slider("HDR threshold","glow_hdr_threshold",0.05)

# Change only the grade and light mix, preserving clock, weather and GPU budget.
func _look(index:int)->void:
	var keys:=["tonemap_exposure","adjustment_contrast","adjustment_saturation","warmth","halo","windows","stars","fill"]
	var looks:=[[0.97,1.04,1.03,0.0,0.85,1.0,1.0,1.0],
		[1.04,1.08,1.08,0.62,1.38,1.25,1.0,0.93],
		[1.1,1.09,0.95,-0.38,0.68,1.65,1.85,1.12]]
	for i in keys.size(): values[keys[i]]=looks[index][i]
	dirty=true
	_page(1)
	tabs[1].grab_focus()

func _surface()->void:
	_heading("BRICK SHADERS")
	_slider("ABS gloss","gloss")
	_slider("Stud detail","studs")
	_slider("Window glow","windows")
	_heading("LIGHTING")
	_slider("Sun strength","sun")
	_slider("Sky fill","fill")
	_toggle("Cast shadows","shadow")
	_slider("Reach (m)","distance",1)
	_slider("Softness","softness",0.05)
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		_heading("CONTACT & REFLECTIONS")
		_toggle("Ambient occlusion","ssao_enabled")
		_slider("AO intensity","ssao_intensity")
		_slider("AO radius","ssao_radius")
		_toggle("Screen-space reflections","ssr_enabled")
	else:
		_label(content,"AO and reflections require Forward+.",MUTED)

func _quality()->void:
	_heading("BASE PRESET")
	var buttons:=_row(content)
	for i in 3:
		var b:=_button(buttons,["Low","Balanced","High"][i],_preset.bind(i))
		if i==values.quality: b.modulate=ACCENT
	_heading("3D RENDERING")
	_slider("Resolution scale","scale",0.05)
	_select("MSAA","msaa",["Off","2×","4×","8×"])
	if RenderingServer.get_current_rendering_method()!="gl_compatibility":
		_toggle("FXAA","fxaa")
	_slider("Stud range (m)","near",1)
	_heading("CAMERA")
	_slider("On foot FOV","fov",1)
	_slider("Chase FOV","chase",1)
	_heading("RENDERER")
	_label(content,RenderingServer.get_current_rendering_method().capitalize())
	_label(content,"Change renderer in Settings and restart.",MUTED)
	_label(content,"Lower resolution scale first to improve FPS.",MUTED)

func _row(parent:Control)->HBoxContainer:
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",8)
	parent.add_child(row)
	return row

func _label(parent:Control,caption:String,tint:=Color.WHITE,size:=18)->Label:
	var label:=Label.new()
	label.text=caption
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",size)
	label.modulate=tint
	parent.add_child(label)
	return label

func _heading(caption:String)->void:
	_label(content,caption,ACCENT,16).custom_minimum_size.y=34

func _button(parent:Control,caption:String,action:Callable)->Button:
	var button:=Button.new()
	button.text=caption
	button.custom_minimum_size.y=44
	button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _select(caption:String,key:String,labels:Array)->void:
	var row:=_row(content)
	_label(row,caption).custom_minimum_size.x=168
	var drop:=OptionButton.new()
	drop.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	drop.custom_minimum_size.y=42
	for item:String in labels: drop.add_item(item)
	drop.select(values[key])
	drop.item_selected.connect(func(id:int)->void: _change(key,id))
	row.add_child(drop)

func _toggle(caption:String,key:String)->void:
	var box:=CheckButton.new()
	box.text=caption
	box.custom_minimum_size.y=40
	box.button_pressed=values[key]
	box.toggled.connect(func(on:bool)->void: _change(key,on))
	content.add_child(box)

func _slider(caption:String,key:String,step:=0.01,initial:=0.0,low:=0.0,high:=0.0)->HSlider:
	var row:=_row(content)
	_label(row,caption).custom_minimum_size.x=168
	var slider:=HSlider.new()
	slider.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size.y=36
	slider.scrollable=false
	slider.min_value=low if key=="time" else Profile.RANGES[key][0]
	slider.max_value=high if key=="time" else Profile.RANGES[key][1]
	slider.step=step
	slider.value=initial if key=="time" else values[key]
	row.add_child(slider)
	var number:=_label(row,"",ACCENT)
	number.custom_minimum_size.x=74
	number.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var update:=func(v:float)->void:
		number.text="%02d:%02d"%[floori(v/60),int(v)%60] if key=="time" else ("%d"%v if step>=1 else "%.3f"%v)
	update.call(slider.value)
	slider.value_changed.connect(func(v:float)->void:
		update.call(v)
		if key=="time": game.climate.time=v/1440.0
		else: values[key]=v
		dirty=true)
	return slider

func _change(key:String,value:Variant)->void:
	values[key]=value
	dirty=true

func _time(value:float)->void:
	clock.value=value*1440.0

func _weather(value:int)->void:
	game.climate.set_weather(value)
	dirty=true
	_page(0)
	tabs[0].grab_focus()

func _preset(index:int)->void:
	Profile.apply(game,values)
	game.apply_preset(index)
	values=Profile.read(game)
	values.scale=[0.75,1.0,1.0][index]
	dirty=true
	_page(tab)
	tabs[tab].grab_focus()

func _reset()->void:
	values=game.get_meta("studio_defaults",original).duplicate()
	dirty=true
	_page(tab)
	tabs[tab].grab_focus()

func _preview()->void:
	dirty=false
	Profile.apply(game,values)
	game.climate.step(0.0,game.player.position,game.sun,game.sky_env,game.skyline,game.port)
	if is_instance_valid(game.city):
		game.city.step(0.0,game.skyline.position,game.climate.night,game.port.lamps)

func _repair()->void:
	game._repair_block()
	_close()

func _process(dt:float)->void:
	if dirty: _preview()
	refresh-=dt
	if refresh>0.0: return
	refresh=0.25
	metrics.text="%d FPS   ·   %d draws   ·   %.1f static MB"%[Engine.get_frames_per_second(),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.MEMORY_STATIC)/1e6]

func _input(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_F10: _close()
		elif event.keycode==KEY_ESCAPE: _cancel()
		else: return
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER:
				_page(tab+(1 if event.button_index==JOY_BUTTON_RIGHT_SHOULDER else -1))
				tabs[tab].grab_focus()
			JOY_BUTTON_B: _cancel()
			JOY_BUTTON_START: _close()
			_: return
	else: return
	get_viewport().set_input_as_handled()

func _cancel()->void:
	values=original
	game.climate.time=old_time
	if game.climate.weather!=old_weather: game.climate.set_weather(old_weather)
	_preview()
	queue_free()

func _close()->void:
	if dirty: _preview()
	if Profile.save(values)!=OK:
		status.text="Could not save settings. Revert to exit."
		return
	queue_free()

func _exit_tree()->void:
	game.hud.visible=hud_visible
	game.builder.preview.visible=ghost_visible
	game.climate.rain.process_mode=rain_mode
	get_tree().paused=false
	Input.mouse_mode=prior_mouse
