extends RefCounted
const Catalog = preload("res://godot/gameplay/species_catalog.gd")
const PROBLEMS = ["dehydrated", "overwatered", "light_stress"]
var epoch: int = -1
var offers: Array[Dictionary] = []

func refresh(day: int) -> void:
	var next_epoch := floori((day - 1) / 2.0)
	if next_epoch == epoch: return
	epoch = next_epoch
	offers.clear()
	var ids: Array = ["dewdrop_fern", "sunbud", ["dewdrop_fern", "moonflower", "emberleaf", "mossbell", "stardew_fern", "crystal_orchid", "aurora_vine"][epoch % 7]]
	for index in range(3):
		var species = Catalog.get_species(ids[index])
		var problem: String = PROBLEMS[(index + epoch) % 3]
		var water: int = species.seed_water()
		if problem == "dehydrated": water = maxi(0, species.water_min - 20)
		if problem == "overwatered": water = mini(100, species.water_max + 25)
		offers.append({"id":"rescue_%d_%d" % [epoch, index], "species_id":ids[index],
			"problem":problem, "health":[45, 40, 50][index], "water":water, "growth":40, "sold":false})

func find_offer(id: String) -> Dictionary:
	for offer in offers:
		if offer.id == id: return offer
	return {}

func reason(kind: String, id: String, economy, plants) -> String:
	var species_id := id
	if kind == "rescue":
		var offer := find_offer(id)
		if offer.is_empty(): return "Rescue offer expired or invalid."
		if offer.sold: return "Rescue stock sold out."
		species_id = offer.species_id
	elif kind != "seed":
		return "Invalid shop item."
	var species = Catalog.get_species(species_id)
	if species == null: return "Invalid species."
	if economy.reputation < species.unlock_reputation:
		return "Locked · Reputation %d required" % species.unlock_reputation
	var cost: int = species.rescue_price if kind == "rescue" else species.seed_price
	if economy.coins < cost: return "Insufficient Coins · need %d C" % cost
	if not plants.has_empty_slot(): return "Greenhouse full · sell a mature plant"
	return ""

func next_refresh_day() -> int:
	return epoch * 2 + 3

static func diagnosis_text(problem: String) -> String:
	match problem:
		"dehydrated": return "Dry leaves · Water is low"
		"overwatered": return "Soggy soil · Avoid watering"
		"light_stress": return "Faded leaves · Needs correct light"
	return "Healthy starter · No rescue issue"
