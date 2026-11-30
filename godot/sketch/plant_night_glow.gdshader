shader_type canvas_item;

uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 glow_color : source_color = vec4(0.78, 0.52, 1.0, 1.0);

void fragment() {
	vec4 base = COLOR;
	float near_alpha = 0.0;
	float far_alpha = 0.0;
	for (int i = 0; i < 12; i++) {
		float angle = float(i) * 0.523598776;
		vec2 direction = vec2(cos(angle), sin(angle)) * TEXTURE_PIXEL_SIZE;
		near_alpha = max(near_alpha, texture(TEXTURE, UV + direction * 7.0).a);
		far_alpha += texture(TEXTURE, UV + direction * 21.0).a / 12.0;
	}
	float pulse = 0.90 + 0.10 * sin(TIME * 1.5);
	float halo = clamp(near_alpha * 0.62 + far_alpha * 0.55, 0.0, 0.82) * strength * pulse * (1.0 - base.a);
	float alpha = base.a + halo;
	vec3 color = (base.rgb * base.a + glow_color.rgb * halo) / max(alpha, 0.001);
	COLOR = vec4(color, alpha);
}
