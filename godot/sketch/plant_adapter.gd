extends "res://sketch_v3/animations/PlantVisual.gd"
const Art = preload("res://godot/sketch/skin.gd")
var floor_y: float = 0.0
var data
var initialized: bool = false
var night_material: ShaderMaterial

func set_night(value: bool) -> void:
	super.set_night(value)
	if not is_instance_valid(plant):return
	if night_material == null:
		night_material = ShaderMaterial.new()
		night_material.shader = preload("res://godot/sketch/plant_night_glow.gdshader")
		plant.material = night_material
	var hues := {"Moonflower":Color("d893ff"), "Mossbell":Color("b2ffc7"), "Sunbud":Color("ffe48b"), "Stardew_Fern":Color("b3cfff"), "Crystal_Orchid":Color("cfb5ff"), "Aurora_Vine":Color("b8ffea")}
	night_material.set_shader_parameter("strength", 1.0 if value and species in hues else 0.0)
	night_material.set_shader_parameter("glow_color", hues.get(species, Color.WHITE))

func setup(plant_data, floor_position: Vector2, visual_scale: float, nighttime: bool) -> void:
	data = plant_data
	floor_y = floor_position.y
	position.x = floor_position.x
	scale = Vector2.ONE * visual_scale
	if not initialized:
		species = Art.species_art(data.species.species_id)
		growth_stage = data.stage().capitalize()
		pot_type = data.pot_id.capitalize()
		damaged = data.damaged_leaves
		overgrown = data.overgrown
		initialized = true
		refresh()
	if not busy:
		if growth_stage != data.stage().capitalize():
			grow_to(data.stage().capitalize())
		else:
			damaged = data.damaged_leaves
			overgrown = data.overgrown
			pot_type = data.pot_id.capitalize()
			refresh()
	set_night(nighttime)
	queue_redraw()
	position.y = floor_y - floor_offset() * scale.y

func _process(delta: float) -> void:
	super._process(delta)
	position.y = floor_y - floor_offset() * scale.y
	# Overgrowth is a GP03 condition for all species. Its detachable side shoot
	# uses the supplied reusable V3 overlay; model gates remain in GameSession.
	if is_instance_valid(over): over.visible = overgrown

func _draw() -> void:
	# Contact shadow is a separate runtime layer beneath the unchanged pot art.
	var points := PackedVector2Array()
	for i in range(40):
		var angle := TAU * float(i) / 40.0
		points.append(Vector2(cos(angle)*148.0, floor_offset()+sin(angle)*18.0-2.0))
	draw_colored_polygon(points, Color(0.18,0.10,0.19,0.24 if night else 0.20))
