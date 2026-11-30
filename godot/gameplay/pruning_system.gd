extends RefCounted
const OVERGROWN_DAYS: int = 3

func reason(plant, _day: int) -> String:
	if plant == null: return "Choose a plant."
	if not plant.damaged_leaves and not plant.overgrown: return "No pruning needed."
	return ""

func apply(plant, day: int) -> String:
	var error := reason(plant,day)
	if not error.is_empty(): return error
	var stage: String = plant.stage()
	if plant.overgrown and not plant.pruning_quality_stages.has(stage):
		plant.pruning_quality_stages[stage] = true
		plant.groomed = true
	plant.last_pruned_day = day
	plant.damaged_leaves = false
	plant.overgrown = false
	plant.mature_days = 0
	return ""

func daily(plant, environmental_stress: bool, was_mature: bool) -> void:
	if environmental_stress:
		plant.damaged_leaves = true
		plant.groomed = false
	if was_mature:
		plant.mature_days += 1
		if plant.mature_days >= OVERGROWN_DAYS:
			plant.overgrown = true
			plant.groomed = false
