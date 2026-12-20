extends SceneTree
const C:=preload("res://src/core/city_contract.gd")
const Parcel:=preload("res://src/world/parcel.gd")

func _initialize() -> void:
	var districts:Dictionary={}
	var peak:=0
	var boxes:=0
	var lights:=0
	for x in C.COUNT.x:
		for z in C.COUNT.y:
			var i:=Vector2i(x,z)
			districts[C.district(i)]=true
			for level in 3:
				var p:=Parcel.new(i,level)
				p.build()
				assert(not p.batches.is_empty())
				assert(level==0 or p.bounds.is_empty())
				if level==2: assert(p.batches.size()==1)
				for b in p.bounds: assert(b.has_volume() and b.is_finite())
				peak=maxi(peak,p.bounds.size())
				for data:Array in p.batches.values(): boxes+=data.size()>>1
				lights+=p.lights.size()
	assert(districts.size()==8 and lights>100 and C.SIZE.x*C.SIZE.y==3024000)
	print("210 blocks x 3 levels, ",boxes," boxes, peak near colliders ",peak,", sources ",lights)
	quit()
