class_name BlueprintCache
extends RefCounted

const UNIT:=AABB(-Vector3.ONE*0.5,Vector3.ONE)
var chunks:Dictionary={}

# Only remove hidden surfaces inside the same breakable cell. A neighboring
# structure can disappear independently, revealing a formerly buried wall.
static func compact(p:RefCounted)->void:
	for key:String in p.batches:
		var data:Array=p.batches[key]
		var records:Array=p.tags[key]
		var seen:Dictionary={}
		var outer:Dictionary={}
		var write:=0
		var boxes:=key in ["brick","stone","brick@cube","stone@cube"]
		for j in records.size():
			var t:Transform3D=data[2*j]
			var id:String=records[j][0]
			if seen.has(t): continue
			seen[t]=true
			if boxes and t.basis.x.y==0 and t.basis.x.z==0 and t.basis.y.x==0 and t.basis.y.z==0 and t.basis.z.x==0 and t.basis.z.y==0:
				var bounds:=t*UNIT
				if outer.has(id):
					var other:AABB=outer[id]
					if other.encloses(bounds): continue
					if bounds.get_volume()>other.get_volume(): outer[id]=bounds
				else: outer[id]=bounds
			data[2*write]=t
			data[2*write+1]=data[2*j+1]
			records[write]=records[j]
			write+=1
		data.resize(2*write)
		records.resize(write)

func index_parcel(p:RefCounted)->void:
	var chunk:Dictionary={"opaque":[],"glass":[],"bins":{}}
	for key:String in p.batches:
		var layer:="glass" if key.get_slice("@",0)=="glass" else "opaque"
		var tags:Array=p.tags[key]
		for j in tags.size():
			var t:Transform3D=p.batches[key][2*j]
			var bounds:=(t*UNIT).grow(0.01)
			var node:String=tags[j][0]
			var entry:={"brick":[key,j],"bay":node.get_slice("/",1),"structural_node":node,"bounds":bounds,"layer":layer}
			chunk[layer].append(entry)
			for x in range(floori(bounds.position.x/8),floori(bounds.end.x/8)+1):
				for z in range(floori(bounds.position.z/8),floori(bounds.end.z/8)+1):
					var bin:=Vector2i(x,z)
					if not chunk.bins.has(bin): chunk.bins[bin]=[]
					chunk.bins[bin].append(entry)
	chunks[p.index]=chunk

func lookup(chunk_id:Vector2i,ray_hit:Vector3)->Dictionary:
	if not chunks.has(chunk_id): return {}
	var bin:=Vector2i(floori(ray_hit.x/8),floori(ray_hit.z/8))
	var result:Dictionary={}
	var volume:=INF
	for entry:Dictionary in chunks[chunk_id].bins.get(bin,[]):
		var bounds:AABB=entry.bounds
		if bounds.has_point(ray_hit) and bounds.get_volume()<volume:
			result=entry
			volume=bounds.get_volume()
	return result
