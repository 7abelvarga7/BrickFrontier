extends SceneTree
const Crowd:=preload("res://src/npcs/crowd_system.gd")
const Audit:=preload("res://src/world/city_qa_audit.gd")
const Elevation:=preload("res://src/world/elevation_map.gd")

class Probe extends Crowd:
	var samples:=0
	func _put(id:int,p:Vector3,fwd:Vector3,seed_id:int,eye:Vector3) -> void:
		var before:=total
		super._put(id,p,fwd,seed_id,eye)
		if before==total: return
		samples+=1
		assert(p.is_finite() and p.distance_squared_to(eye)<=400.01*400.01)
		if id>=Crowd.READER: return
		var dx:=absf(fposmod(p.x,120)-60)
		var dz:=absf(fposmod(p.z+60,120)-60)
		assert(minf(dx,dz)>6.95)
		if minf(dx,dz)<8.0:
			assert(absf(p.y-13.58-Elevation.offset(p.x,p.z))<0.01)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var crowd:=Probe.new()
	root.add_child(crowd)
	for eye:Vector3 in [Vector3(906,18,7),Vector3(710,35,-590),Vector3(1200,18,125),Vector3(632,19,540)]:
		for j in 12:
			crowd.samples=0
			crowd.step(0.7,eye,float(j%2))
			assert(crowd.samples==crowd.total and crowd.total>=250 and crowd.total<=400)
			for kind in crowd.batches.size():
				var mm:=crowd.batches[kind]
				assert(mm.visible_instance_count==crowd.counts[kind])
		print(eye," ",Audit.sample(crowd))
	crowd.step(0.1,Vector3(-1000,50,0),0)
	assert(crowd.total==0)
	crowd.free()
	quit()
