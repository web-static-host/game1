class_name WorldView
extends Node2D
## Показывает мир вокруг камеры: создаёт/удаляет ChunkView, генерирует чанки
## с ограничением по времени на кадр и сдвигает начало координат (origin shifting),
## чтобы float-координаты не теряли точность на огромных глубинах и высотах.

const TILE := ChunkView.TILE
const SIZE := ChunkData.SIZE
const CHUNK_PX := TILE * SIZE
const MARGIN := 1
const SHIFT_DISTANCE := 16 * CHUNK_PX
const GEN_BUDGET_USEC := 6000
const STREAM_BUDGET_USEC := 3200
## Пока виден экран загрузки — куски строятся без оглядки на плавность (кадр всё равно закрыт).
const LOAD_BUDGET_USEC := 60000
var fast_load := false
## Неизменяемый фон меню готовит геометрию по четвертям до входа в кадр.
var stream_meshes := false
var lake_material: ShaderMaterial
var preparation_deadline := 0

var world: WorldData
var colony: Colony
var camera: Camera2D
var structures: StructureLayer
var units_layer: UnitLayer
var fog: FogLayer
var light: LightLayer
var fx: SeasonFx
var _young_trees: Node2D
## Клетка мира, находящаяся в локальной точке (0, 0).
var origin := Vector2i.ZERO
var _views := {}


func setup(p_world: WorldData, p_colony: Colony, p_camera: Camera2D, model_pack: Resource = null, dynamic_structures := true) -> void:
	world = p_world
	colony = p_colony
	camera = p_camera
	_young_trees = Node2D.new()
	_young_trees.z_index = 1
	_young_trees.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_young_trees.draw.connect(_draw_young_trees)
	add_child(_young_trees)
	if dynamic_structures:
		structures = StructureLayer.new()
		structures.view = self
		structures.colony = colony
		structures.z_index = 5
		# Картинки комнат рендерятся крупнее и уменьшаются — со сглаживанием.
		structures.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(structures)
	units_layer = UnitLayer.new()
	units_layer.model_pack = model_pack
	units_layer.view = self
	units_layer.colony = colony
	units_layer.z_index = 10
	add_child(units_layer)
	fx = SeasonFx.new()
	fx.view = self
	fx.colony = colony
	fx.z_index = 12
	add_child(fx)
	light = LightLayer.new()
	light.view = self
	light.colony = colony
	light.z_index = 15
	add_child(light)
	fog = FogLayer.new()
	fog.view = self
	fog.colony = colony
	fog.z_index = 20
	add_child(fog)


func cell_to_local(c: Vector2i) -> Vector2:
	return Vector2(c - origin) * TILE


func local_to_cell(p: Vector2) -> Vector2i:
	return origin + Vector2i(floori(p.x / TILE), floori(p.y / TILE))


func screen_to_cell(screen_pos: Vector2) -> Vector2i:
	var local := get_viewport().get_canvas_transform().affine_inverse() * screen_pos
	return local_to_cell(to_local(local))


## Точка экрана в координатах мира (в клетках, дробно).
func screen_to_world_cells(screen_pos: Vector2) -> Vector2:
	var local := to_local(get_viewport().get_canvas_transform().affine_inverse() * screen_pos)
	return Vector2(origin) + local / TILE


## Клетка мира в центре экрана.
func camera_cell() -> Vector2i:
	return local_to_cell(camera.position)


## Переносит камеру к клетке мира.
func focus_cell(c: Vector2i) -> void:
	origin = Vector2i(c.x >> 5 << 5, c.y >> 5 << 5)
	camera.position = cell_to_local(c) + Vector2(TILE, TILE) * 0.5
	_reposition_all()


func _process(_delta: float) -> void:
	if world == null:
		return
	if stream_meshes:
		preparation_deadline = Time.get_ticks_usec() + (LOAD_BUDGET_USEC if fast_load else STREAM_BUDGET_USEC)
	_shift_origin_if_needed()
	_update_chunks()
	_redraw_dirty()
	_young_trees.queue_redraw()


func _draw_young_trees() -> void:
	var half := get_viewport_rect().size * 0.5 / camera.zoom
	var left := local_to_cell(camera.position - half)
	var right := local_to_cell(camera.position + half)
	var offset_growth := colony.tree_growth_offset()
	for x in range(left.x - 3, right.x + 4):
		var plant = world.plants.get(x)
		if plant == null or plant["t"] != WorldGen.FEATURE_TREE or float(plant["g"]) >= 1.0:
			continue
		var y := world.gen.surface_y(x)
		if y < left.y or y > right.y + 8 or not _views.has(WorldData.chunk_of(x, y - 1)):
			continue
		var foot := cell_to_local(Vector2i(x, y)) + Vector2(TILE * 0.5, 0.0)
		var growth := minf(1.0, float(plant["g"]) + offset_growth)
		ChunkView.draw_young_tree(_young_trees, world.gen, x, foot, growth, world.feature_marks.has(x))


func _shift_origin_if_needed() -> void:
	var p := camera.position
	if absf(p.x) < SHIFT_DISTANCE and absf(p.y) < SHIFT_DISTANCE:
		return
	var shift := Vector2i(floori(p.x / CHUNK_PX), floori(p.y / CHUNK_PX)) * SIZE
	origin += shift
	camera.position -= Vector2(shift) * TILE
	_reposition_all()


func _reposition_all() -> void:
	for key in _views:
		_views[key].position = cell_to_local(key * SIZE)


func visible_chunk_rect() -> Rect2i:
	var half := get_viewport_rect().size * 0.5 / camera.zoom
	var a := local_to_cell(camera.position - half)
	var b := local_to_cell(camera.position + half)
	var ca := WorldData.chunk_of(a.x, a.y) - Vector2i(MARGIN, MARGIN)
	var cb := WorldData.chunk_of(b.x, b.y) + Vector2i(MARGIN, MARGIN)
	return Rect2i(ca, cb - ca + Vector2i.ONE)


func _update_chunks() -> void:
	var rect := visible_chunk_rect()
	# Удаляем далёкие представления.
	var keep := rect.grow(1)
	for key in _views.keys():
		if not keep.has_point(key):
			_views[key].queue_free()
			_views.erase(key)
	# Создаём недостающие, ближайшие к центру — первыми, в пределах бюджета времени.
	var center := WorldData.chunk_of(camera_cell().x, camera_cell().y)
	var missing: Array[Vector2i] = []
	for cy in range(rect.position.y, rect.end.y):
		for cx in range(rect.position.x, rect.end.x):
			var key := Vector2i(cx, cy)
			if not _views.has(key):
				missing.append(key)
	missing.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return (a - center).length_squared() < (b - center).length_squared())
	if not fast_load and stream_meshes and not missing.is_empty():
		missing.resize(1)
	var start := Time.get_ticks_usec()
	var created := false
	for key in missing:
		if Time.get_ticks_usec() - start > (LOAD_BUDGET_USEC if fast_load else GEN_BUDGET_USEC) and not _views.is_empty():
			break
		var c := world.get_chunk(key.x, key.y)
		var v := ChunkView.new()
		v.lake_material = lake_material
		v.setup(world, c, stream_meshes)
		v.position = cell_to_local(key * SIZE)
		add_child(v)
		_views[key] = v
		created = true
		# Соседям нужно дорисовать общие края.
		if not stream_meshes:
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if _views.has(key + d):
					world.dirty[key + d] = true
	if stream_meshes and (fast_load or not created):
		_prepare_streamed_meshes(rect, center)
	# Держим в памяти чанки с запасом вокруг экрана.
	if world.chunks.size() > 1500:
		world.evict_outside(rect.grow(8))


func _prepare_streamed_meshes(rect: Rect2i, center: Vector2i) -> void:
	var pending: Array[Vector2i] = []
	for key: Vector2i in _views:
		if rect.has_point(key) and not _views[key].mesh_ready():
			pending.append(key)
	pending.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return (a - center).length_squared() < (b - center).length_squared())
	for key in pending:
		if Time.get_ticks_usec() >= preparation_deadline:
			return
		# Для бесшовных краёв нужны данные соседей. Их модели рисовать пока рано.
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var other := key + Vector2i(dx, dy)
				if not world.has_chunk(other.x, other.y):
					world.get_chunk(other.x, other.y)
					if Time.get_ticks_usec() >= preparation_deadline:
						return
		var view: ChunkView = _views[key]
		while not view.mesh_ready() and Time.get_ticks_usec() < preparation_deadline:
			view.prepare_part(preparation_deadline)


## Сколько из видимых кусков мира уже построено (0..1) — для экрана загрузки.
func load_progress() -> float:
	if world == null:
		return 0.0
	var rect := visible_chunk_rect()
	var total := rect.size.x * rect.size.y
	if total <= 0:
		return 1.0
	var have := 0
	for cy in range(rect.position.y, rect.end.y):
		for cx in range(rect.position.x, rect.end.x):
			var chunk_view: ChunkView = _views.get(Vector2i(cx, cy))
			if chunk_view != null and chunk_view.mesh_ready():
				have += 1
	return float(have) / total


## Снег и сезонные спрайты. Для частиц хранится также дробный месяц.
func set_season(winter: bool, month: float) -> void:
	ChunkView.season_m = fposmod(snappedf(month, 0.25), 12.0)
	var art := ChunkView.nature_season(month) if world.gen.planet_id == "earth" else ChunkView.season_art
	if ChunkView.snow == winter and ChunkView.season_art == art:
		return
	ChunkView.snow = winter
	ChunkView.season_art = art
	# Снег и листва — только у поверхности (земля, деревья, озёра): глубокие куски не трогаем
	# (раньше перерисовывались все загруженные — рывок на каждой смене сезона).
	var size := ChunkData.SIZE
	for key: Vector2i in _views:
		var x0 := key.x * size
		var lo := 1 << 30
		var hi := -(1 << 30)
		for x in [x0, x0 + size / 2, x0 + size - 1]:
			var sy := world.gen.surface_y(x)
			lo = mini(lo, mini(sy, world.gen.water_level(x)))
			hi = maxi(hi, sy)
		var top := key.y * size
		if top + size - 1 >= lo - 16 and top <= hi + 30:
			_views[key].redraw_all()


func _redraw_dirty() -> void:
	for key in world.dirty:
		var v: ChunkView = _views.get(key)
		if v != null:
			v.redraw_all()
	world.dirty.clear()
	for q: Vector2i in world.dirty_parts:
		var v: ChunkView = _views.get(Vector2i(q.x >> 1, q.y >> 1))
		if v != null:
			v.redraw_part((q.x & 1) + 2 * (q.y & 1))
	world.dirty_parts.clear()
