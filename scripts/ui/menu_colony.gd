class_name MenuColony
extends Control
## Пролёт над отдельным игровым миром. В фоне работают отрисовка мира и обычная ходьба.

const SKY := preload("res://shaders/sky.gdshader")
const TILE := ChunkView.TILE
const CAMERA_SPEED := 0.85
const MAX_VIEW_HEIGHT := 576.0
const WORLD_HEIGHT := 23.0

class Walker:
	var unit: Unit
	var outward: Array[Vector2i]
	var homeward: Array[Vector2i]
	var returning := false
	var cargo := ""

	func turn() -> void:
		returning = not returning
		unit.path = (homeward if returning else outward).duplicate()
		unit.path_i = 0
		unit.node_ok_i = -1
		unit.state = Unit.State.MOVE
		unit.task = Unit.Task.HAUL if not cargo.is_empty() and not returning else Unit.Task.GOTO
		unit.haul_stage = 1 if unit.task == Unit.Task.HAUL else 0
		unit.carry_key = cargo if unit.haul_stage == 1 else ""
		unit.carry_amount = 1 if unit.haul_stage == 1 else 0

class District:
	var buildings: Array[Project]
	var walkers: Array[Walker] = []

var _terrain := MenuTerrain.new()
var _world := WorldData.new(_terrain)
var _colony := Colony.new(_world)
var _districts := {}
var _span := Vector2i(1, 0)
var _viewport: SubViewport
var _camera: Camera2D
var _view: WorldView
var _sky: ShaderMaterial
var _picture: TextureRect
var _world_x := 17.0
var _ground_y := 0.0
var _render_clock := 0.0
var _has_frame := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	ChunkView.palette = Color.WHITE
	ChunkView.leaf = Color.TRANSPARENT
	ChunkView.ice_crust = 0.0
	_colony.research.learn("electricity")
	_viewport = SubViewport.new()
	_viewport.world_2d = World2D.new()
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	_picture = TextureRect.new()
	_picture.texture = _viewport.get_texture()
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_picture)
	_picture.hide()
	_make_sky()
	_camera = Camera2D.new()
	_viewport.add_child(_camera)
	_camera.make_current()
	_view = WorldView.new()
	_viewport.add_child(_view)
	_view.setup(_world, _colony, _camera, false)
	_view.fog.hide()
	_view.fog.set_process(false)
	_view.light.hide()
	_view.light.set_process(false)
	_view.structures._signs.hide()
	_view.set_season(false, 6.0)
	_view.fast_load = true
	_ground_y = _terrain.surface_smooth(_world_x)
	resized.connect(_resize_world)
	visibility_changed.connect(_refresh)
	_resize_world()
	_refresh()


func _make_sky() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -10
	_viewport.add_child(layer)
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sky = ShaderMaterial.new()
	_sky.shader = SKY
	_sky.set_shader_parameter("mountains", preload("res://assets/background/painted/summer/mountains.webp"))
	_sky.set_shader_parameter("forest", preload("res://assets/background/painted/summer/forest.webp"))
	_sky.set_shader_parameter("near_hills", preload("res://assets/background/painted/summer/near.webp"))
	_sky.set_shader_parameter("clouds", preload("res://assets/background/clouds.png"))
	_sky.set_shader_parameter("world_seed", float(_terrain.world_seed))
	backdrop.material = _sky
	layer.add_child(backdrop)


func _refresh() -> void:
	var active := is_visible_in_tree()
	set_process(active)
	_viewport.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	if active:
		_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	else:
		_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _resize_world() -> void:
	if size.y < 1.0 or size.x < 1.0:
		return
	var ratio := minf(1.0, MAX_VIEW_HEIGHT / size.y)
	_viewport.size = Vector2i((size * ratio).round())
	_camera.zoom = Vector2.ONE * (_viewport.size.y / (WORLD_HEIGHT * TILE))
	_place_camera()
	_stream()


func _process(delta: float) -> void:
	var dt := minf(delta, 0.1)
	_world_x += dt * CAMERA_SPEED
	var surface := _terrain.surface_smooth(_world_x)
	_ground_y = lerpf(_ground_y, surface, 1.0 - exp(-dt * 2.0))
	_place_camera()
	_stream()
	_colony.game_time += dt
	for district: District in _districts.values():
		for walker in district.walkers:
			var u := walker.unit
			u.anim += dt
			if u.state != Unit.State.MOVE:
				walker.turn()
			_colony._move(u, dt)
	_render_clock += delta
	if _render_clock >= 1.0 / 30.0:
		_render_clock = fmod(_render_clock, 1.0 / 30.0)
		_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	if not _has_frame and _view.load_progress() >= 1.0:
		_has_frame = true
		_view.fast_load = false
		_picture.show()


func _place_camera() -> void:
	_camera.position = (Vector2(_world_x, _ground_y) - Vector2(_view.origin)) * TILE
	_sky.set_shader_parameter("alt_top", -_ground_y + WORLD_HEIGHT * 0.5)
	_sky.set_shader_parameter("alt_bottom", -_ground_y - WORLD_HEIGHT * 0.5)
	_sky.set_shader_parameter("ground_alt", -_ground_y)
	_sky.set_shader_parameter("cam_x", _world_x)
	_sky.set_shader_parameter("view_w", _view_width())


func _view_width() -> float:
	return WORLD_HEIGHT * _viewport.size.x / _viewport.size.y


func _stream() -> void:
	var margin := _view_width() * 0.5 + 13.0
	var span := Vector2i(MenuTerrain.district_at(_world_x - margin), MenuTerrain.district_at(_world_x + margin))
	if span == _span:
		return
	_span = span
	for key: int in _districts.keys():
		if key < span.x or key > span.y:
			var district: District = _districts[key]
			for p in district.buildings:
				_view.structures._lamp_cache.erase(p.id)
				_view.structures._live._lamp_cache.erase(p.id)
			_districts.erase(key)
	var opened: Array[int] = []
	for key in range(span.x, span.y + 1):
		if not _districts.has(key):
			var district := District.new()
			district.buildings = _terrain.buildings(key)
			for p in district.buildings:
				p.id = _colony.next_project_id
				_colony.next_project_id += 1
			_districts[key] = district
			opened.append(key)
	_register_buildings()
	for key in opened:
		_districts[key].walkers = _make_walkers(key)
	_colony.units.clear()
	for district: District in _districts.values():
		for walker in district.walkers:
			_colony.units.append(walker.unit)
	_world.evict_outside(_view.visible_chunk_rect().grow(4))


func _register_buildings() -> void:
	_colony.projects.clear()
	_colony.interior.clear()
	_colony.room_cells.clear()
	for district: District in _districts.values():
		for p in district.buildings:
			_colony.projects.append(p)
			_colony._register_room(p)
			for c in p.cells():
				_colony.interior[c] = p.id
	_colony._rebuild_climb()
	_colony.pathing.clear_cache()


func _make_walkers(key: int) -> Array[Walker]:
	var left := key * MenuTerrain.DISTRICT
	var y := _terrain.ground(key)
	var routes := [
		[Vector2i(8, -1), Vector2i(34, -1), "wood"],
		[Vector2i(34, -1), Vector2i(12, -1), ""],
		[Vector2i(14, 4), Vector2i(28, 4), ""],
		[Vector2i(28, 4), Vector2i(12, 4), "stone"],
		[Vector2i(15, 9), Vector2i(30, 9), ""],
		[Vector2i(29, 9), Vector2i(16, 9), "iron_ore"],
		[Vector2i(16, -1), Vector2i(23, 9), ""],
	]
	var result: Array[Walker] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = (key + 317) * 15739
	for i in routes.size():
		var pair: Array = routes[i]
		var start: Vector2i = Vector2i(left, y) + pair[0]
		var goal: Vector2i = Vector2i(left, y) + pair[1]
		var outward := _colony.pathing.timed_path(start, goal, {}, 440)
		var homeward := _colony.pathing.timed_path(goal, start, {}, 440)
		if outward.is_empty() or homeward.is_empty():
			continue
		var walker := Walker.new()
		var u := Unit.new()
		var genes := Genetics.founder(rng)
		var color := Genetics.basic_color(posmod(key + i, 5))
		genes["color"] = [color, color]
		u.set_genome(genes)
		u.id = _colony.next_unit_id
		_colony.next_unit_id += 1
		u.lifespan = Unit.LIFESPAN
		walker.unit = u
		walker.outward = outward
		walker.homeward = homeward
		walker.cargo = pair[2]
		walker.returning = true
		walker.turn()
		var index := rng.randi_range(0, outward.size() - 1)
		u.pos = Vector2(start if index == 0 else outward[index - 1])
		u.path_i = index
		result.append(walker)
	return result
