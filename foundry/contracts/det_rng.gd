class_name DetRng
extends RefCounted

static func seed_for(world_seed:int, district:int, id:String, salt:String) -> int:
	return JSON.stringify([world_seed,district,id,salt]).hash()

static func stream(world_seed:int, district:int, id:String, salt:String) -> RandomNumberGenerator:
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_for(world_seed,district,id,salt)
	return rng
