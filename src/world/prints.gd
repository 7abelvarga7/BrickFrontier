extends RefCounted
# Small raster decals with a five-column display alphabet, independent of OS fonts.
const LETTERS := {
	"A":[14,17,17,31,17,17,17], "E":[31,16,16,30,16,16,31], "I":[31,4,4,4,4,4,31],
	"L":[16,16,16,16,16,16,31], "P":[30,17,17,30,16,16,16], "R":[30,17,17,30,20,18,17],
	"S":[15,16,16,14,1,1,30], "U":[17,17,17,17,17,17,14], "Y":[17,17,10,4,4,4,4]
}

static func texture(kind: String) -> ImageTexture:
	var img := Image.create(256,128,false,Image.FORMAT_RGBA8)
	img.fill(Color("101e39"))
	if kind in ["REPAIRS","SUPPLY"]:
		var x := 128 - kind.length()*16
		for c in kind:
			for y in 7:
				for bit in 5:
					if LETTERS[c][y] & (16 >> bit):
						img.fill_rect(Rect2i(x+bit*5+7-y,29+y*10,6,10),Color.WHITE)
			x += 32
	elif kind in ["pad","flag"]:
		img.fill(Color.TRANSPARENT if kind == "pad" else Color("ff5214"))
		for y in 128:
			for x in 256:
				var p := Vector2(x*0.5-64,y-64)
				var r := p.length()
				if r > 63.0:
					continue
				var col := Color("134bda") if kind == "pad" else Color("ff5214")
				var q := p.rotated(0.36)
				var ring := Vector2(q.x, q.y*3.3).length()
				if r < 30:
					col = Color("ff7018") if kind == "pad" else Color("ffcd16")
				if (ring > 46 and ring < 54 and (q.y > 0 or r >= 30)) or (r > 59 and kind == "pad"):
					col = Color.WHITE
				for star: Vector2 in [Vector2(-27,-31),Vector2(36,23),Vector2(-43,13)]:
					var d := (p-star).abs()
					if d.x+d.y < 4:
						col = Color.WHITE
				img.set_pixel(x,y,col)
	elif kind == "face" or kind == "bot":
		var eye := Color("0afaff") if kind == "bot" else Color("241731")
		if kind == "face":
			img.fill(Color("ffbd25"))
			for x in range(92,165):
				img.fill_rect(Rect2i(x,94-int(pow((x-128)/11.0,2)),3,6),eye)
		for x: int in [72,159]:
			img.fill_rect(Rect2i(x,35,25,38),eye)
			img.fill_rect(Rect2i(x+3,38,7,9),Color.WHITE)
	elif kind == "hazard" or kind == "lane":
		for x in 256:
			for y in 128:
				if ((x+y if kind=="hazard" else x) % 96)<52:
					img.set_pixel(x,y,Color("ffbc18"))
	else:
		for i in 6:
			img.fill_rect(Rect2i(20,14+i*17,190-i%3*40,5),Color("13e6ff") if i%3 else Color("ffc627"))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func add(parent: Node3D, kind: String, pos: Vector3, size: Vector2, rot := Vector3.ZERO) -> MeshInstance3D:
	var surface := QuadMesh.new()
	surface.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = texture(kind)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if kind == "pad":
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	if kind in ["bot","screen","REPAIRS","SUPPLY"]:
		mat.emission_enabled = true
		mat.emission_texture = mat.albedo_texture
		mat.emission = Color.WHITE
		mat.emission_energy_multiplier = 0.65
	var plane := MeshInstance3D.new()
	plane.mesh = surface
	plane.material_override = mat
	plane.position = pos
	plane.rotation = rot
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(plane)
	return plane
