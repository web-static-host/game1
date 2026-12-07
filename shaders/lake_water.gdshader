shader_type canvas_item;

uniform sampler2D ripples : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D deep_ripples : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D ice : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D foam : source_color, filter_linear_mipmap, repeat_enable;
uniform float animation_clock = -1.0;

varying vec3 water_data;

void vertex() {
	// Красный — глубина, зелёный — близость дна, синий — вид воды зимой.
	water_data = COLOR.rgb;
}

void fragment() {
	float depth = water_data.r;
	float shallows = 1.0 - water_data.g;
	bool frozen = water_data.b > 0.5;
	float near_surface = 1.0 - smoothstep(0.0, 0.32, depth);
	vec2 uv = UV;
	if (frozen) {
		vec3 cracks = texture(ice, uv * 2.0).rgb;
		vec3 underneath = mix(vec3(0.29, 0.65, 0.84), vec3(0.12, 0.34, 0.60), smoothstep(0.0, 0.50, depth));
		vec3 crust = mix(vec3(0.77, 0.91, 0.98), cracks, 0.43);
		float crust_line = 1.0 - smoothstep(0.028, 0.071, depth);
		crust = mix(crust, vec3(0.88, 0.96, 1.0), 1.0 - smoothstep(0.004, 0.014, depth));
		COLOR = vec4(mix(underneath, crust, crust_line), 0.98);
	} else {
		// Рябь движется внутри водоёма. Координаты по берегам соседних чанков совпадают.
		float t = animation_clock < 0.0 ? TIME : animation_clock;
		float wave = sin(uv.x * TAU * 3.0 - t * 1.65) * 0.46 + sin(uv.x * TAU * 7.0 + t * 1.38) * 0.28;
		float y = depth * 512.0;
		float crest = y - 0.96 - wave;
		float opacity = smoothstep(-0.3, 0.85, crest);
		vec2 drift = vec2(t * 0.021, sin(t * 0.39) * 0.033);
		vec3 light = texture(ripples, uv * 2.0 + drift).rgb;
		vec3 dark = texture(deep_ripples, uv - drift * 0.53).rgb;
		vec3 color = mix(vec3(0.20, 0.66, 0.79), vec3(0.08, 0.29, 0.55), smoothstep(0.0, 0.45, depth));
		color = mix(color, mix(dark, light, near_surface), 0.44);
		color = mix(color, vec3(0.46, 0.81, 0.73), shallows * near_surface * 0.31);
		float flecks = texture(foam, uv * 2.0 - drift).g;
		float glint = (1.0 - smoothstep(0.1, 3.3, crest)) * smoothstep(0.34, 0.80, flecks + shallows * 0.26);
		color = mix(color, vec3(0.72, 0.93, 0.97), glint * 0.74);
		COLOR = vec4(color, opacity * 0.97);
	}
}
