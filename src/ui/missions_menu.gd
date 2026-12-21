extends Control
const Layout:=preload("res://src/ui/hud_layout.gd")
const Style:=preload("res://src/ui/launchpad.gd")
var missions:RefCounted
var selected:=0
var buttons:Array[Button]=[]
var detail:=Label.new()

func _ready()->void:
	get_viewport().size_changed.connect(_resize)
	_resize()
	var deck:=Panel.new()
	add_child(deck)
	Layout.center_box(deck,Vector2(1550,810))
	deck.add_theme_stylebox_override("panel",Style.plate(Color("102746")))
	var title:=Label.new()
	title.text="MISSION CONTROL     /     Choose a contract"
	title.position=Vector2(56,44)
	title.add_theme_font_size_override("font_size",34)
	title.add_theme_color_override("font_color",Style.SUN)
	deck.add_child(title)
	var cards:Array[Dictionary]=missions.get_cards()
	for i in cards.size():
		var b:=Button.new()
		b.position=Vector2(56,155+i*133)
		b.size=Vector2(610,107)
		b.add_theme_font_size_override("font_size",24)
		b.add_theme_stylebox_override("normal",Style.plate(Color("1d5185")))
		b.add_theme_stylebox_override("hover",Style.plate(Color("2968ac")))
		b.text=("%02d   "%[i+1])+str(cards[i].title)+("   ✓" if cards[i].completed else "")
		b.pressed.connect(_choose.bind(i))
		b.focus_entered.connect(_preview.bind(i))
		deck.add_child(b)
		buttons.append(b)
		if cards[i].active:selected=i
	detail.position=Vector2(732,155)
	detail.size=Vector2(748,580)
	detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	detail.add_theme_font_size_override("font_size",23)
	detail.add_theme_constant_override("line_spacing",10)
	deck.add_child(detail)
	var help:=Label.new()
	help.position=Vector2(56,730)
	help.text="Click / A   Track mission          X   Scan in the field          J / Esc / B   Close"
	help.add_theme_font_size_override("font_size",21)
	deck.add_child(help)
	buttons[selected].grab_focus()
	_preview(selected)

func _resize()->void:Layout.fit(self)

func _choose(i:int)->void:
	var cards:Array[Dictionary]=missions.get_cards()
	missions.set_active(cards[i].id)
	_preview(i)

func _preview(i:int)->void:
	var card:Dictionary=missions.get_cards()[i]
	detail.text=("TRACKING" if card.active else "AVAILABLE")+"     /     "+str(card.title)+"\n\n"+str(card.summary)+"\n\n"
	for step:String in card.steps:detail.text+="•   "+step+"\n"
	detail.text+="\n"+str(card.hint)+"\n\nRaw %d     Star-Fuel %d     Refinery %d%%"%[card.fuel_raw,card.fuel_refined,roundi(card.refinery_pct*100)]

func _draw()->void:draw_rect(Rect2(Vector2.ZERO,size),Color("071529e9"))
