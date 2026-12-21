extends RefCounted

# A profile emits local boxes. Workers consume pure values, while inventory
# and player builds feed the same recipe directly to the cached mesh baker.
enum { CORNICE, DENTIL, PILASTER, QUOIN, SHUTTER, FANLIGHT, BALCONY, CANOPY,
	REEDS, FERN, DAISY, POPPY, FUNGUS, SHALE, QUARTZ, SUCCULENT,
	INTAKE, TREAD, RADIATOR, BUMPER, SKYLIGHT, HEAT_SINK, TOOL_RACK, CRATE_LID }

static func emit(id:int, dims:Vector3, c:Color, lod:int, box:Callable)->void:
	var d:=dims-Vector3.ONE*0.024
	var dark:=c.darkened(0.42)
	var light:=c.lightened(0.19)
	if lod==2:
		box.call(Vector3.ZERO,d,c)
		return
	var count:=int(dims.x)
	var depth:=int(dims.z)
	match id:
		CORNICE,DENTIL:
			box.call(Vector3.DOWN*d.y*0.13,d*Vector3(1,0.74,0.65),dark)
			box.call(Vector3.UP*d.y*0.37,d*Vector3(1,0.26,1),c)
			if id==CORNICE:
				box.call(Vector3.UP*d.y*0.14,d*Vector3(0.99,0.2,0.87),light)
			else:
				for i in count*2:
					box.call(Vector3(i*0.5+0.25-count*0.5,0,0),Vector3(0.31,d.y*0.48,d.z*0.97),c)
		PILASTER,QUOIN:
			for side:int in [-1,1]:
				box.call(Vector3.UP*d.y*side*0.43,d*Vector3(1,0.14,1),light)
			box.call(Vector3.ZERO,d*Vector3(0.85,0.72,0.75),dark)
			if id==PILASTER:
				for i in count*3:
					box.call(Vector3((i+0.5)/3.0-count*0.5,0,0),Vector3(0.21,d.y*0.71,d.z*0.87),c)
			else:
				for i in 4:
					box.call(Vector3((i%2-0.5)*d.x*0.12,(i-1.5)*d.y*0.18,0),d*Vector3(0.88,0.167,0.96),c)
		SHUTTER,FANLIGHT,RADIATOR,INTAKE,HEAT_SINK,TOOL_RACK:
			box.call(Vector3.ZERO,d*Vector3(0.97,0.94,0.52),Color("83b9cc") if id==FANLIGHT else dark)
			for side:int in [-1,1]:
				box.call(Vector3.UP*d.y*side*0.44,d*Vector3(1,0.12,1),c)
			if id in [SHUTTER,INTAKE]:
				var rows:=6 if id==SHUTTER else 3
				for i in rows:
					box.call(Vector3.UP*d.y*0.73*((i+0.5)/rows-0.5),d*Vector3(0.96,0.45/rows,0.86),light)
			else:
				var bars:=count*(5 if id==RADIATOR else 2 if id==FANLIGHT else 3)
				for i in bars:
					var height:=0.75 if id!=TOOL_RACK else 0.3+(i%3)*0.17
					box.call(Vector3((i+0.5)*d.x/bars-d.x/2,0,0),d*Vector3(0.46/bars,height,0.94),light if id!=TOOL_RACK else Color("94a8b8"))
					if id==TOOL_RACK:
						box.call(Vector3((i+0.5)*d.x/bars-d.x/2,height*d.y*0.5,0),d*Vector3(0.79/bars,0.09,0.97),c)
		BALCONY:
			box.call(Vector3.DOWN*d.y*0.41,d*Vector3(1,0.18,1),dark)
			for side:int in [-1,1]:
				box.call(Vector3(0,d.y*0.43,side*d.z*0.41),d*Vector3(1,0.14,0.18),light)
				for i in count*2:
					box.call(Vector3((i+0.5)*0.5-count*0.5,0,side*d.z*0.41),Vector3(0.13,d.y*0.74,0.13),c)
		CANOPY:
			for i in count*2:
				for j in 3:
					box.call(Vector3(i*0.5+0.25-count*0.5,(1-j)*d.y*0.3,(j-1)*d.z/3),Vector3(0.48,d.y*0.4,d.z/3),c if i%2 else Color("ffedcb"))
		REEDS,FERN,DAISY,POPPY,FUNGUS,SHALE,QUARTZ,SUCCULENT:
			for x in count:
				for z in depth:
					_sprig(id,Vector3(x+0.5-count*0.5,0,z+0.5-depth*0.5),c,box,lod)
		TREAD,SKYLIGHT,CRATE_LID:
			box.call(Vector3.DOWN*d.y*0.2,d*Vector3(1,0.6,1),Color("77adc7") if id==SKYLIGHT else dark)
			for side:int in [-1,1]:
				box.call(Vector3(side*d.x*0.44,d.y*0.3,0),d*Vector3(0.12,0.4,1),c)
			var steps:=depth*3 if id==TREAD else depth+1
			for i in steps:
				box.call(Vector3(0,d.y*0.3,(i+0.5)*d.z/steps-d.z/2),d*Vector3(0.76,0.4,(0.22 if id==SKYLIGHT else 0.65)/steps),light)
		BUMPER:
			box.call(Vector3.ZERO,d*Vector3(1,0.8,0.72),c)
			for side:int in [-1,1]:
				box.call(Vector3.RIGHT*side*d.x*0.33,d*Vector3(0.19,1,1),dark)
				box.call(Vector3.BACK*side*d.z*0.41,d*Vector3(0.43,0.32,0.11),light)

static func _sprig(id:int, p:Vector3, c:Color, box:Callable, lod:int)->void:
	var green:=Color("387439")
	var dark:=c.darkened(0.22)
	match id:
		DAISY,POPPY,FUNGUS:
			box.call(p+Vector3.DOWN*0.14,Vector3(0.19,0.9,0.19),Color("f7debd") if id==FUNGUS else green)
			box.call(p+Vector3.UP*0.35,Vector3(0.94,0.21,0.45 if id==DAISY else 0.88),c)
			if id==DAISY: box.call(p+Vector3.UP*0.36,Vector3(0.45,0.22,0.94),c)
			box.call(p+Vector3.UP*0.515,Vector3(0.64,0.14,0.64) if id==FUNGUS else Vector3(0.33,0.14,0.33),dark if id==FUNGUS else Color("ffb833"))
			if lod==0 and id==POPPY:
				for side:int in [-1,1]:
					box.call(p+Vector3(0.37*side,0.48,0),Vector3(0.14,0.17,0.72),dark)
		SHALE:
			for i in 3:
				box.call(p+Vector3((i%2-0.5)*0.1,(i-1)*0.394,0),Vector3(0.85,0.385,0.97-i*0.09),dark if i==1 else c)
		_:
			box.call(p+Vector3.DOWN*0.49,Vector3(0.96,0.2,0.96),dark)
			box.call(p+Vector3.UP*0.1,Vector3(0.25,0.98,0.25),c)
			for side:int in [-1,1]:
				if id in [FERN,SUCCULENT]:
					for i in (3 if id==FERN else 1):
						box.call(p+Vector3(side*0.27,i*0.24-0.23,0),Vector3(0.42,0.14 if id==FERN else 0.43,0.84-i*0.18),c.lightened(i*0.08))
					if id==SUCCULENT:
						box.call(p+Vector3.BACK*side*0.27,Vector3(0.24,0.74,0.4),c)
				else:
					var h:=0.68+side*0.14
					box.call(p+Vector3(side*0.31,h/2-0.39,side*0.24),Vector3(0.23,h,0.23),c)
					if id==QUARTZ: box.call(p+Vector3(side*0.31,h-0.34,side*0.24),Vector3(0.14,0.1,0.14),c.lightened(0.4))
