shader_type canvas_item;

uniform sampler2D fog : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D primary_rock : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D secondary_rock : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D sand : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 soil_color;
uniform vec3 rock_color_0;
uniform vec3 rock_color_1;
uniform bool earth;

varying vec2 soil_data;

void vertex() {
	// Глубина от сглаженного рельефа и высота этого рельефа относительно воды.
	soil_data = COLOR.rg;
}

void fragment() {
	float depth = soil_data.r * 8.0;
	float shoreline = (soil_data.g - 0.5) * 12.0;
	vec3 hidden = texture(fog, UV).rgb * soil_color / 0.7;
	float grain = texture(primary_rock, UV).r;
	float weathering = 1.0 - smoothstep(0.08, 2.85, depth + (grain - 0.7) * 1.1);
	vec3 surface;
	if (earth) {
		float wet = smoothstep(-0.75, 0.85, shoreline + (grain - 0.7) * 1.5);
		vec3 loam = vec3(0.43, 0.29, 0.17) * grain / 0.7;
		float sand_grain = texture(sand, UV).r;
		float clay_grain = texture(secondary_rock, UV).r;
		vec3 silt = mix(vec3(0.42, 0.35, 0.24) * clay_grain, vec3(0.62, 0.51, 0.34) * sand_grain,
			smoothstep(0.43, 0.91, grain)) / 0.7;
		surface = mix(loam, silt, wet);
		weathering *= mix(0.55, 0.95, wet);
	} else {
		float patches = smoothstep(0.5, 0.8, texture(fog, UV * 0.5).r);
		surface = mix(rock_color_0 * grain, rock_color_1 * texture(secondary_rock, UV).r, patches) / 0.7;
	}
	COLOR = vec4(mix(hidden, surface, weathering), 1.0);
}
