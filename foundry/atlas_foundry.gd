class_name AtlasFoundry
extends RefCounted

static var cache:Dictionary={}

# All GPU uploads run on the main thread once. Packed maps use linear data.
static func bake()->Dictionary:
	if not cache.is_empty(): return cache
	var finish:=Image.create(64,64,false,Image.FORMAT_RGBA8)
	var rooms:=Image.create(128,128,false,Image.FORMAT_RGB8)
	var road:=Image.create(128,128,false,Image.FORMAT_RGB8)
	var facade:=Image.create(128,128,false,Image.FORMAT_RGB8)
	for y in 128:
		for x in 128:
			var u:float=(x%64+0.5)/64.0
			var v:float=(y%64+0.5)/64.0
			var a:=absf(u-0.5)
			var b:=absf(v-0.5)
			var tile:=(x>>6)+(y>>6)*2
			if tile==0:
				var du:=smoothstep(0.44,0.5,a)*signf(u-0.5)
				var dv:=smoothstep(0.44,0.5,b)*signf(v-0.5)
				finish.set_pixel(x,y,Color(0.5+0.28*du,0.5+0.28*dv,0.26+0.055*maxf(absf(du),absf(dv)),1))
			var light:=1.0-0.4*maxf(a,b)
			if v<0.24 and absf(u-(0.22+tile*0.17))<0.13: light=0.25
			if v>0.72 and a<0.26: light=1.0
			if tile==2 and y%8<2: light*=0.59
			if tile==1 and x%18<3: light*=0.37
			if tile==3 and v<0.45 and u<0.7: light*=0.4
			rooms.set_pixel(x,y,Color(light,light,light))
			var mask:=0.0
			match tile:
				0: mask=1.0 if a<0.06 and b<0.34 else 0
				1: mask=1.0 if x%16<8 and b<0.42 else 0
				2: mask=1.0 if b>0.38 else 0
				3: mask=1.0 if Vector2(x%16-8,y%16-8).length()<4 else 0
			road.set_pixel(x,y,Color(mask,mask,mask))
			var pane:=1.0-smoothstep(0.35,0.37,maxf(a,b+0.04))
			facade.set_pixel(x,y,Color(pane,pane*light,1.0-smoothstep(0.42,0.46,b)))
	for pair:Array in [["abs",finish],["rooms",rooms],["roads",road],["facade",facade]]:
		var img:Image=pair[1]
		img.generate_mipmaps()
		cache[pair[0]]=ImageTexture.create_from_image(img)
	return cache

static func bind_city(materials:Dictionary)->void:
	var maps:=bake()
	materials.brick.set_shader_parameter("finish_map",maps.abs)
	materials.brick.set_shader_parameter("road_map",maps.roads)
	materials.facade.set_shader_parameter("room_map",maps.rooms)
	materials.facade.set_shader_parameter("facade_map",maps.facade)
