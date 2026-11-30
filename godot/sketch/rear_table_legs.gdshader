shader_type canvas_item;
varying vec4 furniture_tint;
void vertex() { furniture_tint = COLOR; }
void fragment() {
	vec2 sample_uv = UV;
	// Extend only the two inner support legs below the horizontal brace.
	// Their ends continue behind the existing foreground table occluder.
	bool inner_leg = (UV.x > 0.12 && UV.x < 0.18) || (UV.x > 0.82 && UV.x < 0.88);
	if (inner_leg && UV.y > 0.80) sample_uv.y = 0.80 + (UV.y - 0.80) * 0.25;
	COLOR = texture(TEXTURE, sample_uv) * furniture_tint;
}
