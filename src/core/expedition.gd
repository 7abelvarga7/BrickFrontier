extends RefCounted
const Port := preload("res://src/world/port.gd")
const Hud := preload("res://src/ui/hud.gd")
const Terrain := preload("res://src/world/terrain.gd")
const K := preload("res://src/world/kit.gd")
var met := false
var cells: Array = []
var scans: Array = []
var beacons: Array = []
var suit := [6,false,false,false,false]
var pickups: Array[Node3D] = []
var goal := Vector3.ZERO
const CACHE := [Vector3(-3,1,8),Vector3(3,1,0),Vector3(-3,1,-7)]
const COLORS := [K.WHITE,K.ORANGE,K.BLUE,K.RED,K.CYAN,K.GOLD,Color.TRANSPARENT]

func populate(port: Port) -> void:
	pickups.clear()
	if port.world.planet!=0:
		return
	for i in CACHE.size():
		var k := K.new()
		k.drum(Vector3.ZERO,0.39,1.32,K.INK)
		k.drum(Vector3.ZERO,0.407,0.86,K.CYAN,Vector3.ZERO,true)
		k.drum(Vector3.UP*0.7,0.23,0.17,K.GOLD)
		var part := k.bake(port)
		part.position = CACHE[i]
		part.visible = not cells.has(i)
		pickups.append(part)

func update(port: Port, hud: Hud, point: Vector3) -> String:
	var planet := port.world.planet
	var reward := ""
	goal = port.people[0].global_position
	if met and planet==0:
		for i in pickups.size():
			if pickups[i].visible and point.distance_to(pickups[i].global_position)<2.35:
				pickups[i].hide()
				cells.append(i)
				hud.gold += 2
				reward = "Power cell recovered   ·   +2 studs"
	hud.flags = beacons.size()
	if not met:
		hud.mission = "A signal in the static"
		hud.hint = "E   Meet Nova at Repairs"
	elif cells.size()<3:
		hud.mission = "Power the relay"
		hud.hint = "Recover cells on Terra     %d / 3" % cells.size()
		if planet==0:
			for i in pickups.size():
				if pickups[i].visible:
					goal = pickups[i].global_position
					break
	elif not scans.has(planet):
		hud.mission = "Crystal survey"
		hud.hint = "X   Scan the crystals by a flag"
		goal = port.position+Vector3(8,0,10)
	elif not beacons.has(planet):
		hud.mission = "Light the beacon"
		hud.hint = "E   Relay east of the pad"
		goal = port.position+port.beacon
	elif beacons.size()<4:
		hud.mission = "Beyond the horizon"
		hud.hint = "Board the skiff and rise to orbit"
		goal = port.skiff.global_position
	else:
		hud.mission = "Constellation complete"
		hud.hint = "All four beacons online"
	hud.markers[0] = Vector2(goal.x,goal.z)
	return reward

func scan(port: Port, point: Vector3) -> String:
	var id := port.world.planet
	if cells.size()<3:
		return "Nova needs three power cells on Terra first"
	for side: int in [-1,1]:
		if point.distance_to(port.position+Vector3(side*8,0,10))<5:
			if scans.has(id):
				return "Vein already mapped"
			scans.append(id)
			return "Spectral scan complete   ·   Activate the relay"
	return "Stand near a crystal cluster by the flags"

func talk(port: Port, point: Vector3, hud: Hud) -> String:
	if point.distance_to(port.position+port.beacon)<4.5:
		var id := port.world.planet
		if not scans.has(id):
			return "Beacon offline    ·    Scan a crystal vein with X"
		if beacons.has(id):
			return "Relay online"
		beacons.append(id)
		hud.gold += 25
		hud.flags = beacons.size()
		return "%s linked    ·    +25 studs and a gold flag" % Terrain.NAMES[id]
	for i in port.people.size():
		if point.distance_to(port.people[i].global_position)>4:
			continue
		if i==0:
			met = true
			return "Nova   /   Find the cyan power cells along the road, then scan a crystal." if cells.size()<3 else "Nova   /   Each world has a different crystal signature. Scan near its flags."
		if i==1:
			return "Pax   /   Two mined blocks make eight parts. Use C to craft."
		return "Sol   /   Hold Space in the skiff. In orbit use O, then Enter."
	return ""

func relay_progress()->Array[String]:
	var progress:Array[String]=[]
	for id in Terrain.NAMES.size():
		var state:="Online" if beacons.has(id) else "Surveyed" if scans.has(id) else "Awaiting scan"
		progress.append("%s · %s" % [Terrain.NAMES[id],state])
	return progress

func save() -> Dictionary:
	return {"met":met,"cells":cells,"scans":scans,"beacons":beacons,"suit":suit}

func restore(state: Dictionary) -> void:
	met = state.get("met",false)
	cells = state.get("cells",[])
	scans = state.get("scans",[])
	beacons = state.get("beacons",[])
	suit = state.get("suit",[6,false,false,false,false])
