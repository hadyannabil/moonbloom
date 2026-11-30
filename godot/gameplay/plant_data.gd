extends RefCounted

var id: String
var species: Resource
var source: String = "seed"
var problem_tag: String = ""
var pot_id: String = "clay"
var slot: int
var health: int = 100:
	set(value):
		health = clampi(value, 0, 100)
var water: int = 50:
	set(value):
		water = clampi(value, 0, 100)
var growth: int = 0:
	set(value):
		growth = clampi(value, 0, 100)
var last_watered_day: int = -1
var last_updated_day: int = 0
var last_pruned_day: int = -99
var last_repotted_day: int = -1
var damaged_leaves: bool = false
var overgrown: bool = false
var mature_days: int = 0
var groomed: bool = false
# A stage can earn quality only once, even after stress removes it.
var pruning_quality_stages: Dictionary = {}

func pruning_note() -> String:
	if damaged_leaves and overgrown: return "Prune: damaged + overgrown"
	if damaged_leaves: return "Prune: damaged leaves"
	if overgrown: return "Prune: overgrown"
	return "Groomed · +10% sale value" if groomed else "Leaves tidy · no prune needed"

var last_moonlight_day: int = -1

func stage() -> String:
	if growth >= 100:
		return "mature"
	if growth >= 40:
		return "growing"
	return "seedling"

func is_critical() -> bool:
	return health == 0

func health_condition() -> String:
	if health >= 80: return "Healthy"
	if health >= 40: return "Recovering"
	return "Critical"

func status(_light: String) -> String:
	return health_condition()

func environment_condition(light: String) -> String:
	var notes: Array[String] = []
	if water < species.water_min: notes.append("Needs water")
	elif water > species.water_max: notes.append("Too wet")
	if not light in species.ideal_lights: notes.append("Wrong light")
	return "Water & light ideal" if notes.is_empty() else " · ".join(notes)

func rescue_status(light: String) -> String:
	if source != "rescue": return "Not Applicable"
	return "Active Issue" if problem_active(light) else "Resolved"

func pruning_status() -> String:
	if damaged_leaves and overgrown: return "Damaged Leaves · Overgrown"
	if damaged_leaves: return "Damaged Leaves"
	if overgrown: return "Overgrown"
	return "Normal"

func problem_active(light: String) -> bool:
	match problem_tag:
		"dehydrated": return water < species.water_min
		"overwatered": return water > species.water_max
		"light_stress": return not light in species.ideal_lights
	return false

func rescue_note(light: String) -> String:
	if source != "rescue": return "Healthy starter · no rescue issue"
	if not problem_active(light): return "Issue resolved · Health %d%%" % health
	match problem_tag:
		"dehydrated": return "Dry leaves · water is low"
		"overwatered": return "Soggy soil · avoid watering"
		"light_stress": return "Faded leaves · needs correct light"
	return ""
