extends RefCounted
const CREAM:=Color("fff1cf")
# Shared geometry for instanced street traffic and editable garage plans.
const Kit := preload("res://src/world/kit.gd")
const WHITE := Color("e4e6de")
const BLACK := Color("202735")
const SKY := Color("669ec1")
const PAINT := ["48778e","252836","282b32","8e463a","458e79","edb338","ac3434","c6d6c6","be3d3d","de922a","3184b7","ffba18","758e98"]
const VEHICLE_SCALE := 1.12
const LENGTH := [4.1,6.1,3.8,5.6,5.4,6.3,8.0,9.0,9.0,7.4,10.0,5.5,8.0]
const Detail := preload("res://src/vehicles/fleet/special.gd")
const FLEET := [0,1,2,3,4,5,6,7,8,9,11,12]
const NAMES:=["Hatchback","Patrol","Motorcycle","Saloon","Convertible","Van","Box truck","City bus","Double decker","Flatbed","Taxi","Mixer"]

static func cab_front(id:int)->float:
	return -float(LENGTH[id])*0.5+(0.2 if id in [5,6,9,12] else 1.4)

static func assemble(id:int,k:Kit,g:Kit,traffic:=false)->void:
	if id in [2,7,8,10,13]:
		if id==2: Detail.motorcycle(k,g)
		elif id==13: Detail.barge(k,g)
		else: Detail.coach(k,g,id)
		return
	var tint := Color(PAINT[id])
	var d: float = LENGTH[id] * 0.5
	var w := 1.16 if id in [6,9,12] else 0.99
	var truck := id in [5,6,9,12]

	var low:=cab_front(id)
	var hinge:=low+0.29
	var opening:=1.52
	# Traffic doors carry their local XZ hinge in UV. The closed workshop
	# model keeps its own selectable pieces and does not use this shader.
	if traffic:k._surface.set_uv(Vector2.ZERO)
	var floor_y := 0.55
	k.box(Vector3(0,floor_y,0),Vector3(w*2,0.42,d*2),BLACK)
	var body:=WHITE if id==1 else tint
	if traffic:
		# Cut the doorway out of the side wall without slicing the chassis.
		var end:=d*0.98
		k.box(Vector3(0,1,(hinge-end)/2),Vector3(w*1.98,0.64,end+hinge),body)
		k.box(Vector3(0,1,(hinge+opening+end)/2),Vector3(w*1.98,0.64,end-hinge-opening),body)
		k.box(Vector3(-0.49*w,1,hinge+opening/2),Vector3(w,0.64,opening),body)
		k._surface.set_uv(Vector2(w*0.99,hinge)*VEHICLE_SCALE)
		k.box(Vector3(w*0.94,1,hinge+opening/2),Vector3(w*0.1,0.64,opening-0.012),body)
		k.box(Vector3(w*0.89,1.31,hinge+opening/2),Vector3(0.12,0.075,opening),BLACK)
		k.box(Vector3(w,1.21,hinge+opening-0.32),Vector3(0.05,0.11,0.4),Kit.SILVER)
		k._surface.set_uv(Vector2.ZERO)
	else:
		k.box(Vector3(0,1,0),Vector3(w*1.98,0.64,d*1.96),body)
	for side: int in [-1,1]:
		k.box(Vector3(0,0.8,side*d),Vector3(w*1.94,0.19,0.16),Kit.SILVER)
		for end: int in [-1,1]:
			var x := side*w
			var z := end*(d-0.8)
			k.drum(Vector3(x,0.52,z),0.52,0.4,BLACK,Kit.Z,false,-1,10)
			k.drum(Vector3(x+side*0.21,0.52,z),0.29,0.05,Kit.SILVER,Kit.Z,false,-1,8)
			k.box(Vector3(side*w*0.68,1.1,end*d),Vector3(w*0.43,0.23,0.12),Color("fff0b7") if end<0 else Kit.RED,Vector3.ZERO,true)
	var high := low+2.1 if truck else d-(0.22 if id==0 else 1.0)
	var h := 1.55 if truck else 1.02
	var y := 1.3+h/2
	for s: int in [-1,1]:
		var pane_start:=hinge+opening if traffic and s>0 else low
		g.box(Vector3(s*w*0.9,y,(pane_start+high)/2),Vector3(0.06,h,high-pane_start),SKY)
		for m in 2:
			k.box(Vector3(s*w*0.91,y,lerpf(low,high,float(m))),Vector3(0.14,h,0.13),tint)
		g.box(Vector3(0,y,low if s<0 else high),Vector3(w*1.78,h,0.08),SKY)
	if id!=4:
		k.box(Vector3(0,y+h/2+0.09,(low+high)/2),Vector3(w*1.97,0.21,high-low+0.18),tint)
	if truck:k.box(Vector3(0,1.42,low+1.35),Vector3(w*1.1,0.24,0.32),BLACK)
	k.box(Vector3(0,y-0.25,low+1.35),Vector3(w*1.45,0.62,0.37),BLACK)
	# Drivers now transfer from the sidewalk into this seat. No baked face
	# remains when the vehicle is empty or selected in the workshop.
	k.box(Vector3(0.36,1.38,low+0.85),Vector3(0.7,0.14,0.75),BLACK)
	k.box(Vector3(0.36,1.44,low+0.23),Vector3(0.13,0.33,0.28),BLACK)
	k.drum(Vector3(0.36,1.62,low+0.33),0.23,0.09,BLACK,Vector3(1.05,0,0),false,-1,10)
	if id==12:
		k.drum(Vector3(0,2.25,1.31),1.01,4.32,WHITE,Kit.X+Vector3(0.12,0,0),false,0.69,12)
		# Helical paint follows the tapered barrel and its inclined axle.
		var axle:=Basis.from_euler(Kit.X+Vector3(0.12,0,0))
		for j in 36:
			var a:=j*TAU/12
			var radial:=Vector3(cos(a),0,sin(a))
			var stripe:=Vector3(0,2.25,1.31)+axle*(radial*(1.025-j*0.0089)+Vector3.UP*(j*0.116-2.03))
			k.box(stripe,Vector3(0.07,0.34,0.55),tint,(axle*Basis(Vector3.UP,-a)*Basis(Vector3.RIGHT,-0.23)).get_euler())
		for edge:int in [-1,1]:
			k.box(Vector3(0.74*edge,1.29,1.19),Vector3(0.18,0.22,5),BLACK)
			k.box(Vector3(edge*0.31,1.88,3.8),Vector3(0.09,0.34,1.6),tint,Vector3(0.49,0,0))
		k.box(Vector3(0,1.74,3.73),Vector3(0.68,0.1,1.6),Kit.SILVER,Vector3(0.49,0,0))
		k.drum(Vector3(0.98,2.17,-1.34),0.105,2.33,Kit.SILVER)
		k.drum(Vector3(0.98,3.34,-1.34),0.078,0.025,BLACK)
	elif truck:
		var cargo_h := 1.0 if id==9 else 2.25
		k.box(Vector3(0,1.3+cargo_h/2,(high+d)/2),Vector3(w*2,cargo_h,d-high-0.2),tint)
		for j in 4:
			k.box(Vector3(0,1.3+cargo_h/2,high+0.45+j*(d-high)/4),Vector3(w*2.08,cargo_h,0.12),tint.darkened(0.15))
	if id==11:
		k.box(Vector3(0,2.64,0),Vector3(0.94,0.29,0.48),Kit.GOLD,Vector3.ZERO,true)
		for j in 9:
			for side:int in [-1,1]:
				k.box(Vector3(side*w,1.14,j*0.31-1.24),Vector3(0.08,0.17,0.3),BLACK if j%2 else WHITE)
	if id==1:
		k.box(Vector3(0,0.95,-d-0.13),Vector3(1.34,0.54,0.15),BLACK)
		for s: int in [-1,1]:
			k.box(Vector3(s*0.4,2.64,0),Vector3(0.78,0.28,0.45),Kit.RED if s<0 else Kit.BLUE,Vector3.ZERO,true)
	for s: int in [-1,1]:
		k.drum(Vector3(0.52*s,1.34,-d+0.45),0.21,0.13,tint)
	for s:int in [-1,1]:
		k.box(Vector3(s*(w+0.07),1.64,low+0.19),Vector3(0.27,0.19,0.3),BLACK)
		k.box(Vector3(s*w,0.68,0),Vector3(0.11,0.17,2*d-2.6),Kit.SILVER)
		if s<0 or not traffic:k.box(Vector3(s*w,1.21,low+1.68),Vector3(0.05,0.11,0.4),Kit.SILVER)
	# Recessed grille, running lights, rain gutters and inset door lines.
	for side:int in [-1,1]:
		k.box(Vector3(side*w,1.0,low+0.38),Vector3(0.026,0.59,0.046),BLACK)
		k.box(Vector3(side*w*0.93,y+h/2,0.5*(low+high)),Vector3(0.08,0.08,high-low),Kit.SILVER)
		k.box(Vector3(side*w*0.72,0.71,-d-0.085),Vector3(0.42,0.066,0.05),CREAM,Vector3.ZERO,true)
	for j in 3:
		k.box(Vector3(0,0.92+0.1*j,-d-0.067),Vector3(0.74,0.032,0.038),Kit.SILVER)
	k.box(Vector3(0,1.02,-d),Vector3(0.84,0.31,0.11),BLACK)
	k.box(Vector3(0,0.97,d),Vector3(0.67,0.23,0.12),WHITE)
