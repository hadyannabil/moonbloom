extends RefCounted
const IDS = ["dewdrop_fern", "sunbud", "mossbell", "moonflower", "emberleaf", "stardew_fern", "crystal_orchid", "aurora_vine"]
const SPECIES = {
	"dewdrop_fern": preload("res://godot/gameplay/dewdrop_fern.tres"),
	"sunbud": preload("res://godot/gameplay/sunbud.tres"),
	"mossbell": preload("res://godot/gameplay/mossbell.tres"),
	"moonflower": preload("res://godot/gameplay/moonflower.tres"),
	"emberleaf": preload("res://godot/gameplay/emberleaf.tres"),
	"stardew_fern": preload("res://godot/gameplay/stardew_fern.tres"),
	"crystal_orchid": preload("res://godot/gameplay/crystal_orchid.tres"),
	"aurora_vine": preload("res://godot/gameplay/aurora_vine.tres")
}
static func get_species(id: String):
	return SPECIES.get(id)
