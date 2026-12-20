class_name BricksburgPlan
extends RefCounted

const Urban:=preload("res://foundry/urban_planner.gd")
const Sculpt:=preload("res://foundry/terrain_sculptor.gd")
enum District { DOWNTOWN, MIDTOWN, OLD, HILLS, INDUSTRY, PARK, HIGHWAY, CAPE }
const CITY:=Rect2i(60,-840,1800,1680)
const GRID:=Rect2i(0,0,15,14)
const EDGE:=120
const INSET:=8
const CAPE:=Rect2i(-48,-48,108,96)
const NOVA:=Vector3(-5,13.38,4.2)
const CENTRAL_PARK:=Rect2i(1020,0,120,360)
const RIVER:=Rect2i(1140,-840,120,1680)
const BLUFF:=Vector2i(6,2)
const FOUNTAIN:=Vector2i(3,10)
const MAIN_SQUARE:=Vector2i(5,7)
const OCTAN_HQ:=Vector2i(6,7)
const MARKET:=Vector2i(4,10)
const WATER:=-1.86
const BED:=-12.0
const COURSE:=1.2
const PASS:=[Vector2i(3,1),Vector2i(6,1),Vector2i(12,1)]
const TIERS:=[49,5,5,3,2,1,2,2]

static func district(i:Vector2i) -> int:
	if i.x==9 or i==BLUFF: return District.PARK
	if i.y==6: return District.HIGHWAY
	if i.x<2 and i.y in range(4,10): return District.CAPE
	if i not in PASS and i!=FOUNTAIN and i!=MARKET and i!=Vector2i(7,7):
		# One contiguous park, short quay chains and garden courts outside the tower core.
		if CENTRAL_PARK.has_point(CITY.position+i*EDGE) or (i.x==10 and i.y in [2,3,7,10,11]): return District.PARK
		var core:=i.x in range(5,12) and i.y in range(3,10)
		if not core and posmod(i.x*11+i.y*7+i.y*i.y*3,29)<11: return District.PARK
	if i.y<2 or (i.y==2 and i.x<6): return District.HILLS
	if i.y>=11: return District.INDUSTRY
	if i.x in range(5,12) and i.y in range(3,10): return District.DOWNTOWN
	return District.MIDTOWN if i.x<5 or i.y==10 else District.OLD

static func use_for(i:Vector2i) -> String:
	if i.x==9: return "river"
	if i==BLUFF: return "bluff"
	if i==FOUNTAIN: return "fountain"
	if i==MARKET: return "market"
	if i in PASS: return "switchback"
	return "park" if district(i)==District.PARK else "lot"

static func index_at(x:float,z:float) -> Vector2i:
	return Vector2i(floori((x-CITY.position.x)/EDGE),floori((z-CITY.position.y)/EDGE))

static func junction(i:Vector2i) -> int:
	var x:=clampi(i.x,0,15)
	var z:=clampi(i.y,0,14)
	if x==0 or x==15 or z==0 or z==14 or x in [9,10]: return 0
	if z in [10,11] and x in [3,4,5]: return 0
	if x<=2 and z>=4 and z<=10: return 0
	var rim:=mini(mini(x,15-x),mini(absi(x-9),absi(x-10)))
	var ridge:=7.0+sin(x*0.72)+cos(z*0.86)
	if x>=5 and x<=12 and z<=9: ridge=11+sin(x*0.72+z*0.86)
	if z==3: ridge=13
	if z==10 or z==11: ridge=minf(ridge,4)
	if z<=2: ridge=11.0*z
	return mini((8 if z<=2 else 6)*mini(rim,14-z),roundi(ridge))

static func terrace(i:Vector2i) -> int:
	if i==BLUFF: return 51
	var sum_height:=junction(i)+junction(i+Vector2i.RIGHT)+junction(i+Vector2i.DOWN)+junction(i+Vector2i.ONE)
	return roundi(sum_height*0.25)

static func flights(i:Vector2i) -> int:
	if i==BLUFF or i.x==9 or i in PASS or district(i)==District.PARK: return 0
	var west:=(junction(i)+junction(i+Vector2i.DOWN))*1.5
	return clampi(terrace(i)*3-roundi(west)-1,0,48)

static func offset(x:float,z:float) -> float:
	var i:=index_at(x,z)
	var local:=Vector2(x,z)-Vector2(CITY.position+i*EDGE)
	return Sculpt.street(local,Vector4(junction(i),junction(i+Vector2i.RIGHT),junction(i+Vector2i.DOWN),junction(i+Vector2i.ONE))*COURSE,EDGE,12,0.0)

static func channel_center(z:float) -> float:
	return 1200.0+15.0*sin(z*PI/240.0)

static func channel_radius(z:float) -> float:
	return 25.0+18.0*(1.0-smoothstep(70.0,126.0,absf(z-120.0)))

static func sample_height(x:float,z:float) -> float:
	var i:=index_at(x,z)
	if not GRID.has_point(i): return 0.0
	if i.x==9:
		return Sculpt.channel(x,channel_center(z),channel_radius(z),-BED,10)
	var local:=Vector2(x,z)-Vector2(CITY.position+i*EDGE)
	var street:=offset(x,z)
	var dist:=Vector2(60,60)-(local-Vector2(60,60)).abs()
	var edge:=minf(dist.x,dist.y)
	if edge<=8: return street
	var h:=terrace(i)*COURSE
	if i==BLUFF:
		var r:=(local-Vector2(60,60)).length()
		var climb:=clampf((52-r)/39,0,1)
		var ridge:=sin(local.x*0.18)*cos(local.y*0.12)*2.1
		return 62.0 if climb>=1 else lerpf(street,62.0,climb)+ridge*sin(PI*climb)
	if i in PASS:
		var t:=clampf((local.x-24)/72,0,1)
		var progress:=t+(2-2*t)*smoothstep(31,53,local.y)+2*t*smoothstep(67,89,local.y)
		var start:=junction(i)*COURSE
		var finish:=junction(i+Vector2i.ONE)*COURSE
		var grade:=lerpf(start,finish,progress/3)
		var mouth:=(local.x<=24 and local.y<=31) or (local.x>=96 and local.y>=89)
		return grade if mouth else lerpf(street,grade,smoothstep(8,16,edge))
	if i.y==6 and i.x in [0,4,10,14] and absf(absf(local.y-60)-16)<4:
		return minf(h,street)
	if district(i)==District.PARK:
		var hill:=1.0-smoothstep(0,1,((local-Vector2(60,60))/Vector2(24,15)).length())
		h+=hill*(3.4+sin(x*0.17+z*0.13))
	if local.y>=56 and local.y<64 and local.x<8+flights(i)*2:
		var west:=offset(CITY.position.x+EDGE*i.x,CITY.position.y+EDGE*i.y+60)
		var count:=96 if flights(i)==48 else flights(i)
		var run:=2.0*flights(i)/count
		return lerpf(west+0.38,h+0.042,(floorf((local.x-8)/run)+1)/count)
	return lerpf(street,h,clampf((edge-8)/6,0,1))

static func parcel(i:Vector2i) -> Dictionary:
	assert(GRID.has_point(i))
	var d:=district(i)
	var use:=use_for(i)
	var bounds:=Rect2i(CITY.position+i*EDGE,Vector2i.ONE*EDGE)
	var item:=Urban.parcel(i,GRID,bounds,INSET,d,"cape_space" if d==District.CAPE else "bricksburg",use,TIERS[d],terrace(i)*COURSE)
	if use=="lot" and i.y!=6: item.pocket=Rect2i(12,52,96,16)
	return item

# Classifies the surface under a world coordinate; a rail reservation
# is the projected guideway. Lower street lanes continue beneath it.
static func classify(x:float,z:float) -> String:
	var i:=index_at(x,z)
	if not GRID.has_point(i):
		if CAPE.has_point(Vector2i(floori(x),floori(z))): return "plaza"
		return "water" if x< -46 else "garden"
	var p:=Vector2(x,z)-Vector2(CITY.position+i*EDGE)
	var dx:=minf(p.x,120-p.x)
	var dz:=minf(p.y,120-p.y)
	var edge:=minf(dx,dz)
	var axis:=Vector2(absf(x-900)-700,absf(z-120)-100)
	if absf(axis.max(Vector2.ZERO).length()+minf(maxf(axis.x,axis.y),0.0)-20)<3.5: return "rail"
	if edge<6 or (i.y==6 and (absf(p.y-60)<13 or (i.x in [0,4,10,14] and absf(p.y-60)<20))): return "road"
	if edge<8: return "sidewalk"
	if i.x==9:
		var bank:=absf(x-channel_center(z))-channel_radius(z)
		if bank < -2: return "water"
		if bank < 4: return "sidewalk"
		if bank < 10: return "road"
		return "park"
	if edge<9.5 and district(i)!=District.PARK and i not in PASS and absf(terrace(i)*COURSE-offset(x,z))>1.0: return "retaining_wall"
	if i==MAIN_SQUARE and p.y<70:
		if p.distance_to(Vector2(60,40))<9: return "water"
		return "plaza"
	match use_for(i):
		"bluff","park": return "park"
		"fountain":
			var radius:=p.distance_to(Vector2(60,60))
			if radius<10: return "water"
			if radius<20 or absf(110*(p.y-9)-102*(p.x-5))<900: return "road"
			return "plaza"
		"market": return "plaza"
		"switchback":
			for j in 3:
				if absf(p.y-(24+36*j))<7: return "road"
			if (p.x<24 and (p.y<24 or p.y>=60)) or (p.x>96 and (p.y<60 or p.y>=96)): return "road"
			return "garden"
	if absf(p.y-60)<4: return "alley"
	if i.y!=6 and absf(p.y-60)<8 and dx>=12: return "garden"
	if edge<14 or absf(p.y-60)<10: return "courtyard"
	return "lot"

static func civic_area() -> int:
	# Conservative reservations exclude river quays and transport.
	var area:=0
	for x in GRID.size.x:
		for z in GRID.size.y:
			var item:=parcel(Vector2i(x,z))
			if item.use in ["park","bluff","market","fountain"]:
				area+=item.lot.get_area()
			else:
				area+=item.pocket.get_area()>>1
	return area

# Both deck generation and traffic use these continuous centre lines.
static func north_bend(x:float)->float:
	for span:Vector2 in [Vector2(180,540),Vector2(660,1500)]:
		if x>span.x and x<span.y:
			return -32.0*pow(sin(PI*inverse_lerp(span.x,span.y,x)),2)
	return 0.0

static func skyway_bend(x:float)->float:
	return 3.8*sin(TAU*(x-300)/440.0) if x>300 and x<1620 else 0.0
