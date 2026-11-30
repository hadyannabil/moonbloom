extends Node2D
## Reusable visual-only rig. Connect these calls to your gameplay model.
signal care_finished(action: String)
signal soil_contact
const STAGES = ["Seedling", "Growing", "Mature"]
const POTS = ["Clay", "Ceramic", "Moss"]
@export var species: String = "Moonflower"
@export_enum("Seedling", "Growing", "Mature") var growth_stage: String = "Mature"
@export_enum("Clay", "Ceramic", "Moss") var pot_type: String = "Clay"
@export var idle_enabled: bool = true
var damaged: bool = false
var overgrown: bool = false
var night: bool = false
var busy: bool = false
var elapsed: float = 0.0
var pivot: Node2D
var pot: Sprite2D
var plant: Sprite2D
var damage: Sprite2D
var over: Sprite2D
var glow: Sprite2D
var wet: Sprite2D
var active_tween: Tween

func _ready() -> void:
	pot = artwork("", self)
	wet = artwork("effects/Wet_Soil.png", self)
	wet.position = Vector2(-170, -28)
	wet.scale = Vector2(0.88, 0.55)
	wet.modulate.a = 0.0
	glow = artwork("effects/Glow_Lunar.png", self)
	glow.position = Vector2(-370, -650)
	glow.scale = Vector2(2.9, 2.9)
	glow.z_index = 0
	move_child(glow,0)
	pivot = Node2D.new()
	add_child(pivot)
	plant = artwork("", pivot)
	damage = artwork("", pivot)
	over = artwork("", pivot)
	refresh()

func artwork(path: String, parent: Node) -> Sprite2D:
	var s := Sprite2D.new()
	s.centered = false
	if not path.is_empty():
		s.texture = load("res://sketch_v3/" + path)
	parent.add_child(s)
	return s

func refresh() -> void:
	if not is_instance_valid(plant):
		return
	pot.texture = load("res://sketch_v3/pots/%s_Pot.png" % pot_type)
	plant.texture = load("res://sketch_v3/plants/%s/%s_%s.png" % [species, species, growth_stage])
	damage.texture = load("res://sketch_v3/plants/%s/conditions/%s_%s_Damaged.png" % [species, species, growth_stage])
	over.texture = load("res://sketch_v3/plants/Sunbud/conditions/Sunbud_%s_Overgrown.png" % growth_stage)
	for s in [pot, plant, damage, over]:
		s.position = Vector2(-512, -720)
	damage.visible = damaged
	over.visible = overgrown and species == "Sunbud"
	set_night(night)

func floor_offset() -> float:
	return {"Clay":239.0, "Ceramic":232.0, "Moss":146.0}[pot_type]

func set_night(value: bool) -> void:
	night = value
	if not is_instance_valid(plant):
		return
	var tint := Color(0.83, 0.85, 1.0) if night else Color.WHITE
	for s in [pot, plant, damage, over]:
		s.modulate = tint
	glow.visible = night and species in ["Moonflower", "Mossbell", "Stardew_Fern", "Crystal_Orchid", "Aurora_Vine"]
	glow.texture = load("res://sketch_v3/effects/Glow_Mint.png" if species == "Mossbell" else "res://sketch_v3/effects/Glow_Lunar.png")

func _process(delta: float) -> void:
	elapsed += delta
	if idle_enabled and not busy and is_instance_valid(pivot):
		pivot.rotation = sin(elapsed * 1.2) * 0.012
	if is_instance_valid(glow):
		glow.modulate.a = 0.45 + sin(elapsed * 1.5) * 0.10

func effect(name: String, at: Vector2, scale_value: float = 1.0) -> AnimatedSprite2D:
	var e := AnimatedSprite2D.new()
	e.sprite_frames = load("res://sketch_v3/animations/%s/%s.tres" % [name, name])
	e.position = at
	e.scale = Vector2.ONE * scale_value
	e.z_index = 5
	add_child(e)
	e.play("default")
	return e

func prune() -> void:
	if busy:
		return
	busy = true
	pivot.rotation = 0.0
	var snip := effect("prune_snip", Vector2(105,-115), 1.0)
	await get_tree().create_timer(0.3).timeout
	damaged = false
	overgrown = false
	damage.hide()
	over.hide()
	for i in range(6):
		var leaf := artwork("effects/Leaf.png", self)
		leaf.centered = true
		leaf.position = Vector2(45+i*17, -140)
		leaf.scale = Vector2.ONE * (0.24+i*0.02)
		var fall := create_tween().set_parallel(true)
		fall.tween_property(leaf, "position", Vector2(-60+i*45,230), 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.tween_property(leaf, "rotation", float(i-3)*0.9, 0.85)
		fall.tween_property(leaf, "modulate:a", 0.0, 0.25).set_delay(0.60)
		fall.chain().tween_callback(leaf.queue_free)
	active_tween = create_tween()
	active_tween.tween_property(pivot, "rotation", -0.035, 0.09)
	active_tween.tween_property(pivot, "rotation", 0.025, 0.13)
	active_tween.tween_property(pivot, "rotation", 0.0, 0.18)
	await get_tree().create_timer(0.65).timeout
	snip.queue_free()
	var success := effect("prune_success", Vector2(0,-200), 1.7)
	await get_tree().create_timer(0.8).timeout
	success.queue_free()
	busy = false
	care_finished.emit("Prune")

func water() -> void:
	if busy:
		return
	busy = true
	var can := artwork("animations/water/Watering_Can.png", self)
	can.centered = true
	can.flip_h = true
	can.position = Vector2(240,-280)
	can.scale = Vector2(0.45,0.45)
	var tilt := create_tween()
	tilt.tween_property(can,"rotation",-0.9,0.25)
	await tilt.finished
	soil_contact.emit()
	var stream := effect("water_stream", Vector2(70,-100), 0.85)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(wet, "modulate:a", 1.0, 0.5)
	tween.tween_property(pivot, "scale", Vector2(1.03,0.97), 0.3)
	await get_tree().create_timer(0.75).timeout
	stream.queue_free()
	var untilt := create_tween()
	untilt.tween_property(can,"rotation",0.0,0.2)
	await untilt.finished
	can.queue_free()
	var splash := effect("water_splash", Vector2(0,-15), 1.25)
	var settle := create_tween()
	settle.tween_property(pivot, "scale", Vector2.ONE, 0.3)
	await get_tree().create_timer(0.8).timeout
	splash.queue_free()
	busy = false
	care_finished.emit("Water")

func repot(next_pot: String) -> void:
	if busy or not next_pot in POTS:
		return
	busy = true
	var lift := create_tween()
	lift.tween_property(pivot,"position:y",-80.0,0.25)
	await lift.finished
	pot_type = next_pot
	refresh()
	var puff := effect("repot_puff", Vector2(0,0), 1.8)
	var lower := create_tween()
	lower.tween_property(pivot,"position:y",0.0,0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(0.8).timeout
	puff.queue_free()
	busy = false
	care_finished.emit("Repot")

func grow_to(next_stage: String) -> void:
	if busy or not next_stage in STAGES:
		return
	busy = true
	var burst := effect("growth_burst", Vector2(0,-250), 2.2)
	var fade := create_tween()
	fade.tween_property(pivot,"modulate:a",0.0,0.18)
	await fade.finished
	growth_stage = next_stage
	refresh()
	var show_plant := create_tween()
	show_plant.tween_property(pivot,"modulate:a",1.0,0.35)
	await get_tree().create_timer(0.6).timeout
	burst.queue_free()
	busy = false
	care_finished.emit("Growth")
