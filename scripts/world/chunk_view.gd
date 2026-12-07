class_name ChunkView
extends Node2D
## Отрисовка одного чанка. Стиль — мультяшный векторный: сочные цвета, мягкий объём
## (светлый верх, тёмный низ), скруглённые края туннелей и рельефа, без пиксельной сетки.
## Перерисовывается только при изменении (Godot кэширует команды _draw).

const SIZE := ChunkData.SIZE
const TILE := 32.0
const ROUND := 11.0
## Запас для обрезки открытой породы вдоль сглаженной поверхности.
const SOIL_BAND := 1.0
const SOIL_BLEND_DEPTH := 3.0
const LAKE_LAYER := -2
const SOIL_LAYER := -1
## Насколько глубоко (в долях клетки) видна порода от края выработки — целая клетка.
const FADE := 1.0
const NEIGHBORS: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(-2, 0), Vector2i(2, 0)]
const CORNERS: Array[Vector2i] = [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1)]
const ROCK_SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const CELL_CORNERS: Array[Vector2i] = [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.ONE, Vector2i.DOWN]
const GRASS := Color(0.46, 0.84, 0.26)
const GRASS_DARK := Color(0.3, 0.66, 0.2)
const GRASS_HI := Color(0.69, 0.94, 0.38)
const GRASS_LIP := Color(0.24, 0.55, 0.19)
const SNOW := Color(0.96, 0.98, 1.0)
const SNOW_DARK := Color(0.75, 0.83, 0.93)
## Зимой трава под снегом (меняет WorldView.set_season).
static var snow := false
## Время года для листвы: месяцы от 1 января (0..12), меняет WorldView.set_season.
static var season_m := 4.5
static var season_art := 0
## Оттенок пород планеты (Planet geo.palette; на Земле — белый, без изменений) и цвет листвы
## её деревьев (прозрачный — земная листва по временам года).
static var palette := Color(1, 1, 1)
static var leaf := Color(0, 0, 0, 0)
static var ice_crust := 0.0
## Неразведанная земля — тёплый землистый тон, как на прототипе (поверх — общая фактура
## почвы): что внутри, не видно, пока не вскопают.
const FOG_TOP := Color(0.51, 0.3, 0.18)
const FOG_DEEP := Color(0.36, 0.21, 0.15)
const FOG_HOT := Color(0.4, 0.22, 0.15)
## Задняя стенка выработки — тёплая тёмная.
const BACK := Color(0.23, 0.16, 0.16)

## Фактуры грунта имеют общую среднюю яркость, цвет зависит от породы и планеты.
const ROCK_MEAN := 0.7
## В чанке целое число периодов, поэтому координаты текстуры совпадают на его стыках.
const ROCK_PERIOD := 256.0
## Кромка травы/снега: ширина картинки в пикселях мира и доля высоты, где линия земли.
const EDGE_PERIOD := 256.0
const EDGE_ART := ["spring", "summer", "autumn", "winter"]
const FOG := -1
const ROCK_FILES := {
	FOG: "fog", Mat.TOPSOIL: "topsoil", Mat.CLAY: "clay", Mat.SAND: "sand", Mat.GRAVEL: "gravel",
	Mat.SANDSTONE: "sandstone", Mat.SHALE: "shale", Mat.LIMESTONE: "limestone", Mat.COAL: "coal",
	Mat.AQUIFER: "aquifer", Mat.GRANITE: "granite", Mat.GNEISS: "gneiss", Mat.BASALT: "basalt",
	Mat.IRON_ORE: "iron_ore", Mat.COPPER_ORE: "copper_ore", Mat.SILVER_ORE: "silver_ore",
	Mat.GOLD_ORE: "gold_ore", Mat.URANIUM_ORE: "uranium_ore", Mat.KIMBERLITE: "kimberlite",
	Mat.DIAMOND: "diamond", Mat.ROCK_SALT: "rock_salt", Mat.GAS_POCKET: "gas_pocket",
	Mat.OIL: "oil", Mat.MAGMA: "magma", Mat.PERIDOTITE: "peridotite", Mat.RUBBLE: "rubble",
	Mat.AMETHYST: "amethyst", Mat.ICE: "ice", Mat.GRAPHITE: "graphite", Mat.SULFUR: "sulfur",
	Mat.GYPSUM: "gypsum", Mat.RUBY: "ruby",
}
static var _rock_tex := {}
static var _nature_tex := {}
static var _ground_textures := {}
static var _edge_tex := {}
static var _lake_material: ShaderMaterial
static var _soil_materials := {}

var world: WorldData
var chunk: ChunkData
## Всё рисование куска собирается в несколько сеток (см. MeshBatch) — кадр рисует их, а не
## тысячи отдельных фигур.
## Кусок рисуется четвертями (16×16) — каждая своим узлом: изменение клетки (копка, вода,
## разведка) перерисовывает четверть, а не весь кусок.
const PART := 16
var _b: MeshBatch
var _parts: Array[Node2D] = []
var _part_b: Array[MeshBatch] = []
var _part_meshes: Array = [[], [], [], []]
var _lake_parts: Array[MeshInstance2D] = [null, null, null, null]
var _soil_parts: Array[MeshInstance2D] = [null, null, null, null]
var _surface_rocks: Array
var streamed := false
var _pending_parts := 0
var lake_material: ShaderMaterial
var _preparing_part := -1
var _preparing_column := 0


func setup(p_world: WorldData, p_chunk: ChunkData, stream_mesh := false) -> void:
	world = p_world
	chunk = p_chunk
	streamed = stream_mesh
	_pending_parts = 15 if streamed else 0
	_surface_rocks = world.gen.geo.get("regolith",
		[Mat.TOPSOIL, Mat.CLAY] if world.gen.planet["plants"] else [Mat.SAND, Mat.GRAVEL])
	for i in 4:
		var n := Node2D.new()
		add_child(n)
		n.draw.connect(_draw_part.bind(i))
		_parts.append(n)
		_part_b.append(MeshBatch.new())
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if _rock_tex.is_empty():
		for m in ROCK_FILES:
			var tex := _load("res://assets/ground/materials/%s.png" % ROCK_FILES[m])
			_rock_tex[m] = tex
			if tex != null:
				_ground_textures[tex] = 0 if m == FOG else 1


static func _load(path: String) -> Texture2D:
	return load(path) if ResourceLoader.exists(path) else null


## Клетка (или её часть) земли текстурой ti, подкрашенной в col. Нет картинки — заливка.
func _fill_rect(r: Rect2, col: Color, ti: int) -> void:
	var t: Texture2D = _rock_tex.get(ti)
	if t == null:
		_b.draw_rect(r, col)
		return
	var k := t.get_width() / ROCK_PERIOD
	var src := Rect2(fposmod(r.position.x, ROCK_PERIOD) * k, fposmod(r.position.y, ROCK_PERIOD) * k, r.size.x * k, r.size.y * k)
	# Поправку на среднюю яркость даём множителем всей сетки.
	_b.draw_texture_rect_region(t, r, src, col)


func _fill_poly(pts: PackedVector2Array, col: Color, ti: int) -> void:
	var t: Texture2D = _rock_tex.get(ti)
	if t == null:
		_b.draw_colored_polygon(pts, col)
		return
	var uvs := PackedVector2Array()
	for q in pts:
		uvs.append(q / ROCK_PERIOD)
	_b.draw_colored_polygon(pts, col, uvs, t)


## Флаги и материал клетки по локальным координатам (могут выходить за чанк).
## Возвращает -1, если соседний чанк не загружен.
func _flags_at(lx: int, ly: int) -> int:
	if lx >= 0 and lx < SIZE and ly >= 0 and ly < SIZE:
		return chunk.flags[ChunkData.idx(lx, ly)]
	var x := chunk.cx * SIZE + lx
	var y := chunk.cy * SIZE + ly
	if not world.has_chunk(x >> ChunkData.SHIFT, y >> ChunkData.SHIFT):
		return -1
	return world.get_flags(x, y)


func _mat_at(lx: int, ly: int) -> int:
	if lx >= 0 and lx < SIZE and ly >= 0 and ly < SIZE:
		return chunk.effective(ChunkData.idx(lx, ly))
	return world.get_mat(chunk.cx * SIZE + lx, chunk.cy * SIZE + ly)


func _is_open(lx: int, ly: int) -> bool:
	var f := _flags_at(lx, ly)
	if f < 0 or f & ChunkData.F_REVEALED == 0:
		return false
	return _mat_at(lx, ly) == Mat.AIR


static func fog_color(depth: int, v: float) -> Color:
	var c := FOG_TOP.lerp(FOG_DEEP, clampf(depth / 1500.0, 0.0, 1.0))
	if ice_crust > 0.0:
		c = c.lerp(Color(0.34, 0.45, 0.56).lerp(Color(0.23, 0.33, 0.43),
			clampf(depth / ice_crust, 0.0, 1.0)), 1.0 - smoothstep(ice_crust * 0.7, ice_crust * 1.4, depth))
	if depth > 3000:
		c = c.lerp(FOG_HOT, clampf((depth - 3000) / 30000.0, 0.0, 0.8))
	# Почти однотонно: заметные оттенки по клеткам дают «квадраты».
	return c.lightened((v - 0.5) * 0.02) if v >= 0.5 else c.darkened((0.5 - v) * 0.02)


static func rock_color(m: int, v: float) -> Color:
	# Оттенок — 64 ступени (на глаз непрерывно): цвет на клетку из памяти, а не через HSV каждый раз.
	var key := (m << 8) | clampi(int(v * 64.0), 0, 64)
	var c = _rock_memo.get(key)
	if c == null or _rock_memo_pal != palette:
		if _rock_memo_pal != palette:
			_rock_memo.clear()
			_rock_memo_pal = palette
		c = _rock_color(m, clampi(int(v * 64.0), 0, 64) / 64.0)
		_rock_memo[key] = c
	return c


static var _rock_memo := {}
static var _rock_memo_pal := Color(1, 1, 1)


static func _rock_color(m: int, v: float) -> Color:
	var c := Mat.color(m)
	if palette != Color(1, 1, 1) and not Mat.is_ore(m) and m != Mat.ICE and m != Mat.OIL and Mat.is_solid(m):
		c = Color(minf(1.0, c.r * palette.r), minf(1.0, c.g * palette.g), minf(1.0, c.b * palette.b))
	if m == Mat.OIL:
		return c.lightened((v - 0.5) * 0.05) if v >= 0.5 else c.darkened((0.5 - v) * 0.05)
	if Mat.is_ore(m):
		c = c.lerp(Color(0.35, 0.33, 0.33), 0.65).darkened(0.15)
	# Мультяшнее: сочнее и светлее природного.
	c = Color.from_hsv(c.h, minf(1.0, c.s * 1.25 + 0.04), minf(1.0, c.v * 1.12 + 0.05))
	return c.lightened((v - 0.5) * 0.12) if v >= 0.5 else c.darkened((0.5 - v) * 0.12)


## Для руды фон — окружающая порода, а сама руда рисуется вкраплениями.
func _ore_host(lx: int, ly: int) -> int:
	for d: Vector2i in NEIGHBORS:
		var f := _flags_at(lx + d.x, ly + d.y)
		if f < 0 or f & ChunkData.F_DUG:
			continue
		var m := _mat_at(lx + d.x, ly + d.y)
		if Mat.is_solid(m) and not Mat.is_ore(m):
			return m
	return Mat.GRANITE


## Цвет «стены», которую видно сквозь клетку (для заливки скруглённых углов).
func _solid_color(lx: int, ly: int) -> Color:
	var x := chunk.cx * SIZE + lx
	var y := chunk.cy * SIZE + ly
	var v := world.gen.tint(x, y)
	var f := _flags_at(lx, ly)
	var depth := y - world.gen.surface_y(x)
	if f < 0 or f & ChunkData.F_REVEALED == 0:
		return fog_color(depth, v)
	return _terrain_color(lx, ly, _mat_at(lx, ly), v)


func _terrain_color(lx: int, ly: int, m: int, v: float) -> Color:
	if Mat.is_ore(m) and m != Mat.OIL:
		return rock_color(_ore_host(lx, ly), v).lerp(rock_color(m, v), 0.36)
	return rock_color(m, v)


## Перерисовать весь кусок (все четверти).
func redraw_all() -> void:
	if streamed:
		_pending_parts = 15
		_preparing_part = -1
		return
	for n in _parts:
		n.queue_redraw()


## Перерисовать четверть i (0 — левая верхняя, 1 — правая верхняя, 2, 3 — нижние).
func redraw_part(i: int) -> void:
	if streamed:
		_pending_parts |= 1 << i
		if _preparing_part == i:
			_preparing_part = -1
		return
	_parts[i].queue_redraw()


func mesh_ready() -> bool:
	return _pending_parts == 0


func prepare_part(deadline: int) -> void:
	if _preparing_part < 0:
		for i in _parts.size():
			if _pending_parts & (1 << i):
				_preparing_part = i
				_preparing_column = 0
				_start_part(i)
				break
	var part := _preparing_part
	_b = _part_b[part]
	while _preparing_column < PART and Time.get_ticks_usec() < deadline:
		_draw_cells((part & 1) * PART + _preparing_column, (part >> 1) * PART, 1)
		_preparing_column += 1
	if _preparing_column == PART and Time.get_ticks_usec() < deadline:
		_finish_part(part)
		_preparing_part = -1
		_pending_parts &= ~(1 << part)
		_parts[part].queue_redraw()


func _build_part(i: int) -> void:
	_start_part(i)
	_draw_cells((i & 1) * PART, (i >> 1) * PART)
	_finish_part(i)


func _start_part(i: int) -> void:
	_b = _part_b[i]
	_b.clear()
	_b.ground_textures = _ground_textures
	_b.ground_modulate = Color(1.0 / ROCK_MEAN, 1.0 / ROCK_MEAN, 1.0 / ROCK_MEAN, 1.0)


func _finish_part(i: int) -> void:
	# Сетки держим, пока четверть не перерисуют: без ссылки они освободятся до отрисовки.
	_part_meshes[i] = _b.build()
	var meshes: Array = _part_meshes[i]
	_draw_ground_mesh(meshes, _lake_parts, i, LAKE_LAYER, _water_material)
	_draw_ground_mesh(meshes, _soil_parts, i, SOIL_LAYER, _soil_shader)


func _draw_part(i: int) -> void:
	if not streamed:
		_build_part(i)
	_part_b[i].render(_parts[i], _part_meshes[i])


func _draw_ground_mesh(meshes: Array, parts: Array[MeshInstance2D], i: int, layer: int, shader: Callable) -> void:
	var part := parts[i]
	if meshes.is_empty() or floori(float(meshes[0][3]) / 10.0) != layer:
		if part != null:
			part.mesh = null
		return
	if part == null:
		part = MeshInstance2D.new()
		part.z_index = layer
		part.material = shader.call()
		parts[i] = part
		add_child(part)
	part.mesh = meshes.pop_front()[0]


func _draw_cells(lx0: int, ly0: int, columns := PART) -> void:
	_b.layer = 0
	var gen := world.gen
	var has_plants: bool = gen.planet["plants"]
	var x0 := chunk.cx * SIZE
	var y0 := chunk.cy * SIZE
	for lx in range(lx0, lx0 + columns):
		var x := x0 + lx
		var surf := gen.surface_y(x)
		var water_level := gen.water_level(x)
		# Плавный рельеф: верх земли — ломаная через центры столбцов, а не ступеньки.
		var line := _surface_line(x, surf, water_level)
		var smooth := line.is_finite()
		var bottom_y := maxf(line.x, maxf(line.y, line.z))
		var band_to := ceili(maxf(line.x, line.z) + SOIL_BAND) if smooth else surf
		var soil_to := bottom_y + SOIL_BLEND_DEPTH
		var exposed_to := maxi(surf + 1, ceili(2.0 * maxf(line.x, line.z) - surf)) if smooth else surf
		if smooth and water_level < bottom_y:
			exposed_to = maxi(exposed_to, maxi(gen.surface_y(x - 1), gen.surface_y(x + 1)))
		for ly in range(ly0, ly0 + PART):
			var y := y0 + ly
			var i := ChunkData.idx(lx, ly)
			var f := chunk.flags[i]
			var m := chunk.mat[i]
			# Вода должна закрывать просвет, который появляется там, где плавный
			# визуальный склон отрезает угол твёрдой клетки со стороны озера.
			var shore := (y >= surf and smooth and y < bottom_y and y >= water_level
				and f & ChunkData.F_DUG == 0 and Mat.is_solid(m))
			if (y < surf and m == Mat.WATER) or shore:
				_b.layer = LAKE_LAYER
				_draw_water(lx, ly, x, y, water_level)
				_b.layer = 0
			if y < surf:
				if smooth and y + 1 > minf(line.x, line.z):
					_draw_soil_cell(lx, ly, line, water_level)
				continue # небо рисует фон
			var v := gen.tint(x, y)
			var r := Rect2(lx * TILE, ly * TILE, TILE, TILE)
			var depth := y - surf
			if smooth and y < soil_to and f & ChunkData.F_DUG == 0:
				# Видимая от природы кромка рисуется как грунт. Вскрытые пласты и выработки
				# сохраняют свои фактуры, даже если находятся рядом с поверхностью.
				var weathered := m in _surface_rocks or (has_plants and (m == Mat.SAND or m == Mat.GRAVEL))
				if f & ChunkData.F_REVEALED == 0 or weathered and y < exposed_to:
					_draw_soil_cell(lx, ly, line, water_level)
					if y == surf and water_level >= surf and has_plants:
						_draw_smooth_grass(lx, ly, line, x)
					continue
			if y < band_to and f & ChunkData.F_DUG == 0 and Mat.is_solid(m):
				var submerged := water_level < surf
				# Уже вскрытые пласты обрезаем по склону, чтобы камни не торчали над землёй.
				var surface_color := _terrain_color(lx, ly, m, v)
				if submerged:
					surface_color = surface_color.lerp(Color(0.35, 0.35, 0.25), 0.42)
				_draw_clipped(lx, ly, line, surface_color, m)
				if y == surf and not submerged and has_plants:
					_draw_smooth_grass(lx, ly, line, x)
				continue
			if f & ChunkData.F_REVEALED == 0:
				_fill_rect(r, fog_color(depth, v), FOG)
				continue
			var dug := f & ChunkData.F_DUG != 0
			if dug or m == Mat.AIR or Mat.is_fluid(m):
				_draw_open_cell(lx, ly, r, m, dug, depth, v)
				if dug and f & ChunkData.F_FLUID:
					_draw_fluid(lx, ly, r, chunk.fluid[i])
				continue
			_draw_solid_cell(lx, ly, r, m, v, x, y, surf)
	# Деревья и валуны — после рельефа, чтобы рисоваться поверх.
	_b.layer = 1
	for lx in range(lx0, lx0 + columns):
		var x := x0 + lx
		var base := gen.surface_y(x) - 1
		if base < y0 + ly0 or base >= y0 + ly0 + PART:
			continue
		var f := world.feature_at(x)
		if f != WorldGen.FEATURE_NONE:
			_draw_feature(f, x, Vector2(lx * TILE + TILE * 0.5, (base - y0 + 1) * TILE))


func _draw_open_cell(lx: int, ly: int, r: Rect2, m: int, dug: bool, depth: int, v: float) -> void:
	# Задняя стена: тёмный вариант породы.
	var back: Color
	var host := _ore_host(lx, ly) if Mat.is_ore(m) else m
	if dug:
		back = rock_color(host, v).darkened(0.62).lerp(BACK, 0.5)
	else:
		back = fog_color(depth, v).darkened(0.55)
	_fill_rect(r, back, host if dug else FOG)
	# Мягкая тень под потолком.
	if dug and not _is_open(lx, ly - 1):
		_b.draw_polygon(_rect_poly(Rect2(r.position, Vector2(TILE, 12))),
			PackedColorArray([Color(0, 0, 0, 0.3), Color(0, 0, 0, 0.3), Color(0, 0, 0, 0), Color(0, 0, 0, 0)]))
	if Mat.is_fluid(m) and not dug:
		_draw_fluid(lx, ly, r, m)
		return
	# Скругляем внутренние углы туннеля.
	for corner: Vector2i in CORNERS:
		var sx := lx + corner.x
		var sy := ly + corner.y
		if _is_open(sx, ly) or _is_open(lx, sy):
			continue
		if _flags_at(sx, ly) < 0 or _flags_at(lx, sy) < 0:
			continue
		var col := _solid_color(sx, ly)
		_fill_poly(_corner_fill(r, corner), col, _solid_tex(sx, ly))


## Полигон «ушка» в углу клетки, снаружи четверти окружности радиуса ROUND.
static func _corner_fill(r: Rect2, corner: Vector2i) -> PackedVector2Array:
	var cx := r.position.x if corner.x < 0 else r.end.x
	var cy := r.position.y if corner.y < 0 else r.end.y
	var center := Vector2(cx - corner.x * ROUND, cy - corner.y * ROUND)
	var pts := PackedVector2Array([Vector2(cx, cy)])
	var steps := 5
	for s in steps + 1:
		var t := float(s) / steps * PI * 0.5
		pts.append(center + Vector2(corner.x * cos(t), corner.y * sin(t)) * ROUND)
	return pts


## Неоткрытая земля на краю пещеры тоже сохраняет общую фактуру тумана.
func _solid_tex(lx: int, ly: int) -> int:
	var f := _flags_at(lx, ly)
	if f < 0 or f & ChunkData.F_REVEALED == 0:
		return FOG
	return _mat_at(lx, ly)


func _draw_solid_cell(lx: int, ly: int, r: Rect2, m: int, v: float, x: int, y: int, surf: int) -> void:
	# Нефть — сплошная чёрная, с пузырьками (от пустоты и угля отличают по ним).
	var base := _terrain_color(lx, ly, m, v)
	var open_l := _is_open(lx - 1, ly)
	var open_r := _is_open(lx + 1, ly)
	var open_u := _is_open(lx, ly - 1)
	var open_d := _is_open(lx, ly + 1)
	# Внешние углы скругляем, если с двух сторон пустота.
	var mask := 0
	if open_u and open_l:
		mask |= 1
	if open_u and open_r:
		mask |= 2
	if open_d and open_r:
		mask |= 4
	if open_d and open_l:
		mask |= 8
	var seams := _rock_seams(lx, ly, x, y, m)
	if mask == 0 and seams == 0:
		_fill_rect(r, base, m)
	else:
		_fill_poly(_rock_outline(r, mask, seams, Vector2i(x, y)), base, m)

	# Тени по краям, обращённым к пустоте.
	var shade := base.darkened(0.28)
	if open_l and mask & 9 == 0:
		_b.draw_rect(Rect2(r.position.x, r.position.y, 3, TILE), shade)
	if open_r and mask & 6 == 0:
		_b.draw_rect(Rect2(r.end.x - 3, r.position.y, 3, TILE), shade)
	if open_d and mask & 12 == 0:
		_b.draw_rect(Rect2(r.position.x, r.end.y - 3, TILE, 3), shade)

	if m == Mat.OIL:
		_draw_oil_bubbles(r, x, y)
	elif Mat.is_ore(m):
		_draw_ore(r, m, x, y)
	elif m == Mat.MAGMA:
		_b.draw_circle(r.get_center(), TILE * 0.3, Color(1.0, 0.85, 0.3, 0.8))

	if m == Mat.TOPSOIL and y == surf and open_u:
		_draw_grass(r, x, mask)


## Пузырьки в нефти: кольца с бликом, разного размера.
func _draw_oil_bubbles(r: Rect2, x: int, y: int) -> void:
	for k in 4:
		var hx := WorldGen.hash01(x, y, 510 + k)
		var hy := WorldGen.hash01(x, y, 520 + k)
		var rad := 2.0 + WorldGen.hash01(x, y, 530 + k) * 3.5
		var p := r.position + Vector2(4 + rad + hx * (TILE - 8 - 2 * rad), 4 + rad + hy * (TILE - 8 - 2 * rad))
		_b.draw_circle(p, rad, Color(0.13, 0.12, 0.14))
		_b.draw_arc(p, rad, 0.0, TAU, 12, Color(0.42, 0.43, 0.5, 0.9), 1.2)
		_b.draw_circle(p + Vector2(-rad, -rad) * 0.35, maxf(0.8, rad * 0.25), Color(0.85, 0.87, 0.95, 0.85))


## open_sides: [лево, право, верх, низ] — вкрапления видны только у открытых сторон.
func _draw_ore(r: Rect2, m: int, x: int, y: int, open_sides: Array = []) -> void:
	var base_col := Mat.color(m)
	for k in 5:
		var hx := WorldGen.hash01(x, y, 100 + k)
		var hy := WorldGen.hash01(x, y, 200 + k)
		var hr := WorldGen.hash01(x, y, 300 + k)
		var p := r.position + Vector2(5 + hx * (TILE - 10), 5 + hy * (TILE - 10))
		var col := base_col
		if not open_sides.is_empty():
			var d := TILE
			var local := p - r.position
			if open_sides[0]:
				d = minf(d, local.x)
			if open_sides[1]:
				d = minf(d, TILE - local.x)
			if open_sides[2]:
				d = minf(d, local.y)
			if open_sides[3]:
				d = minf(d, TILE - local.y)
			col.a = clampf(1.0 - d / (FADE * TILE), 0.0, 1.0)
			if col.a <= 0.05:
				continue
		# Кристалл: шестигранник с гранью-бликом.
		var rad := 3.0 + hr * 3.5
		var gem := PackedVector2Array()
		var ph := WorldGen.hash01(x, y, 400 + k) * TAU
		for j in 6:
			var a := ph + TAU * j / 6.0
			gem.append(p + Vector2(cos(a), sin(a)) * rad)
		_b.draw_convex(gem, Color(col.darkened(0.2), col.a))
		_b.draw_convex(PackedVector2Array([gem[0], gem[1], gem[2], p]), Color(col.lightened(0.25), col.a))
		_b.draw_circle(p + Vector2(-rad * 0.3, -rad * 0.35), rad * 0.22, Color(1, 1, 1, 0.7 * col.a))


static func _grass() -> Color:
	return SNOW if snow else GRASS


func _draw_grass(r: Rect2, x: int, mask: int) -> void:
	var left := r.position.x + (ROUND * 0.6 if mask & 1 else 0.0)
	var right := r.end.x - (ROUND * 0.6 if mask & 2 else 0.0)
	var y := r.position.y
	_grass_cap([Vector2(left, y), Vector2(right, y)], x)


## Шапка травы (или снега) вдоль ломаной: толстая полоса, светлая кромка сверху,
## тёмные фестоны снизу и пучки травинок.
func _grass_cap(line: Array, x: int) -> void:
	var season := 3 if snow else season_art
	if not _edge_tex.has(season):
		_edge_tex[season] = _load("res://assets/ground/verge/%s.png" % EDGE_ART[season])
	var tex: Texture2D = _edge_tex[season]
	if tex != null:
		_edge_strip(line, tex, 0.74 if snow else 0.81)
		return
	var top := _grass()
	var lip := SNOW_DARK if snow else GRASS_LIP
	var hi := Color.WHITE if snow else GRASS_HI
	var upper := PackedVector2Array()
	for p: Vector2 in line:
		upper.append(p)
	# Фестоны: нижний край волной.
	var lower := PackedVector2Array()
	var n := 4
	for i in range(n, -1, -1):
		var t := float(i) / n
		var p := _along(line, t)
		lower.append(p + Vector2(0, 9.0 + 3.0 * absf(sin((x * n + i) * 1.7))))
	var shade := upper.duplicate()
	for p in lower:
		shade.append(p + Vector2(0, 3))
	_b.draw_colored_polygon(shade, lip)
	var body := upper.duplicate()
	body.append_array(lower)
	_b.draw_colored_polygon(body, top)
	var hl := PackedVector2Array()
	for p: Vector2 in line:
		hl.append(p + Vector2(0, 2.5))
	_b.draw_polyline(hl, hi, 2.5)
	if snow:
		return
	for k in 4:
		var t := (k + 0.5) / 4.0
		var p := _along(line, t)
		var hgt := 5.0 + WorldGen.hash01(x, k, 400) * 7.0
		_b.draw_colored_polygon(PackedVector2Array([
			p + Vector2(-3, 1), p + Vector2(3, 1),
			p + Vector2(WorldGen.hash01(x, k, 401) * 5.0 - 2.5, -hgt),
		]), GRASS_DARK if k % 2 else GRASS_HI)


## Кромка-картинка вдоль ломаной: линия земли на доле высоты at, по x — непрерывно
## по всему миру (координата от начала чанка + сам чанк), поэтому стыков нет.
func _edge_strip(line: Array, tex: Texture2D, at: float) -> void:
	var h := clampf(EDGE_PERIOD * tex.get_height() / tex.get_width(), 15.0, 22.0)
	var up := Vector2(0, h * at)
	var down := Vector2(0, h * (1.0 - at))
	var base := fposmod(chunk.cx * SIZE * TILE, EDGE_PERIOD)
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		var ua := (base + a.x) / EDGE_PERIOD
		var ub := ua + (b.x - a.x) / EDGE_PERIOD
		# v чуть внутри [0, 1]: при повторе текстуры верх не подмешивается к низу.
		_b.draw_colored_polygon(PackedVector2Array([a - up, b - up, b + down, a + down]), Color.WHITE,
			PackedVector2Array([Vector2(ua, 0.004), Vector2(ub, 0.004), Vector2(ub, 0.996), Vector2(ua, 0.996)]), tex)


## Точка на ломаной по доле длины по x.
static func _along(line: Array, t: float) -> Vector2:
	var a: Vector2 = line[0]
	var b: Vector2 = line[line.size() - 1]
	var x := lerpf(a.x, b.x, t)
	for i in line.size() - 1:
		var p: Vector2 = line[i]
		var q: Vector2 = line[i + 1]
		if x <= q.x + 0.001:
			return p.lerp(q, clampf((x - p.x) / maxf(0.001, q.x - p.x), 0.0, 1.0))
	return b


## Два открытых пласта делят один неровный контур. Кромки выработок и
## границы разведанной области продолжают совпадать с сеткой мира.
func _rock_seams(lx: int, ly: int, x: int, y: int, m: int) -> int:
	var seams := 0
	for i in ROCK_SIDES.size():
		var side := ROCK_SIDES[i]
		var f := _flags_at(lx + side.x, ly + side.y)
		if f < 0 or f & ChunkData.F_REVEALED == 0 or f & ChunkData.F_DUG:
			continue
		var other := _mat_at(lx + side.x, ly + side.y)
		if other == m or not Mat.is_solid(other):
			continue
		# Вблизи поверхности соседняя клетка может отрисовываться по сглаженной линии.
		var gen := world.gen
		var nx := x + side.x
		var lowest_surface := maxi(gen.surface_y(x), gen.surface_y(nx))
		lowest_surface = maxi(lowest_surface, gen.surface_y(mini(x, nx) - 1))
		lowest_surface = maxi(lowest_surface, gen.surface_y(maxi(x, nx) + 1))
		if mini(y, y + side.y) > lowest_surface:
			seams |= 1 << i
	return seams


## Контур клетки: углы закругляются у выработок, а стыки соседних пород
## используют одни и те же точки в мировых координатах.
static func _rock_outline(r: Rect2, mask: int, seams: int, cell: Vector2i) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in CELL_CORNERS.size():
		var corner := CELL_CORNERS[i]
		var p := r.position + Vector2(corner) * r.size
		if mask & (1 << i) == 0:
			pts.append(p)
		else:
			var center := p + Vector2(Vector2i.ONE - 2 * corner) * ROUND
			for s in 6:
				var t := PI + (i + float(s) / 5.0) * PI * 0.5
				pts.append(center + Vector2(cos(t), sin(t)) * ROUND)
		if seams & (1 << i):
			var next := CELL_CORNERS[(i + 1) % CELL_CORNERS.size()]
			var end := r.position + Vector2(next) * r.size
			var anchor := cell + (corner if i < 2 else next)
			var horizontal := i % 2 == 0
			var across := Vector2.DOWN if horizontal else Vector2.RIGHT
			var start := p if i < 2 else end
			var finish := end if i < 2 else p
			for s in [1, 2]:
				var sample: int = s if i < 2 else 3 - s
				var jitter := (WorldGen.hash01(anchor.x, anchor.y, 641 + sample * 2 + i % 2) - 0.5) * 13.0
				pts.append(start.lerp(finish, sample / 3.0) + across * jitter)
	return pts


const LEAF_SPRING := Color(0.62, 0.88, 0.32)
const LEAF_SUMMER := Color(0.31, 0.75, 0.28)
const LEAF_YELLOW := Color(0.98, 0.78, 0.2)
const LEAF_RED := Color(0.9, 0.33, 0.16)
const MARK := Color(1.0, 0.82, 0.25)


## Ёлка или лиственное — у каждого места своё, навсегда.
static func is_spruce(x: int) -> bool:
	return WorldGen.hash01(x, 77, 0) < 0.35


## Листва лиственного дерева по времени года: [доля листвы 0..1, цвет].
## Весной листья распускаются, летом зелёные, осенью желтеют (местами краснеют)
## и опадают, зимой ветки голые. У каждого дерева чуть свой срок.
static func foliage(x: int) -> Array:
	if leaf.a > 0.0:
		# Деревья чужой планеты: листва круглый год, свой цвет.
		return [1.0, leaf.lerp(leaf.darkened(0.35), WorldGen.hash01(x, 79, 0))]
	var m := fposmod(season_m - (WorldGen.hash01(x, 78, 0) - 0.5) * 0.6, 12.0)
	var autumn := LEAF_RED if WorldGen.hash01(x, 79, 0) < 0.3 else LEAF_YELLOW.lerp(Color(0.95, 0.55, 0.15), WorldGen.hash01(x, 80, 0) * 0.5)
	if m < 2.5:
		return [0.0, LEAF_SPRING]
	if m < 3.5:
		return [lerpf(0.0, 0.35, m - 2.5), LEAF_SPRING]
	if m < 4.5:
		return [lerpf(0.35, 1.0, m - 3.5), LEAF_SPRING.lerp(LEAF_SUMMER, m - 3.5)]
	if m < 8.0:
		return [1.0, LEAF_SUMMER]
	if m < 9.0:
		return [1.0, LEAF_SUMMER.lerp(autumn, m - 8.0)]
	if m < 10.5:
		return [lerpf(1.0, 0.2, (m - 9.0) / 1.5), autumn]
	if m < 11.0:
		return [lerpf(0.2, 0.0, (m - 10.5) * 2.0), autumn.darkened(0.15)]
	return [0.0, autumn]


const DECIDUOUS := ["oak", "birch", "willow", "maple", "poplar"]
const VENUS_TREES := ["venus_spiral", "venus_candelabra", "venus_coral", "venus_jelly"]
const SEASON_ART := ["spring", "summer", "autumn", "winter"]
const BUSH_ART := ["bush_spring", "bush_summer", "bush_autumn", "bush_winter"]
const EARTH_CROWN_LIMIT := 2.85 * TILE
const VENUS_CROWN_LIMIT := 2.55 * TILE


static func tree_species(gen: WorldGen, x: int) -> String:
	var variant := WorldGen.hash01(x, 24, gen.world_seed)
	if gen.planet_id == "venus":
		return VENUS_TREES[int(variant * VENUS_TREES.size())]
	if is_spruce(x):
		return "fir" if variant < 0.45 else "spruce"
	return DECIDUOUS[int(variant * DECIDUOUS.size())]


static func tree_height(gen: WorldGen, x: int, growth: float) -> float:
	return gen.tree_height(x) * TILE * _tree_growth_scale(growth)


static func _tree_growth_scale(growth: float) -> float:
	return lerpf(0.11, 1.0, pow(clampf(growth, 0.0, 1.0), 0.82))


static func _mature_tree(species: String) -> String:
	if species.begins_with("venus_"):
		return species
	if species == "spruce" or species == "fir":
		return species + ("_snow" if snow else "")
	return species + "_" + SEASON_ART[season_art]


static func _nature_picture(name: String) -> Texture2D:
	if not _nature_tex.has(name):
		_nature_tex[name] = _load("res://assets/nature/%s.png" % name)
	return _nature_tex[name]


static func _nature_bounds(tex: Texture2D, foot: Vector2, height: float) -> Rect2:
	var width := minf(height * tex.get_width() / tex.get_height(), TILE * 4.0)
	return Rect2(foot.x - width * 0.5, foot.y - height, width, height)


## Крона и ствол растут в одном масштабе по обеим осям. Ограничение берём
## и для высоты, чтобы широкие спрайты сохраняли пропорции возле соседей.
static func _tree_bounds(tex: Texture2D, foot: Vector2, height: float, width_limit: float) -> Rect2:
	var size := tex.get_size()
	size *= minf(height / size.y, width_limit / size.x)
	return Rect2(foot - Vector2(size.x * 0.5, size.y), size)


## Саженец, молодое дерево и взрослая крона сменяют друг друга по мере роста.
static func draw_young_tree(canvas: CanvasItem, gen: WorldGen, x: int, foot: Vector2, growth: float, marked: bool) -> void:
	var species := tree_species(gen, x)
	var scale_factor := _tree_growth_scale(growth)
	var height := gen.tree_height(x) * TILE * scale_factor
	var width_limit := (VENUS_CROWN_LIMIT if gen.planet_id == "venus" else EARTH_CROWN_LIMIT) * scale_factor
	var juvenile := "young_" + species
	if gen.planet_id == "earth":
		if snow:
			juvenile = "young_conifer_snow" if is_spruce(x) else "young_winter"
		elif season_art == 2 and not is_spruce(x):
			juvenile = "young_autumn"
	var to_juvenile := smoothstep(0.055, 0.20, growth)
	var to_mature := smoothstep(0.36, 0.72, growth)
	var crown := 0.0
	if to_juvenile < 1.0:
		var seedling := "young_venus_sprout" if gen.planet_id == "venus" else "young_sprout"
		if snow and gen.planet_id == "earth":
			seedling = juvenile
		crown += _draw_tree_stage(canvas, seedling, foot, height, width_limit, 1.0 - to_juvenile)
	crown += _draw_tree_stage(canvas, juvenile, foot, height, width_limit, to_juvenile * (1.0 - to_mature))
	crown += _draw_tree_stage(canvas, _mature_tree(species), foot, height, width_limit, to_mature)
	if marked:
		_draw_mark(canvas, foot - Vector2(0, crown + TILE * 0.48))


static func _draw_tree_stage(canvas: CanvasItem, pic: String, foot: Vector2, height: float, width_limit: float, alpha: float) -> float:
	if alpha <= 0.0:
		return 0.0
	var tex := _nature_picture(pic)
	if tex != null:
		var bounds := _tree_bounds(tex, foot, height, width_limit)
		canvas.draw_texture_rect(tex, bounds, false, Color(1.0, 1.0, 1.0, alpha))
		return bounds.size.y * alpha
	return 0.0


static func nature_season(month: float) -> int:
	if month < 2.0 or month >= 11.0:
		return 3
	if month < 5.0:
		return 0
	if month < 8.0:
		return 1
	return 2


## foot — точка на земле под объектом.
func _draw_feature(f: int, x: int, foot: Vector2) -> void:
	var gen := world.gen
	var variant := WorldGen.hash01(x, 24, 0)
	var pic: String
	var height: float
	if f == WorldGen.FEATURE_TREE:
		if world.growth(x) < 1.0:
			return # Рисует слой растущих деревьев.
		height = tree_height(gen, x, 1.0)
		pic = _mature_tree(tree_species(gen, x))
	elif f == WorldGen.FEATURE_BOULDER:
		height = TILE * (0.63 + variant * 0.35)
		pic = "boulder_snow" if snow else ("slate" if variant < 0.45 else "boulder")
	else:
		height = TILE * (0.68 + variant * 0.21)
		pic = BUSH_ART[season_art]
	var tex := _nature_picture(pic)
	if tex == null:
		return
	var r: Rect2
	if f == WorldGen.FEATURE_TREE:
		r = _tree_bounds(tex, foot, height, VENUS_CROWN_LIMIT if gen.planet_id == "venus" else EARTH_CROWN_LIMIT)
	else:
		r = _nature_bounds(tex, foot, height)
	_b.layer = 1
	_b.draw_texture_rect(tex, r)
	_b.layer = 2
	if f == WorldGen.FEATURE_BUSH:
		_draw_berries(x, r)
	if world.feature_marks.has(x):
		_draw_mark(_b, foot - Vector2(0, r.size.y + TILE * 0.48))
	_b.layer = 1


func _draw_berries(x: int, r: Rect2) -> void:
	for k in mini(6, floori(world.berries(x))):
		var bp := r.position + r.size * Vector2(0.26 + WorldGen.hash01(x, 40 + k, 0) * 0.48,
			0.27 + WorldGen.hash01(x, 50 + k, 0) * 0.37)
		_b.draw_circle(bp, 3.4, Color(0.54, 0.05, 0.15))
		_b.draw_circle(bp, 2.8, Color(0.91, 0.13, 0.24))
		_b.draw_circle(bp + Vector2(-1, -1), 0.9, Color(1, 0.92, 0.9))


## Значок «собрать»: жёлтый кружок со стрелкой вниз.
static func _draw_mark(canvas: Object, p: Vector2) -> void:
	canvas.draw_circle(p, 11, Color(0, 0, 0, 0.5))
	canvas.draw_circle(p, 9, MARK)
	canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(-5, -3), p + Vector2(5, -3), p + Vector2(0, 5)]), Color(0.2, 0.15, 0.05))



## Линия поверхности над столбцом x в клетках: (левый край, центр, правый край).
## Нулевой вектор — сглаживание не нужно (поверхность раскопана).
func _surface_line(x: int, surf: int, water_level: int) -> Vector3:
	var top := world.get_flags(x, surf) if world.has_chunk(x >> ChunkData.SHIFT, surf >> ChunkData.SHIFT) else 0
	if top & ChunkData.F_DUG:
		return Vector3.INF
	var gen := world.gen
	var left := gen.surface_y(x - 1)
	var right := gen.surface_y(x + 1)
	if water_level <= maxi(surf, maxi(left, right)):
		var bed := gen.lakebed_y(x, surf, water_level)
		return Vector3((gen.lakebed_y(x - 1, left, gen.water_level(x - 1)) + bed) * 0.5,
			bed, (bed + gen.lakebed_y(x + 1, right, gen.water_level(x + 1))) * 0.5)
	return Vector3((left + surf) * 0.5, surf, (surf + right) * 0.5)


## Рисует часть клетки ниже линии поверхности.
func _draw_clipped(lx: int, ly: int, line: Vector3, col: Color, ti: int) -> void:
	var pts := clip_below(lx * TILE, ly * TILE, TILE, _line_px(ly, line))
	if pts.size() >= 3:
		_fill_poly(pts, col, ti)


## Линия в пикселях чанка относительно строки ly: y-координаты (лево, центр, право).
func _line_px(ly: int, line: Vector3) -> Vector3:
	var y0 := chunk.cy * SIZE
	return (line - Vector3(y0, y0, y0)) * TILE


## Полигон: квадрат клетки, обрезанный сверху ломаной (x0,l.x)-(xm,l.y)-(x1,l.z).
static func clip_below(x0: float, top: float, size: float, l: Vector3, width := 0.0) -> PackedVector2Array:
	var bottom := top + size
	var w := width if width > 0 else size
	var xs := [x0, x0 + w * 0.5, x0 + w]
	var ls := [l.x, l.y, l.z]
	var upper: Array[Vector2] = []
	for seg in 2:
		var a := Vector2(xs[seg], ls[seg])
		var b := Vector2(xs[seg + 1], ls[seg + 1])
		var pts: Array[Vector2] = [a]
		if not is_equal_approx(a.y, b.y):
			var ts: Array[float] = []
			for yy in [top, bottom]:
				var t: float = (yy - a.y) / (b.y - a.y)
				if t > 0.0 and t < 1.0:
					ts.append(t)
			ts.sort()
			for t in ts:
				pts.append(a.lerp(b, t))
		pts.append(b)
		for p in pts:
			upper.append(Vector2(p.x, clampf(p.y, top, bottom)))
	var all_bottom := true
	for p in upper:
		if p.y < bottom - 0.01:
			all_bottom = false
	if all_bottom:
		return PackedVector2Array()
	var poly := PackedVector2Array()
	for p in upper:
		if poly.is_empty() or not poly[poly.size() - 1].is_equal_approx(p):
			poly.append(p)
	var br := Vector2(x0 + w, bottom)
	var bl := Vector2(x0, bottom)
	if not poly[poly.size() - 1].is_equal_approx(br):
		poly.append(br)
	if not poly[0].is_equal_approx(bl):
		poly.append(bl)
	return poly


func _draw_smooth_grass(lx: int, ly: int, line: Vector3, x: int) -> void:
	var l := _line_px(ly, line)
	var x0 := lx * TILE
	_grass_cap([Vector2(x0, l.x), Vector2(x0 + TILE * 0.5, l.y), Vector2(x0 + TILE, l.z)], x)


static func _rect_poly(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


## Выработка или пещера (не небо).
func _is_hole(lx: int, ly: int) -> bool:
	var f := _flags_at(lx, ly)
	return f >= 0 and f & (ChunkData.F_DUG | ChunkData.F_CAVE) != 0 and _is_open(lx, ly)



const LAVA := Color(0.95, 0.38, 0.1)
const LAVA_HOT := Color(1.0, 0.82, 0.3)


## Вода или лава в выработке; у верхней кромки — светлая гладь.
func _draw_fluid(lx: int, ly: int, r: Rect2, m: int) -> void:
	var top := _mat_at(lx, ly - 1) != m
	if m == Mat.MAGMA:
		var layer := _b.layer
		_b.layer = layer + 1
		_fill_rect(r, LAVA, Mat.MAGMA)
		var x := chunk.cx * SIZE + lx
		var y := chunk.cy * SIZE + ly
		for k in 3:
			var p := r.position + Vector2(4 + WorldGen.hash01(x, y, 500 + k) * (TILE - 8), 4 + WorldGen.hash01(x, y, 510 + k) * (TILE - 8))
			_b.draw_circle(p, 2.5 + WorldGen.hash01(x, y, 520 + k) * 3.0, LAVA_HOT)
		if top:
			_b.draw_rect(Rect2(r.position, Vector2(TILE, 5)), LAVA_HOT)
		_b.layer = layer
		return
	_b.draw_rect(r, Mat.color(Mat.WATER).lightened(0.05))
	if top:
		_b.draw_rect(Rect2(r.position, Vector2(TILE, 5)), WATER_TOP)


const WATER_TOP := Color(0.55, 0.82, 1.0, 0.98)


func _soil_shader() -> ShaderMaterial:
	var gen := world.gen
	var key := [gen.planet_id, _surface_rocks]
	var material: ShaderMaterial = _soil_materials.get(key)
	if material == null:
		material = ShaderMaterial.new()
		material.shader = preload("res://shaders/surface_soil.gdshader")
		material.set_shader_parameter("fog", _rock_tex[FOG])
		material.set_shader_parameter("sand", _rock_tex[Mat.SAND])
		material.set_shader_parameter("primary_rock", _rock_tex[_surface_rocks[0]])
		material.set_shader_parameter("secondary_rock", _rock_tex[_surface_rocks[1]])
		var hidden := fog_color(0, 0.5)
		material.set_shader_parameter("soil_color", Vector3(hidden.r, hidden.g, hidden.b))
		material.set_shader_parameter("earth", gen.planet_id == "earth")
		var planet_tint: Color = gen.geo.get("palette", Color.WHITE)
		for i in 2:
			var shade := Mat.color(_surface_rocks[i]) * planet_tint
			material.set_shader_parameter("rock_color_%d" % i, Vector3(shade.r, shade.g, shade.b))
		_soil_materials[key] = material
	return material


func _draw_soil_cell(lx: int, ly: int, line: Vector3, water_level: int) -> void:
	var l := _line_px(ly, line)
	var heights := [l.x, l.y, l.z]
	# Округляем переломы дна, сохраняя общую точку у соседних столбцов.
	if float(water_level - chunk.cy * SIZE) * TILE < maxf(l.y, maxf(l.x, l.z)):
		var rise := l.y - l.x
		var fall := l.z - l.y
		var tangent := 2.0 * rise * fall / (rise + fall) if rise * fall > 0.0 else 0.0
		heights = [l.x, (l.x + l.y) * 0.5 + (rise - tangent) * 0.125, l.y,
			(l.y + l.z) * 0.5 + (tangent - fall) * 0.125, l.z]
	var width := TILE / (heights.size() - 1)
	var water := float(water_level - chunk.cy * SIZE)
	_b.layer = SOIL_LAYER
	for i in heights.size() - 1:
		var x := lx * TILE + i * width
		var a: float = heights[i]
		var b: float = heights[i + 1]
		var pts := clip_below(x, ly * TILE, TILE, Vector3(a, (a + b) * 0.5, b), width)
		if pts.size() < 3:
			continue
		var colors := PackedColorArray()
		var uv := PackedVector2Array()
		for p in pts:
			var ground := lerpf(a, b, (p.x - x) / width) / TILE
			colors.append(Color(clampf((p.y / TILE - ground) / 8.0, 0.0, 1.0),
				clampf(0.5 + (ground - water) / 12.0, 0.0, 1.0), 0.0))
			uv.append(p / ROCK_PERIOD)
		_b.draw_polygon(pts, colors, uv)
	_b.layer = 0


## Волны рисуются шейдером по неизменным сеткам, в том числе при остановленной камере.
static func _lake_shader() -> ShaderMaterial:
	if _lake_material == null:
		_lake_material = ShaderMaterial.new()
		_lake_material.shader = preload("res://shaders/lake_water.gdshader")
		for name in ["ripples", "deep_ripples", "ice", "foam"]:
			_lake_material.set_shader_parameter(name, _load("res://assets/ground/water/%s.png" % name))
	return _lake_material


func _water_material() -> ShaderMaterial:
	return _lake_shader() if lake_material == null else lake_material


func _draw_water(lx: int, ly: int, x: int, y: int, level: int) -> void:
	var r := Rect2(lx * TILE, ly * TILE, TILE, TILE)
	var gen := world.gen
	var depth := clampf((y - level) / 16.0, 0.0, 1.0)
	var below := clampf((y + 1 - level) / 16.0, 0.0, 1.0)
	var mid := gen.surface_y(x)
	var left := clampf(((mid + gen.surface_y(x - 1)) * 0.5 - level) / 5.0, 0.0, 1.0)
	var right := clampf(((mid + gen.surface_y(x + 1)) * 0.5 - level) / 5.0, 0.0, 1.0)
	var winter := 1.0 if snow else 0.0
	var points := _rect_poly(r)
	var uv := PackedVector2Array()
	for point in points:
		uv.append(point / ROCK_PERIOD)
	_b.draw_polygon(points, PackedColorArray([Color(depth, left, winter), Color(depth, right, winter),
		Color(below, right, winter), Color(below, left, winter)]), uv)
