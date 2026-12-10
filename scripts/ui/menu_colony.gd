class_name MenuColony
extends Control
## Пролёт над отдельным игровым миром. В фоне работают отрисовка мира и обычная ходьба.

signal first_frame_ready

const SKY := preload("res://shaders/sky.gdshader")
const MODEL_PACK := "res://assets/menu/model_sheets.res"
const TILE := ChunkView.TILE
const CAMERA_SPEED := 0.85
const WORLD_HEIGHT := 29.0
const FRAME_PATH := "user://menu_frame.dat"
const FRAME_VERSION := 1
const OPENING_LAYOUT_VERSION := 1
const WALKER_FIELDS := ["pos", "anim", "facing", "state", "task", "target", "project_id", "path_i",
	"carry_key", "carry_amount", "haul_stage", "lift_id", "riding", "lift_board", "lift_exit", "lift_wait", "no_lift_until"]

const CARGOS := [
	["", "", "wood", ""], ["iron_ore", "", "stone", ""], ["", "", "", ""], ["food", "", "", ""],
]
const OPENING_STOPS := [
	[Vector2i(11, -1), Vector2i(43, -1), Vector2i(48, -1), Vector2i(21, -1)],
	[Vector2i(37, 8), Vector2i(14, 3), Vector2i(29, 8), Vector2i(39, 8)],
	[Vector2i(37, 8), Vector2i(28, 8), Vector2i(39, 8), Vector2i(12, 8)],
	[Vector2i(12, -1), Vector2i(15, 3), Vector2i(30, 8), Vector2i(21, -1)],
]
const OPENING_SPAWNS := [Vector2i(25, -1), Vector2i(23, 3), Vector2i(32, 8), Vector2i(19, 1)]
const OPENING_CARGOS := [
	["", "wood", "", ""], ["food", "", "food", ""], ["", "food", "", ""], ["", "", "wood", ""],
]

class Walker:
	var unit: Unit
	var stops: Array[Vector2i] = []
	var cargo: Array
	var next_stop := 0
	var wait := 0.0
	var pause := 4.0
	var use_lift := false

class District:
	var buildings: Array[Project]
	var layer: StructureLayer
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
var _water: ShaderMaterial
var _picture: TextureRect
var _world_x := 30.0
var _camera_y := 0.0
var _has_frame := false
var _frame_saved := false
var _resume := {}
var _opening_seed := randi()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	ChunkView.palette = Color.WHITE
	ChunkView.leaf = Color.TRANSPARENT
	ChunkView.ice_crust = 0.0
	_colony.research.learn("electricity")
	_colony.power_made = 50
	_resume = _read_frame()
	_opening_seed = int(_resume.get("opening_seed", _opening_seed))
	_world_x = _resume.get("x", _world_x)
	_camera_y = _resume.get("y", _terrain.relief(_world_x))
	_colony.game_time = _resume.get("time", 0.0)
	_viewport = SubViewport.new()
	_viewport.world_2d = World2D.new()
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	_picture = TextureRect.new()
	_picture.texture = _viewport.get_texture()
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_picture)
	_picture.hide()
	_make_sky()
	_camera = Camera2D.new()
	_viewport.add_child(_camera)
	_camera.make_current()
	_view = WorldView.new()
	_view.origin = WorldData.chunk_of(floori(_world_x), floori(_camera_y)) * ChunkData.SIZE
	_viewport.add_child(_view)
	_view.setup(_world, _colony, _camera, load(MODEL_PACK), false)
	_view.stream_meshes = true
	_water = ChunkView._lake_shader().duplicate()
	_view.lake_material = _water
	_view.units_layer.set_process(false)
	_view.fog.hide()
	_view.fog.set_process(false)
	_view.light.hide()
	_view.light.set_process(false)
	_view.set_season(false, 6.0)
	_view.fast_load = true
	resized.connect(_resize_world)
	get_viewport().size_changed.connect(_resize_world)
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
		_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	else:
		_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _resize_world() -> void:
	if size.y < 1.0 or size.x < 1.0:
		return
	var pixel_scale := get_viewport().get_stretch_transform().get_scale()
	_viewport.size = Vector2i((size * pixel_scale).round()).max(Vector2i.ONE)
	_camera.zoom = Vector2.ONE * (_viewport.size.y / (WORLD_HEIGHT * TILE))
	_sky.set_shader_parameter("view_w", _view_width())
	_place_camera()
	_stream()


func _process(delta: float) -> void:
	if not _has_frame:
		if _view.load_progress() < 1.0:
			return
		for district: District in _districts.values():
			if not district.layer.static_ready():
				return
		_has_frame = true
		_view.fast_load = false
		_view.units_layer._process(0.0)
		_view.units_layer.set_process(true)
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
		if not is_inside_tree():
			return
		_picture.show()
		first_frame_ready.emit()
		return
	_frame_saved = false
	var dt := minf(delta, 0.1)
	_world_x += dt * CAMERA_SPEED
	_camera_y = lerpf(_camera_y, _terrain.relief(_world_x), 1.0 - exp(-dt * 1.8))
	_colony.game_time += dt
	_place_camera()
	_stream()
	for key in range(_span.x, _span.y + 1):
		for walker: Walker in _districts[key].walkers:
			_tick_walker(walker, dt)
	_colony._lifts_tick(dt)


func _place_camera() -> void:
	_camera.position = (Vector2(_world_x, _camera_y) - Vector2(_view.origin)) * TILE
	_sky.set_shader_parameter("alt_top", -_camera_y + WORLD_HEIGHT * 0.5)
	_sky.set_shader_parameter("alt_bottom", -_camera_y - WORLD_HEIGHT * 0.5)
	_sky.set_shader_parameter("ground_alt", -_camera_y)
	_sky.set_shader_parameter("cam_x", _world_x)
	_sky.set_shader_parameter("animation_clock", _colony.game_time)
	_water.set_shader_parameter("animation_clock", _colony.game_time)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_frame()


func _exit_tree() -> void:
	save_frame()


func save_frame() -> void:
	if not _has_frame or _frame_saved:
		return
	var residents := {}
	var lifts := {}
	for district: District in _districts.values():
		for p in district.buildings:
			if p.kind == Project.Kind.LIFT:
				lifts[p.id] = [p.lift_pos, p.lift_dir, p.lift_dwell]
		for walker in district.walkers:
			var unit := walker.unit
			var state := {"path": unit.path}
			for field: String in WALKER_FIELDS:
				state[field] = unit.get(field)
			var pose := _view.units_layer.capture_menu_pose(unit.id) if is_instance_valid(_view) and is_instance_valid(_view.units_layer) else {}
			residents[unit.id] = {"unit": state, "index": walker.next_stop, "wait": walker.wait, "pose": pose}
	var temp := FRAME_PATH + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file != null:
		file.store_var({"version": FRAME_VERSION, "x": _world_x, "y": _camera_y, "time": _colony.game_time,
			"walkers": residents, "lifts": lifts, "opening_layout": OPENING_LAYOUT_VERSION, "opening_seed": _opening_seed})
		file.close()
		_frame_saved = DirAccess.rename_absolute(temp, FRAME_PATH) == OK


static func _read_frame() -> Dictionary:
	var file := FileAccess.open(FRAME_PATH, FileAccess.READ)
	if file == null:
		return {}
	var state = file.get_var()
	if not (state is Dictionary and state.get("version") == FRAME_VERSION):
		return {}
	if not is_finite(float(state.get("x", NAN))) or not is_finite(float(state.get("y", NAN))):
		return {}
	return state


static func _district_id(key: int) -> int:
	return 2 * key if key >= 0 else -2 * key - 1


func _view_width() -> float:
	return WORLD_HEIGHT * _viewport.size.x / _viewport.size.y


func _stream() -> void:
	var half := _view_width() * 0.5
	# Не выгружаем жителей, пока дальняя точка их маршрута ещё может быть в кадре.
	var first := MenuTerrain.district_at(_world_x - half - MenuTerrain.DISTRICT - 4.0)
	var last := MenuTerrain.district_at(_world_x + half + 13.0)
	var span := Vector2i(first, last)
	if span == _span:
		return
	_span = span
	for key: int in _districts.keys():
		if key < first or key > last + 1:
			_districts[key].layer.queue_free()
			_districts.erase(key)
	for key in range(first, last + 2):
		if not _districts.has(key):
			var district := District.new()
			district.buildings = _terrain.buildings(key)
			for i in district.buildings.size():
				var p := district.buildings[i]
				p.id = _district_id(key) * 64 + i + 1
				var saved: Array = _resume.get("lifts", {}).get(p.id, [])
				if not saved.is_empty():
					p.lift_pos = saved[0]
					p.lift_dir = saved[1]
					p.lift_dwell = saved[2]
			var layer := StructureLayer.new()
			layer.static_projects = district.buildings
			layer.view = _view
			layer.colony = _colony
			layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			layer.z_index = 5
			_view.add_child(layer)
			district.layer = layer
			_districts[key] = district
	_register_buildings()
	_colony.units.clear()
	for key in range(first, last + 1):
		var district: District = _districts[key]
		if district.walkers.is_empty():
			district.walkers = _make_walkers(key)
		for walker in district.walkers:
			_colony.units.append(walker.unit)
	_world.evict_outside(_view.visible_chunk_rect().grow(4))
	_terrain.trim_layouts(first - 5, last + 5)
	_resume.clear()


func _register_buildings() -> void:
	_colony.projects.clear()
	_colony._by_id_n = -1
	_colony.deck.clear()
	_colony.interior.clear()
	_colony.room_cells.clear()
	for district: District in _districts.values():
		for p in district.buildings:
			_colony.projects.append(p)
			_colony._register_room(p)
			_colony._register_deck(p)
			for c in p.cells():
				_colony.interior[c] = p.id
	_colony._rebuild_climb()
	_colony.pathing.clear_cache()


func _walker_stops(key: int) -> Array:
	if key == MenuTerrain.OPENING_DISTRICT:
		return OPENING_STOPS
	var here := key * MenuTerrain.DISTRICT
	var next := here + MenuTerrain.DISTRICT
	var stairs := here + _terrain.stairs_x(key)
	var next_stairs := next + _terrain.stairs_x(key + 1)
	var street := _terrain.height_of(key) - 1
	var next_street := _terrain.height_of(key + 1) - 1
	var side := _terrain.side_floor(key)
	var gallery := _terrain.gallery_floor(key)
	var next_gallery := _terrain.gallery_floor(key + 1)
	var branch := _terrain.loft_floor(key)
	if branch == street:
		branch = side
	return [
		[Vector2i(stairs - 2, street), Vector2i(next_stairs - 2, next_street), Vector2i(next_stairs + 4, next_gallery), Vector2i(stairs - 3, side)],
		[Vector2i(stairs - 3, _terrain.deep_floor(key)), Vector2i(next_stairs + 4, next_gallery), Vector2i(next + 11, next_street), Vector2i(here + 11, street)],
		[Vector2i(here + 11, street), Vector2i(stairs - 3, branch), Vector2i(next_stairs - 3, _terrain.side_floor(key + 1)), Vector2i(next_stairs - 2, next_street)],
		[Vector2i(stairs - 3, gallery), Vector2i(stairs + 4, gallery), Vector2i(next_stairs - 3, next_gallery), Vector2i(stairs - 3, side)],
	]


func _make_walkers(key: int) -> Array[Walker]:
	var result: Array[Walker] = []
	var rng := RandomNumberGenerator.new()
	var opening := key == MenuTerrain.OPENING_DISTRICT
	rng.seed = _opening_seed if opening else (key + 317) * 15739
	var colors: Array[Color] = []
	if opening:
		colors = Genetics.starting_palette(rng)
	var stops := _walker_stops(key)
	# Старые маршруты могли проходить по убранной шахте. Камера и остальные жители продолжают движение с сохранённого места.
	var old_opening := key in [MenuTerrain.OPENING_DISTRICT - 1, MenuTerrain.OPENING_DISTRICT] \
		and int(_resume.get("opening_layout", 0)) != OPENING_LAYOUT_VERSION
	var saved_walkers: Dictionary = {} if old_opening else _resume.get("walkers", {})
	for i in stops.size():
		var walker := Walker.new()
		walker.stops.assign(stops[i])
		walker.use_lift = not opening and i < 2
		walker.cargo = OPENING_CARGOS[i] if opening else CARGOS[i]
		walker.pause = rng.randf_range(3.0, 7.0)
		var u := Unit.new()
		var genes := Genetics.founder(rng)
		var color := colors[i] if opening else Genetics.bright_color(rng)
		genes["color"] = [color, color]
		genes["eyes"] = [1, 1]
		u.set_genome(genes)
		u.id = _district_id(key) * stops.size() + i + 1
		u.lifespan = Unit.LIFESPAN
		u.anim = rng.randf_range(0.0, 12.0)
		walker.unit = u
		var leg := 0 if opening else rng.randi_range(0, walker.stops.size() - 1)
		u.pos = Vector2(OPENING_SPAWNS[i] if opening else walker.stops[leg])
		_depart(walker, leg)
		var step := 0 if opening else rng.randi_range(0, u.path.size() - 1)
		if step > 0:
			u.pos = Vector2(u.path[step - 1])
			u.path_i = step
		var saved: Dictionary = saved_walkers.get(u.id, {})
		if not saved.is_empty():
			for field: String in WALKER_FIELDS:
				u.set(field, saved["unit"][field])
			u.path.assign(saved["unit"]["path"])
			walker.next_stop = saved["index"]
			walker.wait = saved["wait"]
			_view.units_layer.restore_menu_pose(u.id, saved["pose"])
		result.append(walker)
	return result


func _tick_walker(walker: Walker, dt: float) -> void:
	var u := walker.unit
	u.anim += dt
	if u.state == Unit.State.MOVE:
		_colony._move(u, dt)
		if u.state == Unit.State.MOVE:
			return
		walker.wait = walker.pause
		_set_activity(u)
		return
	walker.wait -= dt
	if walker.wait <= 0.0:
		_depart(walker, walker.next_stop)


func _set_activity(u: Unit) -> void:
	u.state = Unit.State.WORK
	u.carry_key = ""
	u.carry_amount = 0
	u.haul_stage = 0
	u.task = Unit.Task.NONE
	u.project_id = _colony.interior.get(u.cell(), 0)
	var room := _colony.project_by_id(u.project_id)
	if room == null:
		return
	match room.purpose:
		RoomType.FARM:
			u.task = Unit.Task.FARM
		RoomType.LAB:
			u.task = Unit.Task.RESEARCH
		RoomType.DINING:
			u.task = Unit.Task.EAT
		RoomType.HEARTH, RoomType.FORGE, RoomType.GENERATOR, RoomType.KILN:
			u.task = Unit.Task.CRAFT


func _depart(walker: Walker, stop: int) -> void:
	var u := walker.unit
	walker.next_stop = (stop + 1) % walker.stops.size()
	u.path = _walk_path(u.cell(), walker.stops[walker.next_stop], walker.use_lift)
	u.path_i = 0
	u.node_ok_i = -1
	u.state = Unit.State.MOVE
	u.project_id = 0
	u.carry_key = walker.cargo[stop]
	u.haul_stage = 0 if u.carry_key.is_empty() else 1
	u.carry_amount = u.haul_stage
	u.task = Unit.Task.HAUL if u.haul_stage == 1 else Unit.Task.GOTO


func _walk_path(from: Vector2i, to: Vector2i, use_lift := false) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	var from_district := MenuTerrain.district_at(from.x)
	var to_district := MenuTerrain.district_at(to.x)
	if from.y == _terrain.land_y(from.x) - 1 and to.y == _terrain.land_y(to.x) - 1:
		var step := signi(to.x - from.x)
		var x := from.x
		while x != to.x:
			x += step
			path.append(Vector2i(x, _terrain.land_y(x) - 1))
	elif from_district == to_district:
		from = _append_floor_change(path, from, from_district, to.y, use_lift)
		_append_leg(path, from, to)
	else:
		var gallery_start := _terrain.gallery_floor(from_district)
		var start := _append_floor_change(path, from, from_district, gallery_start, use_lift)
		var end := _append_gallery(path, start, from_district, to_district)
		_append_leg(path, _append_floor_change(path, end, to_district, to.y, use_lift), to)
	return path


func _append_floor_change(path: Array[Vector2i], from: Vector2i, district: int, floor_y: int, use_lift: bool) -> Vector2i:
	if from.y == floor_y:
		return from
	if district != MenuTerrain.OPENING_DISTRICT:
		return _append_stairs(path, from, _terrain.route_shaft(district, from.y, floor_y, use_lift), floor_y)
	var dining := MenuTerrain.OPENING_DINING_FLOOR
	if mini(from.y, floor_y) < dining and maxi(from.y, floor_y) > dining:
		var first_stairs := MenuTerrain.OPENING_ENTRANCE if from.y < dining else MenuTerrain.OPENING_LOWER_STAIRS
		from = _append_stairs(path, from, first_stairs, dining)
	var stairs := MenuTerrain.OPENING_ENTRANCE if mini(from.y, floor_y) < dining else MenuTerrain.OPENING_LOWER_STAIRS
	return _append_stairs(path, from, stairs, floor_y)


static func _append_stairs(path: Array[Vector2i], from: Vector2i, x: int, floor_y: int) -> Vector2i:
	var landing := Vector2i(x, from.y)
	var end := Vector2i(x, floor_y)
	_append_leg(path, from, landing)
	_append_leg(path, landing, end)
	return end


func _append_gallery(path: Array[Vector2i], start: Vector2i, first: int, last: int) -> Vector2i:
	var step := signi(last - first)
	for key in range(first, last, step):
		var next := key + step
		var x := maxi(key, next) * MenuTerrain.DISTRICT + MenuTerrain.JOINT
		var seam := Vector2i(x, start.y)
		var floor_y := _terrain.gallery_floor(next)
		_append_leg(path, start, seam)
		start = Vector2i(x, floor_y)
		_append_leg(path, seam, start)
	return start


static func _append_leg(path: Array[Vector2i], from: Vector2i, to: Vector2i) -> void:
	var step := (to - from).sign()
	while from != to:
		from += step
		path.append(from)
