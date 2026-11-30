extends RefCounted
const IDS = ["clay", "ceramic", "moss"]
const DATA = {
	"clay": {"name":"Clay", "price":8, "loss":15, "recovery":0, "effect":"Standard · Water loss 15/day", "path":"res://sketch_v3/pots/Clay_Pot.png"},
	"ceramic": {"name":"Ceramic", "price":35, "loss":15, "recovery":0, "effect":"Cosmetic · Water loss 15/day", "path":"res://sketch_v3/pots/Ceramic_Pot.png"},
	"moss": {"name":"Moss", "price":55, "loss":10, "recovery":0, "effect":"Water loss 10/day (saves 5)", "path":"res://sketch_v3/pots/Moss_Pot.png"}
}
static func get_pot(id: String) -> Dictionary:
	return DATA.get(id, DATA.clay)
