extends RefCounted

const COLORS := [
	["305674","284455","856047","46677d","526784","ae8664","206468","732e3d"],
	["912d2c","768037","366288","18604b","bf844f","b25432","107674","e2a138"],
	["a74630","733529","ac794e","cab582","507962","4a6886"],
	["d8bf91","decfb1","73938b","ae915d","45687a"],
	["893f30","525364","ac5023","2b4964","646b3d","703f33"],
	["35744a","637f38"],
	["305675","294245","9b653a","864534"],
	["2b5872","904d29","306963","485879","ab723d"]
]

static func wall(district:int,seed_id:int) -> String:
	var hues:Array=COLORS[district]
	return hues[posmod(seed_id,hues.size())]
