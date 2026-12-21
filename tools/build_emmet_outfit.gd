extends SceneTree

const AMBER:=Color("ff9028")
const INK:=Color("1a2332")
const SKIN:=Color("ffcf35")
const BLUE:=Color("28659a")
const TAPE:=Color("f7efb2")
const HAIR:=Color("5a3426")
const HIP:=11.2*0.084
const SHOULDER:=24.99*0.084
const NECK:=2.43
var surface:=SurfaceTool.new()
var failed:=false

func _initialize()->void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://Builder"))
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(Vector3(0,1.77,0),Vector3(1.37,1.23,0.82),AMBER,0.76)
	_box(Vector3(0,2.2,-0.419),Vector3(0.36,0.35,0.03),BLUE)
	for s:int in [-1,1]:
		_box(Vector3(0.353*s,1.79,-0.42),Vector3(0.12,1.15,0.026),TAPE,1.0,Vector3(0,0,s*0.13))
	for y:float in [1.32,1.53]:
		_box(Vector3(0,y,-0.44),Vector3(1.23,0.09,0.018),TAPE)
	_box(Vector3(0,1.77,-0.454),Vector3(0.035,1.21,0.016),INK)
	_box(Vector3(0.31,1.9,-0.454),Vector3(0.3,0.21,0.025),Color.WHITE)
	_box(Vector3(0.31,1.94,-0.471),Vector3(0.23,0.04,0.012),BLUE)
	_cylinder(Vector3(0,2.39,0),0.29,0.17,SKIN)
	_save("torso")
	_box(Vector3(0,1.061,0),Vector3(1.345,0.202,0.815),INK)
	_box(Vector3(0,0.845,0),Vector3(0.1,0.29,0.65),INK)
	_box(Vector3(0,1.065,-0.42),Vector3(0.28,0.14,0.06),Color.SILVER)
	_save("hips")
	_head()
	_oval(Vector3(0,3.34,0.035),Vector3(1.31,0.63,1.32),HAIR)
	_oval(Vector3(0,3.11,0.39),Vector3(1.19,0.87,0.63),HAIR)
	for s:int in [-1,1]:
		_oval(Vector3(s*0.53,3.13,0.04),Vector3(0.26,0.65,0.63),HAIR)
	for i in 4:
		_oval(Vector3(-0.355+i*0.215,3.34+i*0.038,-0.427+i*0.036),Vector3(0.49,0.36,0.54),HAIR.lightened(i*0.025),Vector3(-0.4,0.2,-0.39))
	_save("hair")
	for s:int in [-1,1]:
		var suffix:="_r" if s<0 else "_l"
		var x:=s*0.349
		_box(Vector3(x,0.463,0),Vector3(0.585,0.86,0.68),BLUE)
		_cylinder(Vector3(x,HIP,0),0.335,0.585,BLUE,Vector3(0,0,PI/2))
		_box(Vector3(x,0.116,-0.108),Vector3(0.598,0.232,0.91),INK)
		_box(Vector3(x,0.315,0),Vector3(0.596,0.08,0.687),AMBER)
		_save("leg"+suffix)
		x=s*0.777
		_oval(Vector3(x,SHOULDER,0),Vector3(0.49,0.51,0.51),AMBER)
		_cylinder(Vector3(x+s*0.039,1.907,-0.02),0.233,0.42,AMBER,Vector3(0.11,0,s*0.205))
		_oval(Vector3(s*0.854,1.73,-0.056),Vector3.ONE*0.45,AMBER)
		_cylinder(Vector3(s*0.85,1.565,-0.158),0.218,0.43,BLUE,Vector3(0.55,0,0))
		_cylinder(Vector3(s*0.85,1.49,-0.203),0.222,0.078,TAPE,Vector3(0.55,0,0))
		_save("arm"+suffix)
		var palm:=Vector3(s*0.85,1.257,-0.367)
		_cylinder(palm+Vector3(0,0.135,0.093),0.133,0.22,SKIN,Vector3(0.55,0,0))
		for j in 12:
			var a:=-2.24+j*4.48/11.0
			_box(palm+Vector3(0,sin(a),cos(a))*0.184,Vector3(0.247,0.1,0.105),SKIN,1.0,Vector3(-a,0,0))
		_save("hand"+suffix)
	quit(int(failed))

func _head()->void:
	var profile:=[Vector2(0,0),Vector2(0.46,0),Vector2(0.55,0.075),Vector2(0.55,0.848),Vector2(0.47,0.925),Vector2(0.285,0.925),Vector2(0.285,1.085),Vector2(0.192,1.085),Vector2(0.192,0.977),Vector2(0,0.977)]
	for j in profile.size()-1:
		var a:Vector2=profile[j]
		var b:Vector2=profile[j+1]
		for i in 24:
			var r:=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/24)
			var t:=Vector3.RIGHT.rotated(Vector3.UP,(i+1)*TAU/24)
			var up:=Vector3.UP*(a.x-b.x)
			var n:=(r*(b.y-a.y)+up).normalized()
			var m:=(t*(b.y-a.y)+up).normalized()
			var v:=Vector3.UP*(NECK+a.y)
			var w:=Vector3.UP*(NECK+b.y)
			if a.x>0:
				_vertex(v+r*a.x,n,SKIN)
				_vertex(w+r*b.x,n,SKIN)
				_vertex(v+t*a.x,m,SKIN)
			if b.x>0:
				_vertex(w+r*b.x,n,SKIN)
				_vertex(w+t*b.x,m,SKIN)
				_vertex(v+t*a.x,m,SKIN)
	for s:int in [-1,1]:
		_oval(Vector3(s*0.204,2.943,-0.51),Vector3(0.105,0.139,0.042),INK)
		_oval(Vector3(s*0.204-0.01,2.968,-0.531),Vector3.ONE*0.034,Color.WHITE)
	for i in range(-6,7):
		var x:=i*0.036
		_box(Vector3(x,2.685+x*x*1.76,-sqrt(0.55*0.55-x*x)),Vector3(0.048,0.039,0.023),INK,1.0,Vector3(0,-x*1.8,x*3.1))
	_save("head")

func _vertex(pos:Vector3,normal:Vector3,color:Color)->void:
	surface.set_color(color.srgb_to_linear())
	surface.set_normal(normal)
	surface.add_vertex(pos)

func _box(p:Vector3,size:Vector3,c:Color,taper:=1.0,angles:=Vector3.ZERO)->void:
	var mesh:=BoxMesh.new()
	mesh.size=size
	_append(mesh,p,c,angles,taper)

func _oval(p:Vector3,size:Vector3,c:Color,angles:=Vector3.ZERO)->void:
	var mesh:=SphereMesh.new()
	mesh.rings=5
	mesh.radial_segments=12
	_append(mesh,p,c,angles,1.0,size)

func _cylinder(p:Vector3,r:float,h:float,c:Color,angles:=Vector3.ZERO)->void:
	var mesh:=CylinderMesh.new()
	mesh.height=h
	mesh.top_radius=r
	mesh.bottom_radius=r
	mesh.radial_segments=16
	mesh.rings=0
	_append(mesh,p,c,angles)

func _append(mesh:PrimitiveMesh,p:Vector3,c:Color,angles:Vector3,taper:=1.0,scale:=Vector3.ONE)->void:
	var arrays:=mesh.get_mesh_arrays()
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var rotation:=Basis.from_euler(angles)
	for i:int in indices:
		var v:=vertices[i]
		if v.y>0:v.x*=taper
		_vertex(p+rotation*(v*scale),rotation*(normals[i]/scale).normalized(),c)

func _save(piece:String)->void:
	var mat:=StandardMaterial3D.new()
	mat.resource_scene_unique_id="Builder_"+piece
	mat.vertex_color_use_as_albedo=true
	mat.roughness=0.32
	surface.set_material(mat)
	surface.index()
	var mesh:=surface.commit()
	if ResourceSaver.save(mesh,"res://Builder/"+piece+".tres")!=OK:failed=true
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
