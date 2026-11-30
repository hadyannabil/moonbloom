extends Node2D
## Coordinates follow the painted glass panes in the 1672 x 940 room art.
const GLASS := [
	Rect2(360,350,48,117), Rect2(421,350,99,117), Rect2(534,350,31,117),
	Rect2(609,350,54,117), Rect2(676,350,162,117), Rect2(852,350,50,117),
	Rect2(949,350,57,117), Rect2(1020,350,99,117), Rect2(1132,350,42,117),
	Rect2(360,483,48,148), Rect2(421,513,26,118), Rect2(493,542,27,89),
	Rect2(534,513,31,118), Rect2(609,513,54,118), Rect2(676,513,162,118),
	Rect2(852,513,50,118), Rect2(949,513,57,118), Rect2(1020,561,34,70),
	Rect2(1100,513,19,118), Rect2(1132,483,42,148)
]
var glow := GradientTexture2D.new()
var centers := PackedVector2Array()
var radii := PackedFloat32Array()
var phases := PackedFloat32Array()
var elapsed := 0.0

func _ready() -> void:
	var colors := Gradient.new()
	colors.offsets = PackedFloat32Array([0.0, 0.15, 0.34, 0.7, 1.0])
	colors.colors = PackedColorArray([Color("#fff8d5"),Color("#ffe890"),Color("#ffc24dba"),Color("#ffa73335"),Color("#ff982000")])
	glow.gradient = colors
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5,0.5)
	glow.fill_to = Vector2(1.0,0.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 52041
	for pane: Rect2 in GLASS:
		var count := maxi(2,roundi(pane.get_area()/610.0))
		for i in range(count):
			var radius := rng.randf_range(2.2,5.2)
			if i == 0: radius = rng.randf_range(5.5,7.5)
			var x := rng.randf_range(pane.position.x+radius,pane.end.x-radius)
			var y := lerpf(pane.position.y+radius,pane.end.y-radius,sqrt(rng.randf()))
			centers.append(Vector2(x,y))
			radii.append(radius)
			phases.append(rng.randf()*TAU)

func _process(delta: float) -> void:
	if get_parent().modulate.a <= 0.0: return
	elapsed = fmod(elapsed+delta,TAU/1.4)
	queue_redraw()

func _draw() -> void:
	for i in range(centers.size()):
		var half_size := Vector2.ONE*radii[i]
		var intensity := 0.7+0.28*sin(elapsed*1.4+phases[i])
		draw_texture_rect(glow,Rect2(centers[i]-half_size,half_size*2.0),false,Color(1,1,1,intensity))
