extends Resource
@export var species_id: String = "moonflower"
@export var display_name: String = "Moonflower"
@export var rarity: String = "Magical"
@export var seed_price: int = 38
@export var rescue_price: int = 26
@export var base_price: int = 100
@export var unlock_reputation: int = 12
@export var water_min: int = 35
@export var water_max: int = 70
@export var light_profile: String = "Shade,Indirect"
var ideal_lights: PackedStringArray:
	get:
		return light_profile.split(",")
@export var healthy_days_to_mature: int = 4
@export var sprite_paths: Dictionary = {}
@export var glow_path: String = ""

func seed_water() -> int:
	return mini(water_max, water_min + 30)

func needs_text() -> String:
	return "Water %d–%d · %s · %dd" % [water_min, water_max, "/".join(ideal_lights), healthy_days_to_mature]
