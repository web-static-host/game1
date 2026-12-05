shader_type canvas_item;
// Дальний пейзаж и ближние холмы движутся с разной скоростью относительно камеры.
uniform sampler2D vista : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D hills : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D next_vista : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D next_hills : source_color, filter_linear_mipmap, repeat_enable;
uniform float hills_width = 56.0;
uniform float next_hills_width = 56.0;
uniform float season_blend = 0.0;
uniform float alt_top = 100.0;
uniform float alt_bottom = 0.0;
uniform float daylight = 1.0;
uniform float ground_alt = 0.0;
uniform float cam_x = 0.0;
uniform float view_w = 40.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float alt = mix(alt_top, alt_bottom, UV.y);
	float above = alt - ground_alt;
	float x = (UV.x - 0.5) * view_w;

	// Панорама плавно смещается целиком и не повторяется по горизонтали.
	float span = clamp(view_w / 66.0, 0.35, 0.91);
	float drift = 0.5 + 0.5 * sin(cam_x / 160.0);
	vec2 far_uv = vec2((1.0 - span) * drift + UV.x * span, 0.82 - above / max(24.0, view_w * 0.58));
	vec3 c = texture(vista, far_uv).rgb;
	vec2 hill_uv = vec2((cam_x * 0.42 + x) / hills_width, clamp(0.82 - above / 7.5, 0.005, 0.995));
	vec4 ridge = texture(hills, hill_uv);
	ridge.a *= 1.0 - smoothstep(5.5, 6.15, above);
	c = mix(c, ridge.rgb, ridge.a);
	if (season_blend > 0.0) {
		vec3 next_c = texture(next_vista, far_uv).rgb;
		vec4 next_ridge = texture(next_hills, vec2((cam_x * 0.42 + x) / next_hills_width, hill_uv.y));
		next_c = mix(next_c, next_ridge.rgb, next_ridge.a * (1.0 - smoothstep(5.5, 6.15, above)));
		c = mix(c, next_c, season_blend);
	}

	// За пределами пейзажа по-прежнему видны стратосфера, космос и звёзды.
	c = mix(c, vec3(0.20, 0.36, 0.73), smoothstep(100.0, 12000.0, alt));
	c = mix(c, vec3(0.04, 0.07, 0.20), smoothstep(9000.0, 35000.0, alt));
	c = mix(c, vec3(0.0, 0.0, 0.02), smoothstep(50000.0, 100000.0, alt));
	vec3 night = vec3(0.02, 0.04, 0.12) + c * 0.12;
	c = mix(night, c, daylight);
	float star = step(0.997, hash(floor(FRAGCOORD.xy / 2.0)));
	float night_sky = (1.0 - daylight) * smoothstep(9.0, 18.0, above);
	c += vec3(star) * max(smoothstep(30000.0, 90000.0, alt), night_sky * 0.8) * 0.9;
	COLOR = vec4(c, 1.0);
}
