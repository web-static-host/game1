class_name MenuColony
extends Control
## Разрез колонии в главном меню. Движение поверх иллюстрации, без расчёта игрового мира.

const CUTAWAY := preload("res://assets/menu/colony_cutaway.webp")
const ACTORS := preload("res://assets/menu/colony_actors.png")
const CABIN := preload("res://assets/structures/cab_passenger.png")
const EDGE := 1024.0
const ATLAS_CELL := 128.0
const ATLAS_FEET := Vector2(64, 110)
const PERIOD := 12.0
const SHAFT_X := 555.0
const CABLE_TOP := 254.0
const UPPER_STOP := 582.0
const LOWER_STOP := 758.0
const HAUL_FLOOR := 584.0
const RUBY := Vector2(872, 908)
const LAMPS := [Vector2(224, 453), Vector2(410, 452), Vector2(900, 637), Vector2(207, 779)]
# Балки шахты остаются перед кабиной, когда она проходит между этажами.
const SHAFT_BEAMS := [Rect2(512, 579, 85, 9), Rect2(512, 753, 85, 10)]

var _glow: GradientTexture2D
var _frame_style := StyleBoxFlat.new()
var _time := 1.8
var _last_frame := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.0)])
	_glow = GradientTexture2D.new()
	_glow.width = 96
	_glow.height = 96
	_glow.gradient = ramp
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1.0, 0.5)
	_frame_style.draw_center = false
	_frame_style.border_color = Color(0.69, 0.75, 0.58, 0.68)
	_frame_style.set_border_width_all(2)
	_frame_style.shadow_color = Color(0.02, 0.05, 0.07, 0.42)
	_frame_style.shadow_size = 12
	_frame_style.shadow_offset = Vector2(0.0, 7.0)
	visibility_changed.connect(_refresh_animation)
	resized.connect(_resize_frame)
	_refresh_animation()


func _refresh_animation() -> void:
	set_process(is_visible_in_tree())
	if is_visible_in_tree():
		queue_redraw()


func _resize_frame() -> void:
	_frame_style.set_corner_radius_all(roundi(size.x * 42.0 / EDGE))
	queue_redraw()


func _process(delta: float) -> void:
	_time = fposmod(_time + delta, PERIOD)
	var frame := int(_time * 30.0)
	if frame != _last_frame:
		_last_frame = frame
		queue_redraw()


func _draw() -> void:
	if _glow == null or size.x <= 0.0:
		return
	var edge := minf(size.x, size.y)
	var bounds := Rect2((size - Vector2.ONE * edge) * 0.5, Vector2.ONE * edge)
	draw_style_box(_frame_style, bounds)
	draw_texture_rect(CUTAWAY, bounds, false)
	draw_set_transform(bounds.position, 0.0, Vector2.ONE * (edge / EDGE))
	_draw_air_and_lights()
	_draw_hauler()
	_draw_elevator()
	draw_set_transform(Vector2.ZERO)


## В каждом полупериоде пауза у остановки, затем плавное движение.
static func _journey(time: float, rest: float) -> float:
	var half := PERIOD * 0.5
	var progress := smoothstep(rest, half, fposmod(time, half))
	return progress if fposmod(time, PERIOD) < half else 1.0 - progress


func _draw_elevator() -> void:
	var y := lerpf(UPPER_STOP, LOWER_STOP, _journey(_time, 1.65))
	var cab_size := CABIN.get_size() * (76.0 / CABIN.get_width())
	var cab := Rect2(Vector2(SHAFT_X - cab_size.x * 0.5, y - cab_size.y), cab_size)
	draw_line(Vector2(SHAFT_X + 1.0, CABLE_TOP), Vector2(SHAFT_X + 1.0, cab.position.y + 3.0),
		Color("182022"), 3.0, true)
	draw_line(Vector2(SHAFT_X, CABLE_TOP), Vector2(SHAFT_X, cab.position.y + 3.0),
		Color("90928a"), 1.0, true)
	var lamp := Vector2(SHAFT_X, cab.position.y + 8.0)
	_light(lamp, 49.0, Color(1.0, 0.66, 0.29, 0.28))
	var blink := fposmod(_time, 4.0) > 3.84
	_actor(1, int(blink), Vector2(SHAFT_X, y - 5.0), 0.82)
	draw_texture_rect(CABIN, cab, false)
	draw_circle(lamp, 3.0, Color("ffe4a0"), true)
	for beam in SHAFT_BEAMS:
		if cab.intersects(beam):
			draw_texture_rect_region(CUTAWAY, beam, beam)


func _draw_hauler() -> void:
	var time := fposmod(_time + 2.4, PERIOD)
	var direction := 1.0 if time < PERIOD * 0.5 else -1.0
	var trip := _journey(time, 1.1)
	var distance := trip * 238.0
	var step := posmod(int(distance / 3.7), 8) if trip > 0.0 and trip < 1.0 else 0
	_actor(0, step, Vector2(158.0 + distance, HAUL_FLOOR), 0.92, direction)


func _actor(row: int, column: int, foot: Vector2, factor: float, direction := 1.0) -> void:
	var source := Rect2(Vector2(column, row) * ATLAS_CELL, Vector2.ONE * ATLAS_CELL)
	var offset := ATLAS_FEET * Vector2(direction, 1.0) * factor
	var extent := Vector2(direction, 1.0) * ATLAS_CELL * factor
	draw_texture_rect_region(ACTORS, Rect2(foot - offset, extent), source)


func _draw_air_and_lights() -> void:
	for i in LAMPS.size():
		var lamp: Vector2 = LAMPS[i]
		var bright := 0.12 + 0.036 * sin(_time * TAU / 3.0 + i * 1.7)
		_light(lamp, 94.0, Color(1.0, 0.70, 0.31, bright))
	for i in 4:
		var age := fposmod(_time / 3.0 + i * 0.25, 1.0)
		var drift := Vector2(22.0 * age * age, -38.0 * age)
		var smoke := Color(0.91, 0.87, 0.81, sin(PI * age) * 0.17)
		_light(Vector2(232, 60) + drift, lerpf(12.0, 38.0, age), smoke)
	_light(RUBY, 95.0, Color(0.88, 0.23, 0.83, 0.09 + 0.07 * sin(_time * TAU / 4.0)))
	var flash := pow(maxf(0.0, sin(_time * TAU / 4.0)), 16.0)
	if flash > 0.02:
		var p := RUBY + Vector2(7.0, -16.0)
		var r := 7.0 * flash
		draw_colored_polygon(PackedVector2Array([
			p + Vector2(0.0, -r), p + Vector2(r * 0.72, 0.0),
			p + Vector2(0.0, r), p + Vector2(-r * 0.72, 0.0)]), Color(1.0, 0.91, 0.98, flash))


func _light(center: Vector2, diameter: float, color: Color) -> void:
	var extent := Vector2.ONE * diameter
	draw_texture_rect(_glow, Rect2(center - extent * 0.5, extent), false, color)
