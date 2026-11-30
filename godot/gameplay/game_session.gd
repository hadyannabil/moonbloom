extends RefCounted

signal changed
const Plants = preload("res://godot/gameplay/plant_manager.gd")
const Care = preload("res://godot/gameplay/care_system.gd")
const Days = preload("res://godot/gameplay/day_manager.gd")
const Economy = preload("res://godot/gameplay/economy_manager.gd")
const Shop = preload("res://godot/gameplay/shop_manager.gd")
const Inventory = preload("res://godot/gameplay/greenhouse_inventory.gd")
const Pruning = preload("res://godot/gameplay/pruning_system.gd")
var inventory = Inventory.new()
var pruning = Pruning.new()
var action_busy: bool = false
var shop = Shop.new()
var purchase_intent: Dictionary = {}
var next_intent: int = 1
var plants = Plants.new()
var care = Care.new()
var days = Days.new()
var economy = Economy.new()

func _init(legacy: bool = false) -> void:
	var fixture: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://godot/gameplay/prototype_fixture.json" if legacy else "res://godot/gameplay/new_game_fixture.json"))
	plants.load_fixture(fixture)
	days.day = fixture.starting_day
	economy.coins = fixture.starting_coins
	economy.reputation = fixture.get("starting_reputation", 0)
	shop.refresh(days.day)

func water(id: String) -> String:
	if days.busy or action_busy or not purchase_intent.is_empty():
		return "Wait for the next day."
	var plant = plants.plants.get(id)
	if plant == null:
		return "Choose a plant."
	var error: String = care.water(plant, days.day)
	if error.is_empty():
		changed.emit()
	return error

func move(id: String, target: int) -> String:
	if days.busy or action_busy or not purchase_intent.is_empty():
		return "Wait for the next day."
	var error: String = plants.move(id, target)
	if error.is_empty():
		changed.emit()
	return error

func moonlight_care(id: String) -> String:
	if days.busy or action_busy or not purchase_intent.is_empty(): return "Finish the current action first."
	var plant = plants.plants.get(id)
	var error: String = care.moonlight_reason(plant, days.day, days.is_night())
	if not error.is_empty(): return error
	plant.last_moonlight_day = days.day
	changed.emit()
	return ""

func begin_night() -> bool:
	if action_busy or not purchase_intent.is_empty() or not days.begin_night(): return false
	changed.emit()
	return true

func commit_night() -> bool:
	if not days.commit_night(): return false
	changed.emit()
	return true

func begin_day() -> bool:
	if action_busy or not purchase_intent.is_empty(): return false
	if not days.begin():
		return false
	changed.emit()
	return true

func commit_day() -> bool:
	if not days.commit(plants, care):
		return false
	shop.refresh(days.day)
	changed.emit()
	return true

func finish_day() -> void:
	days.finish()
	changed.emit()

func sell(id: String) -> int:
	if days.busy or action_busy or not purchase_intent.is_empty():
		return 0
	var plant = plants.plants.get(id)
	var returned_pot: String = plant.pot_id if plant != null else ""
	var amount: int = economy.sell(id, plants)
	if amount > 0:
		inventory.pots[returned_pot] += 1
	if amount > 0:
		changed.emit()
	return amount

func begin_purchase(kind: String, item: String) -> Dictionary:
	if days.busy or action_busy: return {"error":"Wait for the next day."}
	if not purchase_intent.is_empty(): return {"error":"Choose a slot or press Esc first."}
	var error := ""
	if kind == "aid":
		if not aid_available(): error = "Starter aid is only for an empty greenhouse below 12 Coins."
	else:
		error = shop.reason(kind, item, economy, plants)
	if not error.is_empty(): return {"error":error}
	purchase_intent = {"token":next_intent, "kind":kind, "item":item}
	next_intent += 1
	return purchase_intent.duplicate()

func cancel_purchase() -> void:
	purchase_intent.clear()

func aid_available() -> bool:
	return plants.plants.is_empty() and economy.coins < Shop.Catalog.get_species("dewdrop_fern").seed_price

func complete_purchase(token: int, slot_index: int) -> Dictionary:
	if days.busy or action_busy: return {"error":"Wait for the next day."}
	if purchase_intent.is_empty() or purchase_intent.token != token:
		return {"error":"Purchase cancelled or already completed."}
	if slot_index < 0 or slot_index >= plants.slots.size(): return {"error":"Invalid slot."}
	if plants.at_slot(slot_index) != null: return {"error":"Slot occupied · choose an empty slot."}
	var kind: String = purchase_intent.kind
	var item: String = purchase_intent.item
	if kind != "aid":
		var error: String = shop.reason(kind, item, economy, plants)
		if not error.is_empty(): return {"error":error}
	elif not aid_available():
		return {"error":"Starter aid no longer needed."}
	var offer: Dictionary = shop.find_offer(item) if kind == "rescue" else {}
	var species = Shop.Catalog.get_species(offer.species_id if kind == "rescue" else "dewdrop_fern" if kind == "aid" else item)
	var cost: int = species.rescue_price if kind == "rescue" else 0 if kind == "aid" else species.seed_price
	var health: int = offer.health if kind == "rescue" else 90
	var water: int = offer.water if kind == "rescue" else species.seed_water()
	var plant = economy.purchase(plants, species, "rescue" if kind == "rescue" else "seed", slot_index, cost,
		health, water, 40 if kind == "rescue" else 0, offer.problem if kind == "rescue" else "")
	if plant == null: return {"error":"Purchase could not be completed."}
	if kind == "rescue": offer.sold = true
	purchase_intent.clear()
	changed.emit()
	return {"error":"", "plant_id":plant.id, "cost":cost}

func buy_supply(item: String) -> String:
	if days.busy or action_busy or not purchase_intent.is_empty(): return "Finish the current action first."
	var error: String = inventory.buy(item,economy,plants)
	if error.is_empty(): changed.emit()
	return error

func prune(id: String) -> String:
	if days.busy or action_busy or not purchase_intent.is_empty(): return "Finish the current action first."
	var error: String = pruning.apply(plants.plants.get(id),days.day)
	if error.is_empty(): changed.emit()
	return error

func repot(id: String, pot_id: String) -> String:
	if days.busy or action_busy or not purchase_intent.is_empty(): return "Finish the current action first."
	var error: String = inventory.repot(plants.plants.get(id),pot_id,days.day)
	if error.is_empty(): changed.emit()
	return error
