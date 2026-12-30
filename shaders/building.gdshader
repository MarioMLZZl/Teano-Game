shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform float floor_height = 3.0;
uniform float window_width = 2.4;
uniform float window_height = 1.6;
uniform vec3 glass_color : source_color = vec3(0.07, 0.11, 0.15);

varying vec3 v_world_normal;
varying vec4 v_color;

void vertex() {
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_color = COLOR;
}

void fragment() {
	vec3 base = v_color.rgb;
	if (v_world_normal.y > 0.5) {
		// Tetto: ghiaia/bitume scuro
		ALBEDO = mix(base * 0.5, vec3(0.32, 0.30, 0.28), 0.65);
		ROUGHNESS = 0.95;
		METALLIC = 0.0;
	} else {
		// Facciata: griglia di finestre nelle coordinate UV della parete
		float floor_id = floor(UV.y / floor_height);
		float wy = fract(UV.y / floor_height);
		float wx = fract(UV.x / window_width);
		bool window = floor_id > 0.0
			&& wy > 0.28 && wy < 0.28 + window_height / floor_height
			&& wx > 0.18 && wx < 0.82;
		if (window) {
			ALBEDO = glass_color;
			ROUGHNESS = 0.12;
			METALLIC = 0.65;
		} else {
			ALBEDO = base;
			ROUGHNESS = 0.9;
			METALLIC = 0.0;
		}
	}
}
