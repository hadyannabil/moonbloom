extends Button
## Disjoint *active* hit shapes follow visible plant pixels, including overlap.
var host
var slot_index: int
func _has_point(point: Vector2) -> bool:
	return host != null and host._slot_at_point(position+point)==slot_index
