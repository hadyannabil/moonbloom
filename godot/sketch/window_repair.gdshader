shader_type canvas_item;
// Composite only the local image edit; retain the approved room outside it.
uniform sampler2D repaired_window : source_color, filter_linear;
varying vec4 room_tint;
void vertex() { room_tint = COLOR; }
void fragment() {
	vec4 original = texture(TEXTURE, UV);
	vec4 revised = texture(repaired_window, UV);
	vec2 pixel = UV * vec2(1672.0, 941.0);
	float mask = smoothstep(255.0, 259.0, pixel.x) * (1.0-smoothstep(536.0, 540.0, pixel.x));
	mask *= smoothstep(110.0, 114.0, pixel.y) * (1.0-smoothstep(707.0, 711.0, pixel.y));
	COLOR = mix(original, revised, mask) * room_tint;
}
