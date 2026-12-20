extends RefCounted

# Junction heights in whole brick courses. Rail and expressway clearances
# stay fixed through the valley and climb out into the upper quarters.
static func junction(i:Vector2i) -> int:
	var x:=clampi(i.x,0,15)
	var z:=clampi(i.y,0,14)
	if z==11 and x in [3,4,5]: return 0
	var bank:=mini(absi(x-9),absi(x-10))
	var depth:=mini(x,15-x)
	var limit:=mini(depth,bank)*8
	var lift:int=[0,8,16,12,6,3,0,0,0,0,0,4,7,3,0][z]
	if z in [4,5,11,12,13]:
		lift=maxi(0,lift+roundi(2.0*sin(1.48*x)))
	return mini(limit,lift)

static func offset(x:float,z:float) -> float:
	var i:=Vector2i(floori((x-60)/120),floori((z+840)/120))
	var t:=Vector2(clampf((x-60-120*i.x-12)/96,0,1),clampf((z+840-120*i.y-12)/96,0,1))
	var a:=lerpf(junction(i),junction(i+Vector2i.RIGHT),t.x)
	var b:=lerpf(junction(i+Vector2i.DOWN),junction(i+Vector2i.ONE),t.x)
	return snappedf(lerpf(a,b,t.y)*1.2,0.4)

static func terrace(i:Vector2i) -> int:
	return maxi(maxi(junction(i),junction(i+Vector2i.RIGHT)),maxi(junction(i+Vector2i.DOWN),junction(i+Vector2i.ONE)))

static func flights(i:Vector2i) -> int:
	var west:=(junction(i)+junction(i+Vector2i.DOWN))*1.5
	return maxi(0,terrace(i)*3-roundi(west)-1)

static func pass_road(i:Vector2i) -> bool:
	return i.y==1 and i.x in [3,6,12]
