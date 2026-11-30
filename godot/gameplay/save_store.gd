extends RefCounted
## Complete GP03 state, committed atomically after model transactions.
const Session = preload("res://godot/gameplay/game_session.gd")
const Catalog = preload("res://godot/gameplay/species_catalog.gd")
const Plant = preload("res://godot/gameplay/plant_data.gd")
const DEFAULT_PATH = "user://moonbloom_save.json"
const FIELDS = ["id", "source", "problem_tag", "pot_id", "slot", "health", "water", "growth", "last_watered_day", "last_updated_day", "last_pruned_day", "last_repotted_day", "damaged_leaves", "overgrown", "mature_days", "groomed", "last_moonlight_day", "pruning_quality_stages"]

static func snapshot(game) -> Dictionary:
	var entries: Array = []
	for p in game.plants.plants.values():
		var entry := {"species_id":p.species.species_id}
		for key in FIELDS: entry[key] = p.get(key)
		entries.append(entry)
	return {"version":1, "day":game.days.day, "phase":int(game.days.phase),
		"coins":game.economy.coins, "reputation":game.economy.reputation,
		"rear_table_owned":game.inventory.shelf_owned, "pots":game.inventory.pots.duplicate(),
		"plants":entries, "next_id":game.plants.next_id,
		"shop_epoch":game.shop.epoch, "shop_offers":game.shop.offers.duplicate(true)}

static func save_game(game, path: String = DEFAULT_PATH) -> String:
	if game.days.busy or game.action_busy or not game.purchase_intent.is_empty(): return "Finish the current action before saving."
	var f := FileAccess.open(path+".tmp", FileAccess.WRITE)
	if f == null: return "Could not save greenhouse."
	f.store_string(JSON.stringify(snapshot(game), "\t"))
	f.flush()
	var error := f.get_error()
	f.close()
	if error != OK: return "Could not save greenhouse."
	var absolute := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(path+".bak"): DirAccess.remove_absolute(absolute+".bak")
		if DirAccess.rename_absolute(absolute, absolute+".bak") != OK: return "Could not back up greenhouse."
	if DirAccess.rename_absolute(absolute+".tmp", absolute) != OK:
		if FileAccess.file_exists(path+".bak"): DirAccess.rename_absolute(absolute+".bak", absolute)
		return "Could not save greenhouse."
	return ""

static func load_game(game, path: String = DEFAULT_PATH) -> String:
	if not FileAccess.file_exists(path) and not FileAccess.file_exists(path+".bak"): return ""
	for candidate in [path, path+".bak"]:
		if not FileAccess.file_exists(candidate): continue
		var parser := JSON.new()
		if parser.parse(FileAccess.get_file_as_string(candidate)) != OK: continue
		var data = parser.data
		if data is Dictionary and restore(game, data): return ""
	return "Save unreadable · restart to begin a new greenhouse"

static func restore(game, data: Dictionary) -> bool:
	# Validate into a separate session before touching the active greenhouse.
	if data.get("version",0) != 1: return false
	for key in ["day", "phase", "coins", "reputation", "next_id", "shop_epoch"]:
		if not data.get(key) is float and not data.get(key) is int: return false
		if float(data[key]) != floorf(float(data[key])): return false
	if data.day < 1 or not int(data.phase) in [0,1] or data.coins < 0 or data.reputation < 0 or data.next_id < 1: return false
	var owned = data.get("rear_table_owned", data.get("shelf_owned", false))
	if not owned is bool or not data.get("pots") is Dictionary or not data.get("plants") is Array: return false
	var fresh = Session.new()
	for key in ["clay", "ceramic", "moss"]:
		var count = data.pots.get(key)
		if not count is float and not count is int: return false
		if count < 0 or float(count) != floorf(float(count)): return false
		fresh.inventory.pots[key] = int(count)
	fresh.inventory.shelf_owned = owned
	if owned: fresh.inventory.install_rear_slots(fresh.plants)
	fresh.plants.plants.clear()
	var used: Array = []
	for entry in data.plants:
		if not entry is Dictionary or not entry.get("id") is String or entry.id.is_empty(): return false
		if not entry.get("species_id") in Catalog.IDS or not entry.get("pot_id") in ["clay","ceramic","moss"]: return false
		if fresh.plants.plants.has(entry.id): return false
		var p = Plant.new()
		for key in FIELDS:
			if not entry.has(key): return false
			var expected := typeof(p.get(key))
			if expected == TYPE_INT:
				if not entry[key] is float and not entry[key] is int: return false
				if float(entry[key]) != floorf(float(entry[key])): return false
				p.set(key, int(entry[key]))
			elif expected == TYPE_DICTIONARY:
				if not entry[key] is Dictionary: return false
				# JSON object keys are strings; stage quality keys are strings too.
				p.set(key, entry[key].duplicate(true))
			else:
				if typeof(entry[key]) != expected: return false
				p.set(key, entry[key])
		if p.slot < 0 or p.slot >= fresh.plants.slots.size() or p.slot in used: return false
		used.append(p.slot)
		p.species = Catalog.get_species(entry.species_id)
		fresh.plants.plants[p.id] = p
	if not data.get("shop_offers") is Array or data.shop_offers.size() != 3: return false
	# Offers are deterministic per day. Retain only their sold flags.
	fresh.shop.refresh(int(data.day))
	if fresh.shop.epoch != int(data.shop_epoch): return false
	for i in range(3):
		var offer = data.shop_offers[i]
		if not offer is Dictionary or offer.get("id") != fresh.shop.offers[i].id or not offer.get("sold") is bool: return false
		fresh.shop.offers[i].sold = offer.sold
	fresh.days.day = int(data.day)
	fresh.days.phase = int(data.phase)
	fresh.economy.coins = int(data.coins)
	fresh.economy.reputation = int(data.reputation)
	fresh.plants.next_id = int(data.next_id)
	game.plants = fresh.plants
	game.inventory = fresh.inventory
	game.days = fresh.days
	game.economy = fresh.economy
	game.shop = fresh.shop
	game.purchase_intent.clear()
	game.action_busy = false
	return true
