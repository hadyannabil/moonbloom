extends RefCounted
const MOONLIGHT_GROWTH_BONUS: int = 10
const Pots = preload("res://godot/gameplay/pot_catalog.gd")
const Pruning = preload("res://godot/gameplay/pruning_system.gd")

func moonlight_reason(plant, day: int, nighttime: bool) -> String:
	if plant == null: return "Select a Moonflower."
	if plant.species.species_id != "moonflower": return "Moonflower only."
	if not nighttime: return "Available at Nighttime."
	if plant.last_moonlight_day == day: return "Moonlight Care already used today."
	if plant.stage() == "mature": return "Mature · ready to sell."
	if plant.is_critical(): return "Recover Health before Moonlight Care."
	return ""


func water(plant, day: int) -> String:
	if plant.last_watered_day == day:
		return "Already watered today. Try again tomorrow."
	plant.water += 30
	plant.last_watered_day = day
	return ""

func update_day(plant, light: String, ending_day: int) -> bool:
	if plant.last_updated_day >= ending_day:
		return false
	plant.last_updated_day = ending_day
	var was_mature: bool = plant.stage() == "mature"
	var pot: Dictionary = Pots.get_pot(plant.pot_id)
	plant.water -= pot.loss
	var ideal_water: bool = plant.water >= plant.species.water_min and plant.water <= plant.species.water_max
	var ideal_light: bool = light in plant.species.ideal_lights
	if ideal_water and ideal_light:
		plant.health += 8 + pot.recovery
	else:
		if not ideal_water:
			plant.health -= 6
		if not ideal_light:
			plant.health -= 4
	var environmental_stress: bool = not ideal_water or not ideal_light
	Pruning.new().daily(plant, environmental_stress, was_mature)
	# Recovery is evaluated before growth, so a critical plant can resume
	# growth on the same day it recovers above zero in suitable conditions.
	if plant.health > 0:
		var increment: int = ceili(100.0 / plant.species.healthy_days_to_mature) if ideal_water and ideal_light else 10
		plant.growth += increment
		if plant.species.species_id == "moonflower" and plant.last_moonlight_day == ending_day:
			plant.growth += MOONLIGHT_GROWTH_BONUS
	return true
