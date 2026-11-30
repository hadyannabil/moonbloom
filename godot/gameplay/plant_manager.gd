extends RefCounted

const PlantData = preload("res://godot/gameplay/plant_data.gd")
const Catalog = preload("res://godot/gameplay/species_catalog.gd")
var next_id: int = 1
var plants: Dictionary = {}
var slots: Array = []

func load_fixture(fixture: Dictionary) -> void:
	plants.clear()
	slots = fixture.slots.duplicate(true)
	for entry: Dictionary in fixture.plants:
		var plant = PlantData.new()
		plant.id = entry.id
		plant.species = Catalog.get_species(entry.get("species_id", "moonflower"))
		plant.source = entry.get("source", "seed")
		plant.problem_tag = entry.get("problem_tag", "")
		plant.slot = entry.slot
		plant.health = entry.health
		plant.water = entry.water
		plant.growth = entry.growth
		plants[plant.id] = plant

func at_slot(index: int):
	for plant in plants.values():
		if plant.slot == index:
			return plant
	return null

func light_for(plant) -> String:
	return slots[plant.slot].light

func position_for(index: int) -> Vector2:
	var coordinates: Array = slots[index].position
	return Vector2(coordinates[0], coordinates[1])

func move(id: String, target: int) -> String:
	if not plants.has(id):
		return "Select a plant first."
	if target < 0 or target >= slots.size():
		return "Choose a highlighted greenhouse slot."
	var plant = plants[id]
	if plant.slot == target:
		return "Plant is already in this slot."
	if at_slot(target) != null:
		return "That slot is occupied."
	plant.slot = target
	return ""

func remove(id: String) -> bool:
	return plants.erase(id)

func has_empty_slot() -> bool:
	for index in range(slots.size()):
		if at_slot(index) == null: return true
	return false

func spawn(species, source: String, slot_index: int, health: int, water: int, growth: int, problem: String = ""):
	if species == null or slot_index < 0 or slot_index >= slots.size() or at_slot(slot_index) != null:
		return null
	var plant = PlantData.new()
	while plants.has("plant_%06d" % next_id): next_id += 1
	plant.id = "plant_%06d" % next_id
	next_id += 1
	plant.species = species
	plant.source = source
	plant.slot = slot_index
	plant.health = health
	plant.water = water
	plant.growth = growth
	plant.problem_tag = problem
	plant.damaged_leaves = source == "rescue"
	plants[plant.id] = plant
	return plant
