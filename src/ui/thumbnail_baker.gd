extends Node

const Models := preload("res://src/assets/bricks/brick_meshes.gd")
const Palette := preload("res://src/world/palette.gd")
const SIZE := 96
signal thumbnail_ready(part_id: int, color_id: int, texture: Texture2D)
var _cache: Dictionary = {}
var _swatches:Dictionary = {}
var _pending: Array[Vector2i] = []
var _view := SubViewport.new()
var _camera := Camera3D.new()
var _model := MeshInstance3D.new()
var _active := Vector2i.ZERO
var _headless := DisplayServer.get_name()=="headless"

func _ready() -> void:
	_view.size = Vector2i(SIZE,SIZE)
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_view.msaa_3d = Viewport.MSAA_2X
	add_child(_view)
	_view.add_child(_camera)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.56
	_camera.environment = env
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-47,-38,0)
	key.light_energy = 1.53
	_view.add_child(key)
	_view.add_child(_model)
	set_process(not _headless and not _pending.is_empty())

func request(id: int, color: int) -> Texture2D:
	var key := Vector2i(id,color)
	if _cache.has(key):
		return _cache[key]
	var texture := ImageTexture.create_from_image(_placeholder(color))
	_cache[key] = texture
	if not _headless:
		_pending.append(key)
		set_process(true)
	return texture

# Unseen inventory rows share a single inexpensive swatch per tint.
func swatch(color:int)->Texture2D:
	if not _swatches.has(color):
		_swatches[color]=ImageTexture.create_from_image(_placeholder(color))
	return _swatches[color]

func _placeholder(color:int)->Image:
	var image := Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	var tint: Color = Palette.COLORS[color]
	image.fill_rect(Rect2i(16,35,64,35),tint.darkened(0.26))
	image.fill_rect(Rect2i(16,29,64,29),tint)
	for x: int in [24,55]:
		image.fill_rect(Rect2i(x,20,17,10),tint.lightened(0.18))
	return image

func _process(_delta: float) -> void:
	if _active!=Vector2i.ZERO or _pending.is_empty():
		return
	_active = _pending.pop_front()
	var shape := Models.mesh(_active.x)
	_model.mesh = shape
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Palette.COLORS[_active.y]
	mat.roughness = 0.28
	_model.material_override = mat
	var bounds := shape.get_aabb()
	_model.position = -bounds.get_center()
	_camera.position = Vector3(12,10,17)
	_camera.look_at(Vector3.ZERO)
	var projected := Transform3D(_camera.basis.inverse(),Vector3.ZERO)*bounds
	_camera.size = maxf(projected.size.x,projected.size.y)*1.13
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	RenderingServer.frame_post_draw.connect(_capture,CONNECT_ONE_SHOT)

func _capture() -> void:
	var image := _view.get_texture().get_image()
	var texture: ImageTexture = _cache[_active]
	if image and not image.is_empty():
		image.convert(Image.FORMAT_RGBA8)
		texture.update(image)
	var key := _active
	_active = Vector2i.ZERO
	set_process(not _pending.is_empty())
	thumbnail_ready.emit(key.x,key.y,texture)
