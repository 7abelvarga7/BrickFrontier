extends SceneTree
const P:=preload("res://world/bricksburg_plan.gd")
const S:=preload("res://foundry/socket_system.gd")
const Rig:=preload("res://foundry/day_night_rig.gd")
const Atlas:=preload("res://foundry/atlas_foundry.gd")
const Parcel:=preload("res://src/world/parcel.gd")
const Orbit:=preload("res://src/core/day_night.gd")

func _initialize()->void:
	var env:=Environment.new()
	Rig.configure(env)
	assert(env.fog_depth_begin>220 and env.tonemap_mode==Environment.TONE_MAPPER_ACES)
	var maps:=Atlas.bake()
	assert(maps.size()==4 and maps.rooms==Atlas.bake().rooms)
	for id:String in ["bricksburg","cape_space","pirate_cove","old_west","middle_zealand"]:
		var pack:Resource=load("res://data/themes/"+id+"_theme.tres")
		assert(pack.complete() and pack.id==id)
	var local:=Transform3D(Basis(Vector3.UP,PI/2),Vector3.RIGHT)
	var slot:=S.socket(S.Kind.SIGN_SLOT,local,Vector3.ONE)
	assert(S.fits(slot,S.Kind.SIGN_SLOT,Vector3.ONE))
	assert(not S.fits(slot,S.Kind.ROOF_SLOT,Vector3.ONE))
	assert(S.snap(local,slot.local,local).is_equal_approx(local))
	assert(P.sample_height(1200,0)==-12 and P.sample_height(840,-540)==62)
	var tower:=Parcel.new(Vector2i(7,7),0)
	tower.build()
	var peak:=0.0
	for batch:Array in tower.batches.values():
		for n in range(0,batch.size(),2):
			var t:Transform3D=batch[n]
			peak=maxf(peak,t.origin.y+t.basis.y.length()*0.5)
	assert(Orbit.ORBIT>=2.5*(13.2+peak))
	var counts:Dictionary={}
	for i in 15:
		for j in 14:
			var item:=P.parcel(Vector2i(i,j))
			counts[item.use]=counts.get(item.use,0)+1
			for n:Vector2i in item.neighbors:
				assert(P.parcel(n).variant!=item.variant)
	assert(counts.fountain==1 and counts.market==1 and counts.river==14)
	assert(P.civic_area()>=756000 and P.civic_area()<=907200)
	print(counts, " ",P.civic_area()," ",P.civic_area()/3024000.0)
	var types:Dictionary={}
	for x in range(60,1860,3):
		for z in range(-840,840,3):
			var t:=P.classify(x,z)
			types[t]=types.get(t,0)+1
	assert(types.size()==11 and not types.has(""))
	print(types, " F7 ",P.sample_height(906,7))
	quit()
