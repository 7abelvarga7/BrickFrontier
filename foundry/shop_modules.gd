extends RefCounted

# A row is a left-to-right run of ten half-stud tiles. Empty cells are air.
# Identical neighbours share one brick. Each display stays in the shop's batch.
# Swatches from the uploaded all_downloads/colors.csv.
const INK:={"s":"243649","w":"fff1cf","g":"237841","l":"4b9f4a","t":"008f9b",
	"r":"c91a09","y":"f8bb3d","a":"36aebf","p":"aa7f2e","b":"583927","c":"c870a0"}
const DISPLAYS:=[
	["bbbbbbbbbb","byybyybyyb","..r.ll.c..",".glgglglg.","..g..g.g..",".cy..r.cy."],
	["ssssssssss","wtrwaywtrw","wtrwaywtrw","wwwwwwwwww",".rr..aaa..","..r...a..."],
	["pppppppppp","bwwbbbbwwb","bbbbbbbbbb","wwwwwwwwww",".yy..rr.y.","..y...y..."],
	["tttttttttt","wsaassssaw","wsaassssaw","wwwwwwwwww","..ss..ss..","..aa..aa.."]
]

static func display(p:RefCounted,at:Vector3,style:int,mirror:int)->void:
	var rows:Array=DISPLAYS[posmod(style,DISPLAYS.size())]
	for y in rows.size():
		var row:String=rows[y]
		var x:=0
		while x<row.length():
			var end:=x+1
			while end<row.length() and row[end]==row[x]: end+=1
			if row[x]!=".":
				var depth:=0.88 if y<4 else 0.53
				var offset:=Vector3(mirror*(x+end-row.length())*0.25,0.2+0.4*y,0)
				p.box(at+offset,Vector3(0.5*(end-x)-0.012,0.394,depth),INK[row[x]],"trim")
			x=end
