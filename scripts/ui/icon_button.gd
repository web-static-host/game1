class_name IconButton
extends Button
## Кнопка нижнего меню: рисунок и подпись под ним.

var glyph := ""
var caption := ""
## Значок ресурса вместо глифа (кнопки материалов).
var res_key := ""
## Значок в правом верхнем углу (например, гаечный ключ: что-то требует ремонта).
var badge := ""
const ICON_COLOR := Color(0.92, 0.94, 0.98)
const ICON_PRESSED := Color(1, 1, 1)


static func make(p_glyph: String, p_caption: String, w := 96.0, h := 80.0) -> IconButton:
	var b := IconButton.new()
	b.glyph = p_glyph
	b.caption = p_caption
	b.custom_minimum_size = Vector2(w, h)
	b.focus_mode = Control.FOCUS_NONE
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	b.tooltip_text = "Закрыть" if p_glyph == "close" else p_caption
	return b


func set_badge(name: String) -> void:
	if badge != name:
		badge = name
		queue_redraw()


func set_caption(text: String) -> void:
	caption = text
	tooltip_text = text
	queue_redraw()


func _draw() -> void:
	var col := ICON_PRESSED if button_pressed else ICON_COLOR
	if disabled:
		col = Color(col, 0.4)
	var font := get_theme_default_font()
	var has_caption := not caption.is_empty()
	var icon_c := Vector2(size.x * 0.5, size.y * (0.4 if has_caption else 0.5))
	if not res_key.is_empty():
		ResIcon.draw(self, res_key, icon_c, minf(size.x, size.y) * 0.22)
	else:
		UiIcon.draw(self, glyph, icon_c, minf(size.x, size.y) * (0.62 if has_caption else 0.76), col.a)
	if has_caption:
		# Длинная подпись («Грузовой лифт») — мельче, чтобы не вылезала за кнопку.
		var fs := 15
		var w := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		while w > size.x - 10 and fs > 11:
			fs -= 1
			w = font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2((size.x - w) * 0.5, size.y - 9), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	if not badge.is_empty():
		var bc := Vector2(size.x - 16, 16)
		draw_circle(bc, 13, Color(0.05, 0.16, 0.2))
		draw_arc(bc, 12.5, 0.0, TAU, 26, Color(0.35, 0.88, 0.78) if badge == "research_ready" else Color(0.95, 0.61, 0.2), 1.5, true)
		UiIcon.draw(self, badge, bc, 24.0)
