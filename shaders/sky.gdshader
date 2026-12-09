shader_type canvas_item;
// Слои повторяются бесконечно, в метрах мира. Масштаб не меняет размер отдельного куска.
uniform sampler2D mountains : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D forest : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D near_hills : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D next_mountains : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D next_forest : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D next_near_hills : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2DArray clouds : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D sky_tex : source_color, filter_linear_mipmap, repeat_disable;

uniform vec3 geo_mountains = vec3(36.0, -6.354, 18.916);
uniform vec3 geo_forest = vec3(30.0, -0.226, 5.354);
uniform vec3 geo_near_hills = vec3(30.0, -6.602, 11.31);
uniform vec3 horizon = vec3(0.72, 0.90, 1.0);
uniform vec3 low_sky = vec3(0.20, 0.60, 0.94);
uniform vec3 next_horizon = vec3(0.72, 0.90, 1.0);
uniform vec3 next_low_sky = vec3(0.20, 0.60, 0.94);
uniform bool planetary_sky = false;
uniform float sky_aspect = 2.0;
uniform float season_blend = 0.0;
uniform float world_seed = 0.0;
uniform float alt_top = 100.0;
uniform float alt_bottom = 0.0;
uniform float daylight = 1.0;
uniform float ground_alt = 0.0;
uniform float cam_x = 0.0;
uniform float view_w = 60.0;
uniform float animation_clock = -1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float h01(float i, float salt) {
	return hash(vec2(i * 0.6180339 + salt * 17.13, world_seed * 0.731 + salt * 3.7));
}

// Две версии слоя с общими краями. Ориентация слоя едина по всей длине,
// чтобы соседние участки не образовывали зеркальные вершины.
vec4 layer_uv(float lx, float above, vec3 geo, float salt) {
	float t = lx / geo.x;
	float tile = floor(t);
	float u = fract(t);
	float variant = mod(tile + step(0.5, h01(0.0, salt)), 2.0);
	return vec4(u, 1.0 - (above - geo.y) / geo.z, variant, t);
}

vec4 draw_tile(sampler2D atlas, vec4 q, vec2 dx, vec2 dy) {
	// По 4 защитных пикселя по краям каждого варианта (prepare_parallax.py).
	float height = float(textureSize(atlas, 0).y);
	float inner_y = 0.5 - 8.0 / height;
	vec2 uv = vec2(q.x, q.z * 0.5 + 4.0 / height + clamp(q.y, 0.0, 1.0) * inner_y);
	return textureGrad(atlas, uv, dx * vec2(1.0, inner_y), dy * vec2(1.0, inner_y));
}

vec3 paint_layer(sampler2D atlas, sampler2D next_atlas, vec3 geo, float lx, float above,
		float salt, float haze, vec3 sky, vec3 c, inout float cover) {
	vec4 q = layer_uv(lx, above, geo, salt);
	// Производные непрерывных координат: смена куска не создаёт шов на мипах.
	vec2 uv = vec2(q.w, q.y);
	vec2 dx = dFdx(uv), dy = dFdy(uv);
	if (q.y < 0.0) {
		return c;
	}
	vec4 tex = draw_tile(atlas, q, dx, dy);
	cover = max(cover, tex.a);
	vec3 result = mix(c, mix(tex.rgb, sky, haze), tex.a);
	if (season_blend > 0.0) {
		vec4 next_tex = draw_tile(next_atlas, q, dx, dy);
		vec3 next_color = mix(c, mix(next_tex.rgb, sky, haze), next_tex.a);
		cover = max(cover, next_tex.a * season_blend);
		result = mix(result, next_color, season_blend);
	}
	return result;
}

vec4 drifting_cloud(float cx, float above) {
	float slot = floor(cx / 30.0);
	float width = 8.0 + h01(slot, 22.0) * 4.0;
	float height = width * 160.0 / 384.0;
	float left = h01(slot, 23.0) * (30.0 - width);
	float base = 8.0 + h01(slot, 24.0) * 5.0;
	// Соседние слоты могут иметь разный размер. Берём производные до масштабирования.
	vec2 coord = vec2(cx, -above);
	vec2 inv_size = 1.0 / vec2(width, height);
	vec2 dx = dFdx(coord) * inv_size, dy = dFdy(coord) * inv_size;
	float u = (cx - slot * 30.0 - left) / width;
	float v = 1.0 - (above - base) / height;
	if (h01(slot, 20.0) >= 0.7 || u < 0.0 || u > 1.0 || v < 0.0 || v > 1.0) {
		return vec4(0.0);
	}
	float k = floor(h01(slot, 21.0) * 4.999);
	if (h01(slot, 25.0) > 0.5) {
		u = 1.0 - u;
		dx.x = -dx.x;
		dy.x = -dy.x;
	}
	return textureGrad(clouds, vec3(u, v, k), dx, dy);
}

void fragment() {
	float alt = mix(alt_top, alt_bottom, UV.y);
	float above = alt - ground_alt;
	vec3 sky = mix(horizon, next_horizon, season_blend);
	vec3 low = mix(low_sky, next_low_sky, season_blend);
	vec3 c = mix(sky, low, smoothstep(0.0, 40.0, above));
	// Небо планет закреплено на экране с сохранением пропорций и медленным сдвигом.
	if (planetary_sky) {
		float scr = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
		float u_span = min(1.0, scr / sky_aspect);
		float v_span = min(1.0, sky_aspect / scr);
		float sweep = abs(fract(cam_x / 600.0) * 2.0 - 1.0);
		float u = (1.0 - u_span) * sweep + UV.x * u_span;
		float v = 1.0 - (1.0 - UV.y) * v_span;
		c = texture(sky_tex, vec2(u, v)).rgb;
	}
	c = mix(c, vec3(0.20, 0.38, 0.78), smoothstep(200.0, 12000.0, alt));
	c = mix(c, vec3(0.04, 0.07, 0.20), smoothstep(9000.0, 35000.0, alt));
	c = mix(c, vec3(0.0, 0.0, 0.02), smoothstep(50000.0, 100000.0, alt));

	float x = (UV.x - 0.5) * view_w;
	float cover = 0.0;
	float haze = planetary_sky ? 0.2 : 1.0;
	c = paint_layer(mountains, next_mountains, geo_mountains, cam_x * 0.15 + x, above, 1.0, haze * 0.12, sky, c, cover);
	if (!planetary_sky) {
		float t = animation_clock < 0.0 ? TIME : animation_clock;
		vec4 cloud = drifting_cloud(cam_x * 0.1 + x + t * 0.25, above);
		c = mix(c, cloud.rgb, cloud.a);
		cover = max(cover, cloud.a);
	}
	c = paint_layer(forest, next_forest, geo_forest, cam_x * 0.30 + x, above, 2.0, haze * 0.30, sky, c, cover);
	c = paint_layer(near_hills, next_near_hills, geo_near_hills, cam_x * 0.45 + x, above, 3.0, 0.0, sky, c, cover);

	vec3 night = vec3(0.02, 0.04, 0.12) + c * mix(0.08, 0.14, cover);
	c = mix(night, c, daylight);
	float star = step(0.997, hash(floor(FRAGCOORD.xy / 2.0)));
	c += vec3(star) * (1.0 - cover) * max(smoothstep(30000.0, 90000.0, alt), (1.0 - daylight) * 0.8) * 0.9;
	COLOR = vec4(c, 1.0);
}
