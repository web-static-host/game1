shader_type canvas_item;
render_mode unshaded;

// Сглаживание тонких кромок по четырём точкам выводимого пикселя.
// Compatibility не поддерживает MSAA для 2D.
void fragment() {
	vec2 span = max(fwidth(UV), TEXTURE_PIXEL_SIZE) * 0.3;
	vec4 a = texture(TEXTURE, UV + vec2(-span.x, -span.y));
	vec4 b = texture(TEXTURE, UV + vec2(span.x, -span.y));
	vec4 c = texture(TEXTURE, UV + vec2(-span.x, span.y));
	vec4 d = texture(TEXTURE, UV + vec2(span.x, span.y));
	COLOR = (a + b + c + d) * 0.25;
}
