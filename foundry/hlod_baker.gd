class_name HLODBaker
extends RefCounted

const INSET:=0.12

# A parcel owns exactly one representation. The middle distance keeps a
# silhouette and cornices, while the sector representation is a single batch.
static func shell(p:RefCounted,base:Vector3,size:Vector3,color:String)->bool:
	if p.lod==0: return false
	p.box(base+Vector3.UP*size.y*0.5,size-Vector3(2*INSET,0,2*INSET),color,"facade")
	return true

# Damaged buildings can no longer use a complete shell. Replace it with
# the surviving cells, stripping decoration and flattening into facade.
static func rebake(p:RefCounted,source:RefCounted,prefix:String,removed:Dictionary)->void:
	var data:Array=p.batches.get("facade",[])
	var tags:Array=p.tags.get("facade",[])
	for j in range(tags.size()-1,-1,-1):
		if String(tags[j][0]).begins_with(prefix+"/"):
			data.remove_at(2*j+1)
			data.remove_at(2*j)
			tags.remove_at(j)
	for key:String in source.batches:
		var records:Array=source.tags[key]
		for j in records.size():
			var tag:Array=records[j]
			if not String(tag[0]).begins_with(prefix+"/") or removed.has(tag[0]) or not tag[3]: continue
			var t:Transform3D=source.batches[key][2*j]
			var c:Color=source.batches[key][2*j+1]
			c.a=1.0
			data.append(t)
			data.append(c)
			tags.append(tag)
	p.batches["facade"]=data
	p.tags["facade"]=tags
