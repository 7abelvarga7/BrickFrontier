extends RefCounted

const HANDS:=[-1,1]
const IRON:="293942"
const OAK:="7e472e"
const IVORY:="ffefcf"
const BRASS:="dc9a39"
const GLASS:="427588"
const LAMP:="ffcf80"
const OLD:=[
	["canal_steps","Guilder House","gable",4,["a74431","f7e4c4","39465b"]],
	["weaver","Loom Court","mansard",3,["dfba7d","59322a","375976"]],
	["arcade_house","Arcade Mews","hip",3,["cc7955","fff0d9","267267"]],
	["sunhouse","Sunset Walk","flat",4,["efcf8e","fff0d9","8e4632"]]]
const HILLS:=[
	["chalet","Mountain Lodge","gable",2,["b27843","553329","304a4c"]],
	["wintergarden","Fern House","hip",2,["627869","f6e2bb","294960"]],
	["courtyard_house","Olive Court","flat",2,["f5dfb3","bd633c","327979"]]]

static func houses(district:int)->Array:
	var result:Array=[]
	if district!=2 and district!=3:return result
	for spec:Array in (OLD if district==2 else HILLS):
		result.append({"id":spec[0],"style":spec[0],"title":spec[1],"roof":spec[2],
			"floors":spec[3],"palette":spec[4],"storefront":false,"bespoke":true})
	return result

# Use BuildingKit's destructible floor cells and socket roof beneath each silhouette.
static func house_detail(p:RefCounted,h:Dictionary,c:Vector3,s:Vector3)->void:
	var name_id:String=h.id+":"+str(c)+"/"
	var face:=c+Vector3.FORWARD*s.z*0.5
	var top:=face+Vector3.UP*s.y
	var stone:String=h.palette[1]
	var tile:String=h.palette[2]
	p.tag(name_id+"crest","brick")
	match h.style:
		"canal_steps":
			for j in 6:
				var tier:=top+Vector3(0,j*1.14+0.57,-0.15)
				var w:=s.x*(0.94-0.155*j)
				p.box(tier,Vector3(w,1.14,1.1),h.palette[0],"trim")
				if p.lod<2:p.box(tier+Vector3.UP*0.48,Vector3(w+0.57,0.24,1.45),stone,"trim")
			if p.lod==0:
				p.box(top+Vector3(0,2.4,-0.92),Vector3(2.2,2.85,0.29),IRON,"trim")
				p.box(top+Vector3(0,2.4,-1.13),Vector3(0.14,2.9,0.22),stone,"trim")
				p.box(top+Vector3(0,5.02,-1.72),Vector3(0.31,0.38,3.54),OAK,"trim")
				p.box(top+Vector3(0,4.27,-3.22),Vector3(0.18,1.21,0.18),IRON,"trim")
		"weaver":
			if p.lod==2:return
			for i in range(-2,3):
				var bay:=face+Vector3(i*3.84,4.95,-0.68)
				p.box(bay+Vector3.UP*2.35,Vector3(0.32,4.7,0.5),stone,"trim")
				if p.lod==0:
					for side:int in HANDS:
						p.beam(bay+Vector3(0,2.29,0),bay+Vector3(side*1.9,4.7,0),0.29,stone)
			for y:float in [4.96,9.68]:p.box(face+Vector3(0,y,-0.69),Vector3(s.x,0.35,0.62),stone,"trim")
		"arcade_house","courtyard_house":
			if p.lod==2:return
			var count:=3 if h.style=="arcade_house" else 5
			var span:=(s.x-2.0)/count
			for j in count+1:
				var col:=face+Vector3(span*(j-count*0.5),0,-1.88)
				p.tag(name_id+"loggia%d"%j,"stone",true,true)
				p.box(col+Vector3.UP*1.61,Vector3(0.63,3.22,0.63),stone)
				if p.lod==0:
					p.box(col+Vector3.UP*0.41,Vector3(1,0.82,1),tile)
					p.box(col+Vector3.UP*3.1,Vector3(1.09,0.32,1.09),stone,"trim")
					if j<count:p.shape("arch",col+Vector3(span*0.5,4,0),Vector3(span,1.68,0.65),stone,"trim")
			p.tag(name_id+"loggia_deck","stone")
			p.box(face+Vector3(0,4.89,-1.22),Vector3(s.x,0.42,2.65),tile)
			if p.lod==0:
				for j in count:
					p.box(face+Vector3(span*(j-(count-1)*0.5),5.51,-2.16),Vector3(span-0.58,0.82,0.57),"457244","trim")
		"sunhouse":
			for j in range(1,int(h.floors)):
				p.tag(name_id+"sun_deck%d"%j,"stone")
				var deck:=face+Vector3(h.flip*(2 if j%2 else -2),j*5,-1.13)
				p.box(deck,Vector3(13.92,0.42,2.48),stone)
				if p.lod!=0:continue
				p.box(deck+Vector3(0,0.87,-1),Vector3(13.86,1.31,0.18),"7cc6ca","glass")
				p.box(deck+Vector3(0,1.52,-1),Vector3(14,0.14,0.29),tile,"trim")
				for k in range(-3,4):
					p.box(deck+Vector3(2.24*k,0.86,-1),Vector3(0.13,1.31,0.34),IRON,"trim")
		"chalet":
			var stack:=top+Vector3(8.67,2.87,10)
			p.box(stack,Vector3(2.18,5.74,2.03),"91412e")
			p.box(stack+Vector3.UP*2.85,Vector3(2.63,0.44,2.5),stone,"trim")
			if p.lod==2:return
			p.tag(name_id+"timber","wood")
			p.box(face+Vector3(0,4.86,-1.18),Vector3(s.x-1,0.55,2.53),stone)
			p.box(face+Vector3(0,6.3,-2.11),Vector3(s.x-1,0.24,0.28),stone,"trim")
			for i in range(-6,7):
				var post:=face+Vector3(i*2.1,5.71,-2.11)
				p.box(post,Vector3(0.47,1.18,0.29),stone,"trim")
				if p.lod==0 and i%2==0:
					p.beam(post+Vector3(0,-0.88,0),post+Vector3(0,-2.68,2.11),0.31,stone)
					p.box(post+Vector3(0,-0.23,-0.42),Vector3(2.94,0.61,0.68),OAK,"trim")
					p.box(post+Vector3(0,0.19,-0.42),Vector3(2.88,0.37,0.65),"b73449","trim")
		"wintergarden":
			if p.lod==2:return
			for hand:int in HANDS:
				var bay:=face+Vector3(hand*8.6,0,-1.26)
				p.tag(name_id+"sunroom%d"%hand,"glass")
				p.box(bay+Vector3.UP*2.13,Vector3(8.6,4.26,2.56),GLASS,"glass")
				p.shape("wedge",bay+Vector3.UP*5,Vector3(9.03,1.48,2.74),tile,"trim")
				if p.lod==0:
					p.box(bay+Vector3.UP*0.54,Vector3(8.91,1.08,2.84),stone)
					for i in range(-3,4):
						p.box(bay+Vector3(i*1.42,2.68,-1.29),Vector3(0.16,3.25,0.24),stone,"trim")
	if p.lod==0:
		p.tag(name_id+"entry","wood")
		_door(p,face,stone,tile,-1)

static func _door(p:RefCounted,face:Vector3,trim:String,paint:String,hand:int)->void:
	var door:=face+Vector3(0,1.63,hand*0.52)
	p.box(door,Vector3(2.84,3.26,0.44),trim)
	p.box(door+Vector3.BACK*hand*0.28,Vector3(2.19,3.24,0.23),paint,"trim")
	p.box(door+Vector3(0,0.68,hand*0.42),Vector3(1.71,1.13,0.16),GLASS,"trim")
	p.box(door+Vector3(0,-0.75,hand*0.42),Vector3(1.76,1,0.12),IRON,"trim")
	p.box(door+Vector3(0.78,-0.18,hand*0.51),Vector3(0.25,0.25,0.23),BRASS,"trim")
	p.box(door+Vector3(0,1.78,hand*0.13),Vector3(3.43,0.36,1.2),trim,"trim")
	for side:int in HANDS:
		var lamp:=door+Vector3(side*1.86,0.89,0)
		p.box(lamp,Vector3(0.47,0.94,0.52),IRON,"trim")
		p.box(lamp+Vector3.BACK*hand*0.19,Vector3(0.34,0.64,0.36),LAMP,"glow")

# The second row faces its original courtyard. Give the opposite, road-facing wall
# a separate street address without moving the footprint or the saved front bays.
static func south(p:RefCounted,h:Dictionary,c:Vector3,s:Vector3)->void:
	if p.district==7 or h.get("open_site",false):return
	var face:=c+Vector3.BACK*s.z*0.5
	var prefix:String=h.id+":"+str(c)+"/south"
	var trim:String=h.palette[1]
	var tile:String=h.palette[2]
	var wide:bool=p.district in [0,4]
	var width:=13.0 if wide else 9.2
	# Keep clear of the service wing, fire escape and the planted verge.
	if h.get("wing",false) or h.get("attachment",0)==2:width=6.9 if wide else 4.3
	var space:=AABB(face-Vector3(width*0.5,0,0),Vector3(width,5.25,2.1))
	if not p.nav.clear(space):return
	p.nav.reserve("south_entry",space)
	p.tag(prefix,"steel")
	if p.district==4:
		p.box(face+Vector3(0,2.21,0.28),Vector3(width,4.42,0.56),IRON)
		for y in 7:
			p.box(face+Vector3(0,0.3+y*0.57,0.61),Vector3(width-1,0.52,0.15),trim if y!=4 else GLASS,"trim")
		for side:int in HANDS:
			var guard:=face+Vector3(side*(width*0.5-0.31),0,1.21)
			p.box(guard+Vector3.UP*0.73,Vector3(0.53,1.46,0.58),IRON)
			for j in 3:p.box(guard+Vector3.UP*(0.37+j*0.43),Vector3(0.57,0.19,0.64),"ffba29","trim")
		p.box(face+Vector3(0,4.52,0.94),Vector3(width,0.37,1.96),tile,"trim")
		return
	_door(p,face,trim,tile,1)
	if width<6:return
	if p.district in [2,3]:
		# Handsome twin stoops, with a different stone and door colour per lot.
		for j in 2:
			p.box(face+Vector3(0,0.11+0.22*j,1.4-0.33*j),Vector3(4.5-0.64*j,0.22,1.34-0.62*j),trim)
		for side:int in HANDS:
			var pot:=face+Vector3(side*3.1,0,0.79)
			p.box(pot+Vector3.UP*0.53,Vector3(1.22,1.06,1.23),tile)
			p.box(pot+Vector3.UP*1.68,Vector3(1.09,1.24,1.1),"285c46","trim")
			p.box(pot+Vector3.UP*2.53,Vector3(0.69,0.46,0.7),"557936","trim")
		return
	var enamel:String=h.get("accent",h.get("enamel",tile))
	var cap:=face+Vector3(0,4.07,0.94)
	p.box(cap,Vector3(width,0.36,1.96),enamel,"trim")
	p.box(cap+Vector3(0,-0.17,0.91),Vector3(width,0.16,0.24),LAMP,"glow")
	for side:int in HANDS:
		var bay:=face+Vector3(side*(width*0.25+1.12),1.84,0.36)
		var pane:=width*0.5-2.32
		p.box(bay,Vector3(pane,3.68,0.45),IRON,"trim")
		p.box(bay+Vector3.BACK*0.26,Vector3(pane-0.46,2.79,0.18),GLASS,"glass")
		p.box(bay+Vector3.BACK*0.37,Vector3(0.11,2.84,0.13),trim,"trim")
		p.box(bay+Vector3(0,0.71,0.37),Vector3(pane,0.17,0.19),trim,"trim")

# Use the shared 0.022 paint strip thickness so picks pass through to the pad.
static func promenade(p:RefCounted,seed_id:int)->void:
	var tint:String=["395164","924635","70544c","d3b88a","4d5458","527d42","585961","31667d"][p.district]
	for hand:int in HANDS:
		for i in 8:
			var at:=Vector3(19.75+i*11.5,0.044,60+hand*41.51)
			p.box(at,Vector3(11.48,0.022,1.43),tint,"trim")
			if p.district==4:
				for k in 3:p.box(at+Vector3(k*1.26-1.26,0.009,0),Vector3(0.46,0.022,1.21),"e2a947","trim",0.58)
			elif p.district in [0,1]:
				p.box(at+Vector3.UP*0.009,Vector3(11.48,0.022,0.19),IVORY,"trim")
				p.box(at+Vector3.UP*0.018,Vector3(0.97,0.022,0.97),BRASS if (seed_id+i)%2 else IVORY,"trim",PI/4)
			else:
				for offset:int in HANDS:
					p.box(at+Vector3(0,0.009,offset*0.54),Vector3(11.48,0.022,0.16),IVORY,"trim")
