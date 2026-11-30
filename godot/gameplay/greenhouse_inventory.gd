extends RefCounted
## Counts are unequipped pots only. Equipped pot stays on the plant until swapped/sold.
const Pots = preload("res://godot/gameplay/pot_catalog.gd")
const SHELF_PRICE: int = 110
var pots: Dictionary = {"clay":0,"ceramic":0,"moss":0}
var shelf_owned: bool = false

func purchase_reason(item: String, coins: int) -> String:
	if item in ["rear_table", "small_shelf"]:
		if shelf_owned: return "Already installed · 7 slots"
		return "Need 110 Coins" if coins < SHELF_PRICE else ""
	if not item in Pots.IDS: return "Unknown supply."
	return "Need %d Coins" % Pots.DATA[item].price if coins < Pots.DATA[item].price else ""

func buy(item: String, economy, plants) -> String:
	var reason := purchase_reason(item,economy.coins)
	if not reason.is_empty(): return reason
	if item in ["rear_table", "small_shelf"]:
		if plants.slots.size() != 4: return "Rear table already installed."
		economy.coins -= SHELF_PRICE
		shelf_owned = true
		install_rear_slots(plants)
	else:
		economy.coins -= Pots.DATA[item].price
		pots[item] += 1
	return ""

func repot_reason(plant, target: String, _day: int) -> String:
	if plant == null: return "Select a plant first."
	if not target in Pots.IDS: return "Unknown pot."
	if plant.pot_id == target: return "Already equipped."
	if pots[target] < 1: return "No available pot · buy in Supplies."
	return ""

func repot(plant, target: String, day: int) -> String:
	var reason := repot_reason(plant,target,day)
	if not reason.is_empty(): return reason
	pots[target] -= 1
	pots[plant.pot_id] += 1
	plant.pot_id = target
	plant.last_repotted_day = day
	return ""

# Keep shelf_owned and the small_shelf alias compatible with GP03 callers.
# Slot IDs 4 and 5 retain their original light rules; slot 6 adds Sunny.
static func install_rear_slots(plants) -> void:
	plants.slots.resize(4)
	plants.slots.append({"light":"Indirect","position":[405,434]})
	plants.slots.append({"light":"Shade","position":[585,434]})
	plants.slots.append({"light":"Sunny","position":[762.5,434]})
