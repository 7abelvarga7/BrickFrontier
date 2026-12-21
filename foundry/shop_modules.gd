extends RefCounted

# Bottom-up tile rows in facade-local coordinates. A dot leaves air.
# Uppercase tokens take the current theme's masonry, trim and enamel.
const INK:={"s":"243649","w":"fff1cf","g":"237841","l":"4b9f4a","t":"008f9b",
	"r":"c91a09","y":"f8bb3d","a":"36aebf","p":"aa7f2e","b":"583927","c":"c870a0"}
const DISPLAYS:=[
	["bbbbbbbbbb","byybyybyyb","..r.ll.c..",".glgglglg.","..g..g.g..",".cy..r.cy."],
	["ssssssssss","wtrwaywtrw","wtrwaywtrw","wwwwwwwwww",".rr..aaa..","..r...a..."],
	["pppppppppp","bwwbbbbwwb","bbbbbbbbbb","wwwwwwwwww",".yy..rr.y.","..y...y..."],
	["tttttttttt","wsaassssaw","wsaassssaw","wwwwwwwwww","..ss..ss..","..aa..aa.."],
	["ssssssssss","sAAsAAsAAs","sAAsAAsAAs","TTTTTTTTTT",".pp..pp..p",".yy..yy..y"],
	["AAAAAAAAAA","TppTppTppT","TysTysTysT","TTTTTTTTTT",".c.aa.rr.y",".r.aa.rr.c"],
	["ssssssssss","swwsswwwss","saasssaass","ssssssssss",".ApA..AaA.",".sss..sss."],
	["bbbbbbbbbb","TbbTMbMTbT","TTTTTTTTTT","bbbyyybbbb",".gggggggg.",".r.yl.c.y."],
	["bbbbbbbbbb","bwwbwwbwwb","bAAbAAbAAb","TTTTTTTTTT",".ay.rw.ya.",".sy.rs.ys."],
	["ssssssssss","sTTTssTTTs","sTTTssTTTs","ssssssssss","yp.yp.yp..","pp.pp.pp.."],
	["pppppppppp","pwwwwwwwwp","pwwwwwwwwp","pppppppppp",".rt.gy.wA.",".rt.gy.wA."],
	["ssssssssss","AAsAAssAAs","TTTTTTTTTT","pyp..b..pp","pyp..b..pp","TTTTTTTTTT"]
]
const DETAILS:={
	"flowers":["MMMMMMMM","TTTTTTTT","ggllgglg","r.c.yy.r"],
	"window":["AAAAAAAA","TaasaaaT","TaasaaaT","TTTTTTTT","..AAAA.."],
	"louvre":["TTTTTTTT","ssssssss","AAAAAAAA","ssssssss","TTTTTTTT"],
	"deco":["...TT...","..TAAT..",".TAyyAT.","TAyyyyAT","TTTTTTTT"],
	"shutter":["TTTTTTTT","AssTTssA","AssTTssA","AssTTssA","TTTTTTTT"],
	"signal":["ssssssss","AAssTTss","AAssTTss","ssssssss"],
	"crest":["TTTTTTTT",".AT..TA.","..ATTA..","...yy..."]
}
const TRADES:={"mill":9,"workshop":4,"service":6,"warehouse":7,"supply":8,
	"jazz":3,"cinema":10,"bank":2,"hangar":9,"shop":5}
static var patterns:Dictionary={}

# Decode once at script initialization. Workers only read the resulting runs.
# Vertically adjacent runs can fuse when they have the same section and depth.
static func _static_init()->void:
	for i in DISPLAYS.size():patterns[i]=compile(DISPLAYS[i],4)
	for key:String in DETAILS:patterns[key]=compile(DETAILS[key])

static func compile(rows:Array,ledge:int=-1)->Array:
	var result:Array=[]
	var last:Dictionary={}
	for y in rows.size():
		var row:String=rows[y]
		assert(row.length()==rows[0].length())
		var current:Dictionary={}
		var x:=0
		while x<row.length():
			var end:=x+1
			while end<row.length() and row[end]==row[x]:end+=1
			var symbol:=row[x]
			if symbol!=".":
				var key:=[x,end,symbol]
				if y!=ledge and last.has(key):
					var run:Array=last[key]
					run[3]+=1
					current[key]=run
				else:
					var run:=[(x+end-row.length())*0.5,y,end-x,1,symbol,0.6 if ledge>=0 and y>=ledge else 1.0]
					result.append(run)
					current[key]=run
			x=end
		last=current
	return result

static func stamp(p:RefCounted,at:Vector3,runs:Array,cell:Vector3,palette:Array,yaw:=0.0,mirror:=1)->void:
	var frame:=Basis(Vector3.UP,yaw)
	for run:Array in runs:
		var swatch:String=run[4]
		var hue:String
		match swatch:
			"M":hue=palette[0]
			"T":hue=palette[1]
			"A":hue=palette[2]
			_:hue=INK[swatch]
		var offset:=Vector3(mirror*run[0],run[1]+run[3]*0.5,0)*cell
		var span:=Vector3(run[2],run[3],run[5])*cell
		p.box(at+frame*offset,span-Vector3(0.012,0.006,0),hue,"trim",yaw)

static func display(p:RefCounted,at:Vector3,style:int,mirror:int,palette:Array=["ba662a","ffefcc","078bc9"])->void:
	stamp(p,at,patterns[posmod(style,DISPLAYS.size())],Vector3(0.5,0.4,0.88),palette,0.0,mirror)
