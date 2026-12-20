class_name EdgeBuilder
extends RefCounted

# Keep the cross-section vertical on a slope. A transform maps a unit cube
# onto each span and can be passed directly to Parcel.slope.
static func segments(points:PackedVector3Array,width:float,height:float)->Array:
	var result:Array=[]
	if width<=0 or height<=0: return result
	for i in range(1,points.size()):
		var a:=points[i-1]
		var b:=points[i]
		var normal:=(b-a).cross(Vector3.UP).normalized()
		if normal.is_zero_approx(): continue
		var basis:=Basis(b-a,Vector3.UP*height,normal*width)
		result.append(Transform3D(basis,(a+b)*0.5+Vector3.UP*height/2))
	return result

static func build(p:RefCounted,points:PackedVector3Array,width:float,height:float,color:String,kind:String="stone")->void:
	for t:Transform3D in segments(points,width,height):
		p.tag("edge/%s"%t.origin,kind,true,true)
		p.nav.reserve("wall",t*AABB(-Vector3.ONE*0.5,Vector3.ONE))
		p.slope(t,color,kind)
	p.tag("","")
