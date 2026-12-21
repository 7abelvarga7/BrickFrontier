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
			# One sample for rear-wall luminance, luminous prop and partition.
			# Room UVs are projected from the bottom up on both axes.
			var lamp:=0.0
			var screen:=0.0
			match tile:
				0: # Pendant over a desk
					if v>0.67 and a<0.014:light*=0.28
					if v>0.59 and v<0.68 and a<0.13-(v-0.59):lamp=1.0
					if v<0.37 and a<0.28:screen=1.0
				1: # Bookcase and reading lamp
					if u<0.46 and v<0.74 and (y%8<2 or x%7==1):screen=1.0
					if absf(u-0.68)<0.014 and v<0.54:screen=1.0
					if v>0.51 and v<0.64 and absf(u-0.68)<0.1:lamp=1.0
				2: # Office with paired overhead strips
					if absf(v-0.71)<0.03 and absf(a-0.17)<0.115:lamp=1.0
					if v<0.48 and absf(a-0.17)<0.12:screen=1.0
				3: # Plant silhouette and window blind
					if v>0.68:screen=0.85
					if Vector2((u-0.68)*1.6,v-0.47).length()<0.145:screen=1.0
					if v<0.47 and absf(u-0.68)<0.048:screen=1.0
					if v>0.46 and v<0.58 and absf(u-0.32)<0.09:lamp=1.0
			light*=1.0-0.73*screen
			rooms.set_pixel(x,y,Color(light,lamp,screen))
			var mask:=0.0
			match tile:
				0: mask=1.0 if a<0.06 and b<0.34 else 0
				1: mask=1.0 if x%16<8 and b<0.42 else 0
				2: mask=1.0 if b>0.38 else 0
				3: mask=1.0 if Vector2(x%16-8,y%16-8).length()<4 else 0
			# Periodic basins, independent of the tactile paving in red.
			var ax:=TAU*x/128.0
			var ay:=TAU*y/128.0
			var basin:=0.5+0.21*sin(ax*2+cos(ay*3))+0.17*cos(ay*2+sin(ax*3))
			basin+=0.09*sin(5*ax+3*ay)+0.04*cos(9*ay-7*ax)
			road.set_pixel(x,y,Color(mask,basin,0.0))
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
