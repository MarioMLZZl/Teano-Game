shader_type spatial;
render_mode cull_disabled, diffuse_burley;

varying vec4 v_color;

void vertex() {
	v_color = COLOR;
}

void fragment() {
	vec3 base = v_color.rgb;
	float has_line = v_color.a;
	// UV.x = distanza lungo la strada (m), UV.y = 0..1 attraverso la carreggiata
	float across = abs(UV.y - 0.5);
	float dash = step(fract(UV.x / 8.0), 0.5);
	if (has_line > 0.5 && across < 0.02 && dash > 0.5) {
		ALBEDO = vec3(0.85, 0.82, 0.62);
	} else {
		ALBEDO = base;
	}
	ROUGHNESS = 0.95;
	METALLIC = 0.0;
}
