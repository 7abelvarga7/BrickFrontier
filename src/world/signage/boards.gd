extends RefCounted

# Seven scan lines per glyph, independent of OS fonts and locale.
const ABC := {
"0":[14,17,19,21,25,17,14],"1":[4,12,4,4,4,4,14],"2":[14,17,1,2,4,8,31],
"3":[30,1,1,14,1,1,30],"4":[2,6,10,18,31,2,2],"5":[31,16,16,30,1,1,30],
"6":[14,16,16,30,17,17,14],"7":[31,1,2,4,8,8,8],"8":[14,17,17,14,17,17,14],
"9":[14,17,17,15,1,1,14],
"A":[14,17,17,31,17,17,17],"B":[30,17,17,30,17,17,30],"C":[15,16,16,16,16,16,15],
"D":[30,17,17,17,17,17,30],"E":[31,16,16,30,16,16,31],"F":[31,16,16,30,16,16,16],
"G":[15,16,16,23,17,17,15],"H":[17,17,17,31,17,17,17],"I":[31,4,4,4,4,4,31],
"J":[7,2,2,2,2,18,12],"K":[17,18,20,24,20,18,17],"L":[16,16,16,16,16,16,31],
"M":[17,27,21,21,17,17,17],"N":[17,25,25,21,19,19,17],"O":[14,17,17,17,17,17,14],
"P":[30,17,17,30,16,16,16],"Q":[14,17,17,17,21,18,13],"R":[30,17,17,30,20,18,17],
"S":[15,16,16,14,1,1,30],"T":[31,4,4,4,4,4,4],"U":[17,17,17,17,17,17,14],
"V":[17,17,17,17,17,10,4],"W":[17,17,17,21,21,21,10],"X":[17,17,10,4,10,17,17],
"Y":[17,17,10,4,4,4,4],"Z":[31,1,2,4,8,16,31],"?":[14,17,1,2,4,0,4],"+":[0,4,4,31,4,4,0],
}
const PAPER := "fff3d4"
const INK := "102244"
const THEMES := {
	"DAILY NEWS":["130e21","38203e","NIGHT LINE OPEN"],
	"BRIXCORP":["17498a","0b2048","THE SKY IS OURS"],
	"PANTS?":["e76630","a22441","HALF OFF TODAY"],
	"STAY IN LINE":["006e6a","09394d","ORDER IS BLISS"],
	"STUD FM":["761856","361c53","TURN IT UP"],
	"ONE CAR":["bf3038","6b1928","MILES OF STYLE"],
	"MEGA COFFEE":["117b60","183c39","WAKE THE BLOCK"]
}
static var cache:Dictionary={}

static func _text(img:Image,caption:String,x:int,y:int,n:int,tint:String) -> void:
	for c in caption:
		if ABC.has(c):
			for row in 7:
				for col in 5:
					if ABC[c][row] & (16>>col):
						img.fill_rect(Rect2i(x+n*col,y+n*row,n,n),Color(tint))
		x+=6*n

static func _disc(img:Image,x:int,y:int,r:int,tint:String) -> void:
	for row in range(-r,r+1):
		var span:=floori(sqrt(r*r-row*row))
		img.fill_rect(Rect2i(x-span,y+row,span*2+1,1),Color(tint))

static func _poster(title:String) -> ImageTexture:
	var img:=Image.create(384,208,false,Image.FORMAT_RGB8)
	var theme:Array=THEMES[title]
	img.fill(Color(theme[0]))
	for i in 208:
		img.fill_rect(Rect2i(16+(i>>1),i,128,1),Color(theme[1]))
	_disc(img,94,96,79,"ffbf34")
	_disc(img,94,96,67,PAPER)
	match title:
		"MEGA COFFEE":
			_disc(img,128,104,23,INK)
			_disc(img,128,104,13,PAPER)
			img.fill_rect(Rect2i(51,76,68,61),Color(INK))
			img.fill_rect(Rect2i(46,136,87,7),Color(INK))
			for j in 3:
				img.fill_rect(Rect2i(64+j*19,49,7,18),Color(theme[0]))
			_disc(img,85,106,16,"f99429")
		"ONE CAR":
			img.fill_rect(Rect2i(59,67,66,34),Color(INK))
			img.fill_rect(Rect2i(66,74,51,24),Color("68c6df"))
			img.fill_rect(Rect2i(36,96,116,26),Color(theme[0]))
			for x:int in [63,125]:
				_disc(img,x,122,15,INK)
				_disc(img,x,122,6,PAPER)
		"PANTS?":
			img.fill_rect(Rect2i(53,53,82,42),Color(INK))
			for x:int in [53,100]:
				img.fill_rect(Rect2i(x,92,35,48),Color(INK))
				img.fill_rect(Rect2i(x,137,35,10),Color("508fb7"))
			img.fill_rect(Rect2i(87,58,14,8),Color("ffbf34"))
		"STUD FM":
			for x:int in [63,108]:
				_disc(img,x,121,15,INK)
				img.fill_rect(Rect2i(x+6,63,9,59),Color(INK))
			img.fill_rect(Rect2i(69,60,54,14),Color(INK))
		"STAY IN LINE":
			for x:int in [53,94,135]:
				_disc(img,x,84,12,INK)
				img.fill_rect(Rect2i(x-13,101,26,27),Color(INK))
		_:
			for i in 3:
				img.fill_rect(Rect2i(52+30*i,49+23*absi(i-1),24,88-23*absi(i-1)),Color(INK))
	img.fill_rect(Rect2i(0,177,384,31),Color(theme[1]))
	var words:=title.replace("IN LINE","IN_LINE").split(" ")
	for i in words.size():
		var line:=words[i].replace("_"," ")
		var scale:=mini(7,floori(190.0/(6*line.length())))
		var y:=(88-4*scale) if words.size()==1 else 40+i*59
		_text(img,line,188,y+3,scale,INK)
		_text(img,line,186,y,scale,PAPER)
	_text(img,theme[2],190,185,2,"ffce57")
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func panel(origin:Vector3,s:Array,lod:int) -> Array:
	var title:String=s[1]
	var led:=title.begins_with("DAILY NEWS")
	if not led and (s[2]<20 or not THEMES.has(title)): return []
	if not cache.has(title):
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://src/world/signage/canvas.gdshader")
		if led:
			var line:=title+"    +    "
			var img:=Image.create(line.length()*24,44,false,Image.FORMAT_RGB8)
			img.fill(Color(THEMES["DAILY NEWS"][0]))
			_text(img,line,0,8,4,"ff4a19")
			img.generate_mipmaps()
			mat.set_shader_parameter("art",ImageTexture.create_from_image(img))
			mat.set_shader_parameter("ticker",true)
		else:
			mat.set_shader_parameter("art",_poster(title))
		cache[title]=mat
	var face:=Basis(Vector3.UP,s[3])
	var pos:Vector3=origin+s[0]+face.z*(0.14 if lod==2 else 0.06)
	var size:=Vector3(s[2],3 if led else 13,1)
	return [cache[title],Transform3D(face*Basis.from_scale(size),pos)]
