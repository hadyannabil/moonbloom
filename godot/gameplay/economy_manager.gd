extends RefCounted

var coins: int = 100
var reputation: int = 0

func price(plant) -> int:
	if plant == null:
		return 0
	var multiplier := 0.35
	if plant.health >= 80:
		multiplier = 1.0
	elif plant.health >= 60:
		multiplier = 0.8
	elif plant.health >= 40:
		multiplier = 0.6
	return floori(plant.species.base_price * multiplier * (1.10 if plant.groomed else 1.0))

func sell(id: String, plants) -> int:
	var plant = plants.plants.get(id)
	if plant == null or plant.stage() != "mature":
		return 0
	var amount := price(plant)
	# Remove before crediting. Repeated requests for this ID cannot credit again.
	if not plants.remove(id):
		return 0
	coins += amount
	reputation += 3
	return amount

func purchase(plants, species, source: String, slot_index: int, cost: int, health: int, water: int, growth: int, problem: String = ""):
	if cost < 0 or coins < cost:
		return null
	var plant = plants.spawn(species, source, slot_index, health, water, growth, problem)
	if plant == null:
		return null
	coins -= cost
	return plant
