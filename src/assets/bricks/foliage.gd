extends RefCounted

const Kit := preload("res://src/world/kit.gd")

# Static port assemblies are batched in the existing kit.
static func pine(k: Kit, base: Vector3, height: float) -> void:
	var layers := maxi(3,roundi(height/1.2)-1)
	k.box(base+Vector3.UP*0.6,Vector3(1,1.19,1),Color("77432c"))
	for j in layers:
		var r := ceili((layers-j-1)*0.46)
		var center := base+Vector3.UP*(1.8+j*1.2)
		for z in range(-r,r+1):
			var reach := r-absi(z)
			var color := Color("10643d").lerp(Color("58ac53"),float(j)/layers)
			k.box(center+Vector3.BACK*z,Vector3(2*reach+0.98,1.19,0.98),color)
			for x in range(-reach,reach+1):
				if j==layers-1 or absi(x)+absi(z)==r:
					k.drum(center+Vector3(x,0.7,z),0.29,0.21,color,Vector3.ZERO,false,-1,8)

static func _add(items: Array[Dictionary], id: int, color: int, at: Vector3i) -> void:
	items.append({"uid":items.size()+1,"part_id":id,"color_id":color,"at":at,"rotation":0,"state":{}})

# The caller namespaces local UIDs by tree origin when joining a larger site.
static func tree(style: int, at: Vector3i, seed_value: int) -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	var h := 3+posmod(seed_value,2)
	for j in h:
		_add(items,5,20,at+Vector3i.UP*3*j)
	var crown := at+Vector3i.UP*3*h
	var widths: Array = [[2,2,1,1,0],[1,1,1,1,1,0],[1,2,2,1],[1,2,1,0]][posmod(style,4)]
	for j in widths.size():
		var r: int = widths[j]
		for z in range(-r,r+1):
			for x in range(-r,r+1):
				var ring := absi(x)+absi(z)
				if ring>r:
					continue
				var p := crown+Vector3i(2*x,3*j,2*z)
				var tint := 14 if j%2==0 else 12
				if style==2:
					tint = [21,22,9][posmod(seed_value+x+z+j,3)]
				_add(items,5,tint,p)
				if style==2 and ring==r and j==2:
					_add(items,39,22,p+Vector3i.UP*3)
				if style==3 and ring==2:
					for k in range(1,3+posmod(x+seed_value,2)):
						_add(items,1,5,p-Vector3i.UP*3*k)
	return items
