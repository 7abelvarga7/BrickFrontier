extends RefCounted
# Chainage follows TransitBuilder's two straights and R20 quarter bends.
# The same clock drives passengers, doors, ride camera, timetable and coaches.
const ARC := PI*10
const HALF := 1600+2*ARC
const STOPS := [188.0,668.0,908.0,1268.0,HALF+132,HALF+492,HALF+732,HALF+1212]
const NAMES := ["02 North","06 North","08 North","11 North","11 South","08 South","06 South","02 South"]
const SPEED := 25.0
const RAMP := 4.0
const DWELL := 8.0
const PERIOD := HALF*2/SPEED+8*(DWELL+RAMP)
const Grade := preload("res://src/world/elevation_map.gd")
var trains:Array[Dictionary]=[]
var platforms:Array[Vector3]=[]
var aboard := -1
var landing := Vector3.ZERO
var requested := false

func _init()->void:
	for i in 8:
		var pose:=_pose(STOPS[i],1)
		platforms.append(pose.origin+pose.basis.x*3.5+Vector3.UP*0.46)
		platforms.append(pose.origin-pose.basis.x*8.5+Vector3.UP*0.46)
		trains.append({"dir":1 if i<4 else -1,"origin":0,"target":0,"time":0.0,"u":0.0,"eta":0.0})
	update(0.0)

static func _pose(distance:float,dir:int)->Transform3D:
	var u:=fposmod(distance,HALF*2)
	var flip:=1 if u<HALF else -1
	u=fmod(u,HALF)
	var x:=200.0+minf(u,1400)
	var z:=clampf(u-1400-ARC,0,200)
	var a:=clampf((u-1400)/20,0,PI/2)+clampf((u-1600-ARC)/20,0,PI/2)
	var tangent:=Vector3(cos(a),0,sin(a))*flip*dir
	var pos:=Vector3(900,39.2,120)+Vector3(x-900+20*sin(a),0,z-100-20*cos(a))*flip
	return Transform3D(Basis.looking_at(tangent),pos+tangent.cross(Vector3.UP)*2.5)

func update(now:float)->void:
	for id in 8:
		var train:=trains[id]
		var dir:int=train.dir
		var t:=fposmod(now+(id%4)*PERIOD/4+(0 if dir==1 else 19),PERIOD)
		var stop:=1
		for leg in 8:
			var target:=posmod(stop+dir,8)
			var span:=fposmod((STOPS[target]-STOPS[stop])*dir,2*HALF)
			var duration:=span/SPEED+RAMP+DWELL
			if t>=duration and leg<7:
				t-=duration
				stop=target
				continue
			var moving:=maxf(0,t-DWELL)
			var left:=duration-t
			var offset:=SPEED*(moving-RAMP*0.5)
			if moving<RAMP: offset=0.5*SPEED*moving*moving/RAMP
			elif left<RAMP: offset=span-0.5*SPEED*left*left/RAMP
			train.origin=stop
			train.target=target
			train.time=t
			train.u=STOPS[stop]+dir*offset
			train.eta=left
			break

func coach(id:int,car:int)->Transform3D:
	var train:=trains[id]
	return _pose(train.u+(1.5-car)*11*train.dir,train.dir)

func _platform(train:Dictionary,stop:int)->int:
	return stop*2+int(train.dir<0)

func passengers(crowd:Node3D,eye:Vector3)->void:
	for id in 8:
		var train:=trains[id]
		if coach(id,1).origin.distance_squared_to(eye)>24025: continue
		var t:float=train.time
		for car in 4:
			var pose:=coach(id,car)
			var seed_id:=id*17+car*3+1
			var seat:=pose*Vector3(-0.65,0.93,2.1)
			crowd._put(7+seed_id%2,seat,-pose.basis.z,-seed_id,eye)
			if car==0 or car==3:continue
			# One commuter exits first, the next waits clear of the doorway.
			var door:=pose*Vector3(1.05,0.98,0)
			var edge:=pose*Vector3(3.1,0.4,0)
			if t<DWELL:
				if t<7:
					var exit:=door.lerp(edge,clampf((t-0.35)/1.3,0,1))
					exit.x-=minf(maxf(t-1.65,0)*2.5,exit.x-platforms[_platform(train,train.origin)].x+13)
					crowd._put((seed_id+2)%6,exit,pose.basis.x if t<1.65 else Vector3.LEFT,seed_id,eye)
				var wait:=edge+Vector3.RIGHT*maxf(0,4-t)*0.82
				var board:=wait.lerp(door,clampf((t-4)/1.45,0,1))
				if t<5.45:crowd._put(seed_id%6,board,Vector3.LEFT if t<4 else -pose.basis.x,seed_id,eye)
			if t>=5.45:
				crowd._put(7+(seed_id+1)%2,pose*Vector3(0.66,0.93,-2.16),-pose.basis.z,-seed_id,eye)

func riding()->bool:
	return aboard>=0

func _nearest(at:Vector3)->int:
	if at.y<9 or at.y>42 or (absf(at.z)>12 and absf(at.z-240)>12):return -1
	for i in platforms.size():
		var diff:=at-platforms[i]
		if absf(diff.z)<=2.65 and absf(diff.x)<14 and absf(diff.y)<1.9:return i
	return -1

func _street(platform:Vector3)->Vector3:
	var z:=roundf(platform.z/240)*240+signf(platform.z-roundf(platform.z/240)*240)*7.1
	return Vector3(platform.x,14.0+Grade.offset(platform.x,z),z)

func _lift(at:Vector3)->int:
	if at.y>31 or at.x<380 or at.x>1476 or (absf(at.z)>12 and absf(at.z-240)>12):return -1
	for i in platforms.size():
		if absf(at.x-platforms[i].x)<3 and absf(at.z-platforms[i].z)<3 and at.distance_squared_to(_street(platforms[i]))<10:return i
	return -1

func _waiting(index:int)->int:
	for i in trains.size():
		var train:=trains[i]
		if train.time<DWELL and _platform(train,train.origin)==index:return i
	return -1

func use(game:Node)->bool:
	if riding():
		if trains[aboard].time<DWELL:leave(game)
		else:requested=not requested
		return true
	var at:Vector3=game.player.position
	var lift:=_lift(at)
	var index:=_nearest(at)
	if lift>=0 or (index>=0 and absf(at.x-platforms[index].x)<1.6):
		var destination:=platforms[lift]+Vector3.RIGHT*4 if lift>=0 else _street(platforms[index])
		if game.player.can_stand(destination):
			game.player.position=destination
			game.player.velocity=Vector3.ZERO
			game.player.view()
			game.message_time=0
		else:game.tell("Skyline lift blocked")
		return true
	if index<0:return false
	aboard=_waiting(index)
	if aboard<0:return true
	landing=platforms[index]+Vector3.RIGHT*4
	requested=false
	game.player.hide()
	game.message_time=0
	game.player.velocity=Vector3.ZERO
	game.builder.hide()
	game.ship_yaw=0.45
	game.ship_pitch=-0.32
	game.chase.current=true
	_follow(game,1.0)
	return true

func leave(game:Node)->void:
	if not riding():return
	aboard=-1
	requested=false
	game.player.position=landing
	game.player.show()
	game.player.view()
	game.player.camera.current=true
	game.builder.visible=not game.hud.menu
	game.hud.controls=game.NORMAL
	game.sound.play("chime")

func _follow(game:Node,dt:float)->void:
	var pose:=coach(aboard,1)
	var pivot:=pose.origin+Vector3.UP*3.4
	game.player.position=pose.origin+Vector3.UP
	var arm:=pose.basis.z.rotated(Vector3.UP,game.ship_yaw)*12+Vector3.UP*clampf(2-game.ship_pitch*11,1.5,15)
	game._chase_view(pivot,pivot+arm,dt)

func step(game:Node,dt:float)->void:
	if riding():
		var train:=trains[aboard]
		if train.time<DWELL:
			landing=platforms[_platform(train,train.origin)]+Vector3.RIGHT*4
			if requested:
				leave(game)
				return
			game.hud.controls="M1  %s   E/Y  Exit   ▶  Departs in %ds"%[NAMES[train.origin],ceili(DWELL-train.time)]
		else:
			game.hud.controls="M1  %s in %ds   E/Y  %s"%[NAMES[train.target],ceili(train.eta),"Cancel exit" if requested else "Exit next stop"]
		_follow(game,dt)
		return
	if game.message_time>0:return
	var at:Vector3=game.player.position
	var index:=_nearest(at)
	if index<0:
		if _lift(at)>=0:game.hud.notice="M1   ·   E / Y  Lift to platform"
		return
	var wait:=_waiting(index)
	var action:="E / Y  Lift to street" if absf(at.x-platforms[index].x)<1.6 else "E / Y  Board"
	if wait>=0:
		game.hud.notice="M1 to %s   ·   %s   ·   %ds"%[NAMES[trains[wait].target],action,ceili(DWELL-trains[wait].time)]
	else:
		var eta:=PERIOD
		for train:Dictionary in trains:
			if _platform(train,train.target)==index:eta=minf(eta,train.eta)
		game.hud.notice="M1   ·   %s"%("Arrives in %ds"%ceili(eta) if eta<PERIOD else "Waiting for train")
		if absf(at.x-platforms[index].x)<1.6:game.hud.notice+="   ·   "+action
