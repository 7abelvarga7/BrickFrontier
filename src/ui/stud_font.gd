extends RefCounted

# One runtime atlas for the HUD, menu controls and world labels.
const Boards:=preload("res://src/world/signage/boards.gd")
const EXTRA:={
	" ":[0,0,0,0,0,0,0],".":[0,0,0,0,0,6,6],",":[0,0,0,0,6,6,4],
	":":[0,6,6,0,6,6,0],"!":[4,4,4,4,4,0,4],"%":[17,2,2,4,8,8,17],
	"(":[2,4,8,8,8,4,2],")":[8,4,2,2,2,4,8],"×":[0,17,10,4,10,17,0],
	"[":[14,8,8,8,8,8,14],"]":[14,2,2,2,2,2,14],"=":[0,0,31,0,31,0,0],
	"•":[0,0,14,14,14,0,0],"◆":[4,14,31,31,31,14,4],"—":[0,0,0,31,0,0,0],
	"<":[0,2,4,8,4,2,0],">":[0,8,4,2,4,8,0],"_":[0,0,0,0,0,0,31]}
static var face:FontFile

static func install()->void:
	if face!=null:return
	var rows:=Boards.ABC.duplicate()
	rows.merge(EXTRA)
	face=FontFile.new()
	face.fixed_size=48
	face.fixed_size_scale_mode=TextServer.FIXED_SIZE_SCALE_ENABLED
	face.fallbacks=[ThemeDB.fallback_font]
	face.set_cache_ascent(0,48,38)
	face.set_cache_descent(0,48,10)
	var atlas:=Image.create(512,512,false,Image.FORMAT_RGBA8)
	var slot:=0
	var size:=Vector2i(48,0)
	for ch:String in rows:
		var origin:=Vector2i(slot%16*32,slot/16*48)
		slot+=1
		for y in 7:
			for x in 5:
				if not (int(rows[ch][y]) & (16>>x)):continue
				var at:=origin+Vector2i(x*6,y*6)
				atlas.fill_rect(Rect2i(at,Vector2i(6,6)),Color("acb6c8"))
				atlas.fill_rect(Rect2i(at,Vector2i(5,5)),Color("e9eef8"))
				atlas.fill_rect(Rect2i(at+Vector2i(1,1),Vector2i(3,3)),Color.WHITE)
		for letter:String in [ch,ch.to_lower()]:
			var code:=letter.unicode_at(0)
			face.set_glyph_advance(0,48,code,Vector2(15 if ch==" " else 29,0))
			face.set_glyph_offset(0,size,code,Vector2(0,-35))
			face.set_glyph_size(0,size,code,Vector2(25,40))
			face.set_glyph_uv_rect(0,size,code,Rect2(origin,Vector2(30,42)))
			face.set_glyph_texture_idx(0,size,code,0)
	face.set_texture_image(0,size,0,atlas)
	ThemeDB.fallback_font=face
	var theme:=ThemeDB.get_default_theme()
	theme.default_font=face
	for type:String in theme.get_type_list():
		for key:String in theme.get_font_list(type):
			theme.set_font(key,type,face)
