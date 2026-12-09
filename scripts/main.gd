extends Node2D
## Точка входа: собирает мир, колонию, камеру, интерфейс; режимы стройки,
## сохранение и оффлайн-прогресс.

const AUTOSAVE_SEC := 30.0
## Сколько времени отсутствия засчитывается (стимул заходить регулярно).
const OFFLINE_CAP_SEC := 1.0 * 3600.0
## Повышенные скорости доступны только скриптам замера производительности.
const SPEEDS := [1.0, 2.0, 10.0, 20.0]
## Сколько миллисекунд кадра можно отдать симуляции.
const SIM_BUDGET_MS := 30.0
## Сколько стоит секунда игры (мс), скользящее среднее — по нему режем шаг.
## Сколько игровых секунд симулировать за кадр, чтобы уложиться в бюджет (подстраивается).
var _step_cap := 2.0
const STATUS_INTERVAL := 0.2

var world: WorldData
var colony: Colony
## Все миры (Земля и планеты) и полёты; на экране — мир _planet.
var universe := Universe.new()
var _planet := "earth"
## Камера в прошлом кадре (позиция, зум) — фон подстраивается, только пока она движется.
var _sky_cam := Vector3.ZERO
var _cameras := {}
## Сборка экспедиции: космодром, планета, экипаж, груз.
var _launch := {}
var world_view: WorldView
var camera: CameraController
var hud: Hud
var _audio: GameAudio
var _audio_ready := false
var _rewarded_ads: RewardedAds
var mode := Hud.Mode.LOOK
var _sky: ColorRect
## Высота земли, к которой привязан фон (y клетки): самая низкая земля на экране, сглаженно.
var _sky_ground := NAN
var _night: CanvasModulate
var _speed_idx := 0
## Средняя цена секунды игры, мс (см. _process).
var _sim_cost := 0.0
var _autosave := 0.0
var _status_timer := 0.0
var _home := Vector2i.ZERO
var _paused_at := 0.0
## Игра в фоне: пока игрок вышел, гаврики работают (оффлайн-прогресс). По умолчанию — нет.
var _background := false
## Приложение свёрнуто — симуляция стоит.
var _away := false
var _restarting := false
## Мир (отдельная игра), в который играем; пусто — старый режим одного файла.
var _world_id := ""
## Варианты постройки над водой: [[вид, рамка], ...].
var _water_options := []
var _drag_start := Vector2i.ZERO
var _pending := Rect2i()
var _pending_kind := 0
var _pending_workers := 1
var _pending_material := "wood"
## Крепь комнаты при постановке ("" — из материала стен).
var _pending_support := ""
## Что показано в информационной панели: [вид, id] — чтобы обновлять текст.
var _info_target := []
## [id гаврика или ["project", id], Callable] — карточка открыта из списка: при закрытии
## вернуться в него.
var _card_back := []
## Тряска камеры при землетрясении, сек.
var _shake := 0.0
## Ширина комнаты для установки и кого отправляем в точку.
var _room_w := 6
var _send_unit := 0


## Выбранный в карточке материал для перестройки стен: id комнаты -> материал.
## На сколько метров продлевать шахту, тоннель или лифт (кнопки «Продлить»).
var _extend_len := 5
## Фильтры в списках выбора гавриков: только без пары, только по призванию.
var _pick_filters := {"single": false, "calling": false, "mutant": false}
## Занятого гаврика при назначении: false — сразу на новое место, true — сначала доделает своё.
var _finish_first := false
## Показаны места, куда может сесть следующий корабль.
var _landing_on := false


func _toggle_landing() -> void:
	_landing_on = not _landing_on
	_refresh_landing()


## Места посадки на карте (пунктиром; первое — куда сядет следующий корабль).
func _refresh_landing() -> void:
	var spots: Array[Rect2i] = []
	if _landing_on:
		for x in colony.landing_spots(12):
			var s := world.gen.surface_y(x)
			spots.append(Rect2i(x, s - 3, 9, 3))
		if spots.is_empty():
			hud.log_event("Ровных мест для посадки (9 клеток одной высоты) рядом нет — корабль сядет прямо на базу", "warning")
		else:
			# Отдалить и показать места правее карточки (она занимает левую часть экрана).
			world_view.camera.zoom = Vector2(0.45, 0.45)
			var cells_wide := get_viewport().get_visible_rect().size.x / world_view.camera.zoom.x / ChunkView.TILE
			world_view.focus_cell(spots[0].get_center() - Vector2i(int(cells_wide * 0.2), 0))
	world_view.structures.landing = spots
	world_view.structures.queue_redraw()
## На сколько метров сверлить буром.
var _drill_len := 10
## Сдвиг комнаты: куда (0 ←, 1 →, 2 ↑, 3 ↓) и на сколько.
var _move_dir_i := 0
var _move_len := 3
## Куда будет бурить ставимый бур-лифт (выбирают до постановки, потом не меняется).
var _dl_dir := Vector2i.DOWN
const DL_DIRS: Array[Vector2i] = [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]
const DL_DIR_NAMES := ["↓ вниз", "↑ вверх", "← влево", "→ вправо"]
const MOVE_DIRS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
var _wall_choice := {}

func _ready() -> void:
	# Шрифт игры — и для подписей в мире (они берут шрифт по умолчанию).
	ThemeDB.fallback_font = Fonts.bold()
	ModelSprites.enabled = bool(Settings.get_value("models"))
	_background = bool(Settings.get_value("background"))
	# Что запускаем: мир и сохранение из меню; без меню (инструменты) — один файл, как раньше.
	_world_id = str(Worlds.launch.get("world", ""))
	var meta := Worlds.meta(_world_id) if not _world_id.is_empty() else {}
	var data := {}
	if _world_id.is_empty():
		data = SaveSystem.load_data()
	elif not str(Worlds.launch.get("save", "")).is_empty():
		data = Worlds.load_save(_world_id, Worlds.launch["save"])
	var seed_value := int(data["seed"]) if data.has("seed") else int(meta.get("seed", _new_seed()))
	# Старые сохранения (без версии генерации) — на первой версии, чтобы мир не изменился.
	var gen_version := int(data.get("gen", 1)) if data.has("seed") else WorldGen.LATEST
	world = WorldData.new(WorldGen.new(seed_value, gen_version))
	colony = Colony.new(world)
	ResourceHints.planet = "earth"
	_home = Vector2i(0, world.gen.surface_y(0))
	_build_scene()
	universe.base_seed = seed_value
	_hook(universe.add_world("earth", world, colony))
	universe.arrived.connect(_on_arrived)

	var start := _home + Vector2i(0, -3)
	if data.is_empty():
		colony.disasters = bool(meta.get("disasters", true))
		colony.start_new(_home.x)
	else:
		SaveSystem.apply(data, world, colony)
		var cam: Array = data.get("camera", [])
		if cam.size() == 2:
			start = Vector2i(int(cam[0]), int(cam[1]))
		var n0 := universe.worlds.size()
		universe.load_dict(data.get("universe", {}))
		universe.share_research()
		for i in range(n0, universe.worlds.size()):
			_hook(universe.worlds[i])
		for k in data.get("cameras", {}):
			var cc: Array = data["cameras"][k]
			_cameras[str(k)] = Vector2i(int(cc[0]), int(cc[1]))
		# Время отсутствия засчитывается, только когда продолжают с автосохранения
		# (вышли и вернулись), а не когда загружают старое сохранение.
		if _world_id.is_empty() or bool(Worlds.launch.get("offline", false)):
			_apply_offline(float(data.get("saved_at", 0.0)))
		universe.restore_reward_boosts(str(data.get("active", "earth")))
	hud.world_id = _world_id
	world_view.focus_cell(start)
	_update_status()
	if data.get("active", "earth") != "earth":
		_switch_world(str(data["active"]))
	# Новый мир сразу получает автосохранение — он появится в «Продолжить».
	if data.is_empty() and not _world_id.is_empty():
		_save()
	_loading_begin("Создание мира" if data.is_empty() else "Загрузка: %s" % Planet.planet_name(_planet), 0.5)
	if data.is_empty():
		_loader.tree_exited.connect(hud.show_first_season_letter, CONNECT_ONE_SHOT)


## --- Экран загрузки ----------------------------------------------------------------------
## Мир показывается, когда достроено всё, что видно на экране (раньше куски появлялись на
## глазах). Пока экран загрузки виден, время в игре стоит.
var _loader: LoadingScreen = null
var _loader_base := 0.0
var _loader_frames := 0


func _loading_begin(text: String, base: float) -> void:
	if _loader == null or not is_instance_valid(_loader):
		var pic := str(Worlds.launch.get("picture", ""))
		Worlds.launch.erase("picture")
		_loader = LoadingScreen.make(pic if not pic.is_empty() else LoadingScreen.pick_picture())
		add_child(_loader)
	_loader.set_progress(base, text)
	_loader_base = base
	_loader_frames = 0
	_audio_ready = false
	world_view.fast_load = true
	world_view.units_layer.set_model_loading(true)


## true — ещё грузимся (игру не считаем).
func _loading_tick() -> bool:
	if _loader == null:
		return false
	var rw := world_view.load_progress()
	var rm := world_view.units_layer.model_load_progress()
	var text := "Подготовка моделей гавриков" if rw >= 1.0 and rm < 1.0 else ""
	_loader.set_progress(lerpf(_loader_base, 1.0, rw * 0.6 + rm * 0.4), text)
	if rw < 1.0 or rm < 1.0:
		_loader_frames = 0
		return true
	_loader_frames += 1
	# Дать миру отрисовать готовые листы до того, как заставка станет прозрачной.
	if _loader_frames >= 3:
		_loader.finish()
		_loader = null
		world_view.fast_load = false
		world_view.units_layer.set_model_loading(false)
		_audio_ready = true
	return true


## Игру закрыли (любым способом) — сохраняем последнее состояние.
func _exit_tree() -> void:
	if world != null and bool(Settings.get_value("save_on_exit")):
		_save()


func _new_seed() -> int:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return rng.randi() & 0x7FFFFFFF


func _build_scene() -> void:
	var sky_layer := CanvasLayer.new()
	sky_layer.layer = -10
	add_child(sky_layer)
	_sky = ColorRect.new()
	_sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/sky.gdshader")
	_sky.material = mat
	sky_layer.add_child(_sky)
	_apply_planet_sky()

	_night = CanvasModulate.new()
	add_child(_night)
	camera = CameraController.new()
	camera.zoom = Vector2(1.0, 1.0)
	add_child(camera)
	camera.make_current()

	world_view = WorldView.new()
	add_child(world_view)
	world_view.setup(world, colony, camera)
	world_view.units_layer.tool_contact.connect(_on_tool_contact)
	_audio = GameAudio.new()
	add_child(_audio)

	var ui_layer := CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)
	hud = Hud.new()
	ui_layer.add_child(hud)
	# Превью комнаты в карточке — тот же мир своей камерой.
	hud.room_world = get_viewport().world_2d
	_rewarded_ads = RewardedAds.new()
	add_child(_rewarded_ads)
	hud.ad_privacy_pressed.connect(_rewarded_ads.show_privacy)
	hud.rewards_pressed.connect(_show_reward_list)

	camera.tapped.connect(_on_tap)
	camera.grab_test = _grab_test
	camera.grab_moved.connect(_grab_moved)
	camera.grab_ended.connect(_grab_ended)
	camera.painted.connect(_on_paint)
	camera.paint_ended.connect(_on_paint_end)
	camera.paint_cancelled.connect(_clear_preview)
	hud.mode_changed.connect(_set_mode)
	hud.worlds_pressed.connect(_show_worlds)
	hud.food_pressed.connect(func() -> void:
		var parts: PackedStringArray = []
		for k in RoomType.FOOD_KEYS:
			parts.append("%s %d" % [Mat.resource_name(k).to_lower(), int(colony.inventory.get(k, 0))])
		hud.log_event("Еда: " + " · ".join(parts), "info"))
	hud.build_opened.connect(func() -> void: hud.set_build_rooms(_build_room_items(), _build_tool_locks()))
	hud.home_pressed.connect(func() -> void: world_view.focus_cell(_home + Vector2i(0, -3)))
	hud.export_pressed.connect(_export_save)
	hud.log_pressed.connect(func(at: Vector2i) -> void: world_view.focus_cell(at))
	hud.save_requested.connect(func(sid: String, name: String) -> void:
		if _world_id.is_empty():
			_save()
			hud.log_event("Игра сохранена", "good")
			return
		hud.log_event("Сохранено: %s" % _save(true, sid, name), "good"))
	hud.load_requested.connect(_load_save)
	hud.exit_requested.connect(_exit_to_menu)
	hud.science_pressed.connect(_show_science)
	hud.people_pressed.connect(_show_people)
	hud.objects_pressed.connect(_show_objects)
	hud.info_closed.connect(_on_info_closed)
	hud.setting_changed.connect(_on_setting)
	hud.room_options_changed.connect(_on_room_options)
	hud.tool_material_changed.connect(_on_tool_material)


func _process(delta: float) -> void:
	if _loading_tick():
		return
	# Большие паузы (сворачивание) учитываются как оффлайн, а не через delta.
	# Открыто меню — игра на паузе.
	var dt := 0.0 if _simulation_paused() else minf(delta, 0.25)
	# Время идёт во всех мирах сразу; ракеты летят.
	var want: float = dt * SPEEDS[_speed_idx]
	# Симуляция не съедает кадр: если на большой колонии шаг дороже бюджета, игра идёт
	# медленнее заказанной скорости, но не замирает и не медленнее ×1. Шаг подстраивается
	# по факту: кадр уложился в бюджет — шаг растёт до заказанного, нет — уменьшается.
	# (Раньше делили время кадра на шаг: постоянная часть кадра на маленьком шаге раздувала
	# «стоимость секунды», шаг не рос — ×2 на телефоне шло как ×1.)
	var step := maxf(minf(want, _step_cap), minf(want, dt))
	# На ×10 и ×20 расчёту можно чуть больше времени кадра: кадров меньше, время быстрее.
	var budget := SIM_BUDGET_MS * (1.5 if SPEEDS[_speed_idx] >= 10.0 else 1.0)
	# Сколько на деле идёт время (большая колония на слабом телефоне не успевает за ×20).
	var t0 := Time.get_ticks_usec()
	for e in universe.worlds:
		var local_colony: Colony = e["colony"]
		local_colony.update(step)
		if local_colony.reward_boost.kind != RewardBoost.Kind.NONE:
			local_colony.tick_reward_boost(dt)
			if local_colony.reward_boost.kind == RewardBoost.Kind.NONE:
				_status_timer = 0.0
	universe.update(step)
	if step > 0.0:
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		# Шаг — по средней цене секунды игры, а не по одному кадру: редкий долгий кадр (проверка
		# доступа, первый обход после стройки) раньше сбрасывал ускорение до ×1, и оно секунду
		# ползло обратно — на большой колонии ×20 так и не включалось.
		var per := ms / step
		_sim_cost = per if _sim_cost <= 0.0 else lerpf(_sim_cost, per, 0.15)
		_step_cap = clampf(budget / _sim_cost, dt, 2.0)
	_clamp_camera()
	if _shake > 0.0:
		_shake -= delta
		camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 10.0 * minf(1.0, _shake)
	elif camera.offset != Vector2.ZERO:
		camera.offset = Vector2.ZERO
	_update_sky(delta)
	_status_timer -= delta
	if _status_timer <= 0.0:
		_status_timer = STATUS_INTERVAL
		# Колония на планете вымерла (и туда никто не летит) — мира больше нет.
		for gone in universe.prune_dead():
			hud.log_event("Колония на планете %s погибла. Нужна новая экспедиция и новый корабль." % Planet.planet_name(gone), "danger")
			if gone == _planet:
				_planet = "__gone"
				_switch_world("earth")
		_update_status()
		_refresh_info()
		_update_repair_badge()
	# Автосохранение — раз в столько минут, сколько выбрано в настройках (0 — выключено).
	var every := int(Settings.get_value("autosave_min")) * 60.0 if _world_id.is_empty() == false else AUTOSAVE_SEC
	if every > 0.0 and not _away:
		_autosave += delta
		if _autosave >= every:
			_autosave = 0.0
			_save()


func _simulation_paused() -> bool:
	return _away or hud.game_paused() or hud.menu_open() or _rewarded_ads.showing


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			# Свернули — игра на паузе (а с «Игрой в фоне» — посчитаем, сколько успели).
			# Сохраняемся: свёрнутую игру система может выгрузить.
			if world != null and not _away:
				_away = true
				if bool(Settings.get_value("save_on_exit")):
					_save()
				var already_paused := (hud != null and hud.game_paused()) or (_rewarded_ads != null and _rewarded_ads.showing)
				_paused_at = 0.0 if already_paused else Time.get_unix_time_from_system()
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			if world != null and _away:
				_away = false
				if _paused_at > 0.0:
					_apply_offline(_paused_at)
				_paused_at = 0.0
		NOTIFICATION_WM_GO_BACK_REQUEST:
			# «Назад» на Android: закрывает меню игры, а если его нет — сворачивает игру.
			if hud != null:
				hud.back_pressed()
		NOTIFICATION_WM_CLOSE_REQUEST:
			if world != null and bool(Settings.get_value("save_on_exit")):
				_save()


## Настройку поменяли в меню игры.
func _on_setting(key: String, value: Variant) -> void:
	match key:
		"models":
			ModelSprites.enabled = bool(value)
			world_view.units_layer.refresh()
		"background":
			_background = bool(value)
		"autosave_min":
			_autosave = 0.0
		"sound":
			_audio.set_enabled(bool(value))


## Выйти в главное меню (сохранившись, если так настроено).
func _exit_to_menu(save: bool) -> void:
	if save:
		_save()
	_restarting = true
	get_tree().change_scene_to_file("res://scenes/menu.tscn")


## Загрузить другое сохранение этого мира: сцена собирается заново.
func _load_save(sid: String) -> void:
	_restarting = true
	var pic := LoadingScreen.pick_picture()
	Worlds.launch = {"world": _world_id, "save": sid, "offline": false, "picture": pic}
	# Экран загрузки — сразу, пока сохранение читается (кадр, чтобы он успел показаться).
	var ls := LoadingScreen.make(pic)
	add_child(ls)
	ls.set_progress(0.05, "Загрузка сохранения")
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().reload_current_scene()


## Сохранить: в автосохранение мира или (manual) в сохранение игрока: в слот sid (пусто —
## новый) под названием name (пусто — «Сохранение N» или прежнее имя слота).
func _save(manual := false, sid := "", name := "") -> String:
	if _restarting:
		return ""
	_cameras[_planet] = world_view.camera_cell()
	var earth: Dictionary = universe.worlds[0]
	var data := SaveSystem.serialize(earth["world"], earth["colony"], _cameras.get("earth", world_view.camera_cell()))
	data["universe"] = universe.to_dict(_cameras)
	data["active"] = _planet
	var cams := {}
	for k in _cameras:
		cams[k] = [_cameras[k].x, _cameras[k].y]
	data["cameras"] = cams
	if _world_id.is_empty():
		SaveSystem.write(data)
		return ""
	var earth_colony: Colony = earth["colony"]
	var info := {"units": earth_colony.units.size(), "date": earth_colony.date_text().split(" · ")[-1],
		"depth": maxi(0, earth_colony.deepest_y - _home.y)}
	if manual:
		var ns := Worlds.new_save_id(_world_id)
		if not sid.is_empty():
			ns[0] = sid
		info["name"] = name if not name.is_empty() else ns[1]
		Worlds.write_save(_world_id, ns[0], data, info)
		return info["name"]
	info["name"] = "Автосохранение"
	Worlds.write_save(_world_id, Worlds.AUTO, data, info)
	return info["name"]


## Сохранение — файлом в «Загрузки» телефона: его можно прислать, чтобы разобрать ошибку.
func _export_save() -> void:
	_save()
	var data := SaveSystem.load_data(Worlds.save_path(_world_id, Worlds.AUTO)) if not _world_id.is_empty() else SaveSystem.load_data()
	var name := "gavriki_%s.json" % Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	var dirs := [OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS), OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS), OS.get_user_data_dir()]
	for d in dirs:
		if str(d).is_empty():
			continue
		var path := str(d).path_join(name)
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(data))
			f.close()
			hud.show_message("Сохранение в файл", "Файл сохранён:\n%s\n\nЕго можно прислать (например, загрузить на GitHub рядом со скриншотами)." % path)
			return
	hud.show_message("Сохранение в файл", "Не удалось записать файл: нет доступа к памяти телефона.")


## События колонии — в журнал; с других планет — только важное, с названием планеты.
func _hook(e: Dictionary) -> void:
	var c: Colony = e["colony"]
	var planet: String = e["planet"]
	c.secret_found.connect(func(t: String, text: String) -> void: hud.show_message(t, text))
	c.finding_discovered.connect(func(key: String) -> void:
		if universe.register_finding(key) and _can_play_audio(c):
			_audio.discovery())
	c.research_finished.connect(func() -> void:
		if _can_play_audio(c):
			_audio.research())
	c.advisory.connect(func() -> void:
		if _sounds_on(c):
			_audio.warning())
	c.cargo_delivered.connect(func(cell: Vector2i) -> void:
		if _sounds_on(c):
			_audio.deliver_at(world_view.to_global(world_view.cell_to_local(cell))))
	c.construction_finished.connect(func() -> void:
		if _sounds_on(c):
			_audio.complete())
	c.event_logged.connect(func(t: String, k: String) -> void:
		if c == colony:
			hud.log_event(t, k, c.log_at)
			if k == "danger" and _sounds_on(c):
				_audio.alert()
		elif k == "danger" or k == "good":
			hud.log_event("[%s] %s" % [Planet.planet_name(planet), t], k))
	c.quaked.connect(func(mag: int) -> void:
		if c == colony:
			_shake = 1.2 + mag * 0.8)


func _sounds_on(c: Colony) -> bool:
	return c == colony and _can_play_audio(c)


func _can_play_audio(c: Colony) -> bool:
	return _audio_ready and _audio.enabled and not c.offline and not _simulation_paused()


func _on_tool_contact(task: int, cell: Vector2i) -> void:
	if not _sounds_on(colony):
		return
	var effect := "hammer"
	if task == Unit.Task.DIG:
		var material := world.get_mat(cell.x, cell.y)
		if not Mat.is_diggable(material):
			return
		effect = GameAudio.digging_sound(material)
	elif task == Unit.Task.HARVEST:
		match world.feature_at(cell.x):
			WorldGen.FEATURE_TREE:
				effect = "axe"
			WorldGen.FEATURE_BOULDER:
				effect = "boulder"
			_:
				return
	_audio.impact_at(effect, world_view.to_global(world_view.cell_to_local(cell) + Vector2.ONE * (ChunkView.TILE * 0.5)))


func _on_arrived(planet: String, c: Colony, new_world: bool) -> void:
	if new_world:
		_hook(universe.entry(planet))
	hud.log_event("Ракета долетела: %s! Откройте «Планеты», чтобы перейти туда." % Planet.planet_name(planet), "good")
	if new_world and c == colony:
		pass


## Перейти в мир планеты: экран, небо и журнал — его.
func _switch_world(planet: String) -> void:
	var e := universe.entry(planet)
	if e.is_empty() or planet == _planet:
		return
	_cameras[_planet] = world_view.camera_cell()
	_to_look()
	# Места посадки — свои у каждой планеты: при смене мира прячем.
	_landing_on = false
	world_view.structures.landing = []
	hud.close_overlays()
	hud.clear_notifications()
	remove_child(world_view)
	world_view.queue_free()
	world = e["world"]
	colony = e["colony"]
	_planet = planet
	ResourceHints.planet = planet
	_home = colony.home
	_apply_planet_sky()
	world_view = WorldView.new()
	add_child(world_view)
	world_view.setup(world, colony, camera)
	world_view.units_layer.tool_contact.connect(_on_tool_contact)
	world_view.focus_cell(_cameras.get(planet, colony.home + Vector2i(0, -3)))
	_loading_begin("Загрузка: %s" % Planet.planet_name(planet), 0.15)
	_sky_ground = NAN
	_update_status()
	hud.log_event("%s: гавриков %d" % [Planet.planet_name(planet), colony.units.size()], "info")


## Картинка планеты для списков — тот же дальний пейзаж, что и в мире.
static func _planet_tex(id: String) -> String:
	var p := "res://assets/background/painted/%s/vista.webp" % id
	return p if ResourceLoader.exists(p) else "res://assets/background/painted/summer/vista.webp"


## Описание планеты — первое предложение (дальше — в «Описании»).
static func _first_sentence(t: String) -> String:
	var i := t.find(". ")
	return t.substr(0, i + 1) if i > 0 else t


## «Планеты»: где колонии и сколько в них гавриков, какие ракеты летят и когда сядут.
func _show_worlds() -> void:
	_select(null, null)
	hud.close_overlays()
	_info_target = []
	var cols := []
	var descs := []
	for e in universe.worlds:
		var c: Colony = e["colony"]
		var p: String = e["planet"]
		var here: bool = p == _planet
		var kids := c.units.filter(func(u: Unit) -> bool: return u.child).size()
		var row := {"name": Planet.planet_name(p) + (" — вы здесь" if here else ""), "tex": _planet_tex(p),
			"info": "гавриков %d%s · %s" % [c.units.size(), (" (детей %d)" % kids) if kids > 0 else "", _first_sentence(Planet.data(p)["desc"])]}
		if not here:
			row["button"] = "Перейти"
			row["style"] = "primary"
			row["pick"] = func() -> void:
				hud.close_choice()
				_switch_world(p)
		cols.append(row)
		descs.append("%s: %s" % [Planet.planet_name(p), Planet.data(p)["desc"]])
	var flights := []
	for f in universe.flights:
		var cargo := 0
		for k in f["cargo"]:
			cargo += int(f["cargo"][k])
		flights.append({"name": "Летит: %s" % Planet.planet_name(f["planet"]), "glyph": "rocket", "tex": _planet_tex(f["planet"]),
			"info": "гавриков %d, груза %d · садится" % [f["crew"].size(), cargo]})
	hud.show_list({"title": "Планеты", "subtitle": "время идёт на всех планетах сразу",
		"desc": [["Ракеты", "rocket", ["Ракеты собирают на космодроме (технология «Ракета»): до 10 гавриков и 200 груза, на ядерном двигателе — 15 и 300.",
			"Подбирайте экипаж под планету: на холодные — стойких к холоду (синих), на жаркие — к жаре (красных).",
			"Ошибётесь — колония может погибнуть, тогда нужна новая ракета."]], ["Колонии", "planet", descs]],
		"tabs": [{"name": "Колонии", "items": cols, "empty": "Колоний нет."},
			{"name": "Полёты", "items": flights, "empty": "Сейчас никто не летит."}]}, 0)


## Космодром: что нужно на ракету и что есть.
func _rocket_rows(p: Project, rows: Array) -> void:
	if not p.rocket.is_empty():
		rows.append({"type": "text", "text": "Ракета на столе: %s двигатель — летит на %s. Нажмите «Запустить»: выберите планету, экипаж (до %d) и груз (до %d)." % [
			Planet.engine_name(p.rocket), ", ".join(Colony.flight_targets(_planet).filter(func(id: String) -> bool: return Colony.rocket_reaches(p.rocket, id)).map(
				func(id: String) -> String: return Planet.planet_name(id))), RoomType.ship_beds(p.rocket), RoomType.ship_hold(p.rocket)]})
		return
	if p.phase == Project.Phase.EQUIP and not p.equip_rocket.is_empty():
		return
	for engine in ["chem", "nuclear"]:
		if engine == "nuclear" and not colony.research.has("nuclear_engine"):
			rows.append({"type": "text", "text": "Ядерная ракета (до Юпитера, Сатурна, Урана и Нептуна) — после «Ядерного двигателя»."})
			continue
		rows.append({"type": "resources", "label": "Ракета, %s двигатель:" % Planet.engine_name(engine), "items": _cost_items(RoomType.ROCKET_COST[engine])})
	var err := colony.launchpad_error(p)
	if not err.is_empty():
		rows.append({"type": "warning", "text": err})


## Запуск: сборы продолжаются с того места, где их оставили (экипаж, груз и планета хранятся
## в космодроме и в сохранении), — сразу к экипажу, если планета уже выбрана.
func _launch_open(pad: Project) -> void:
	var d := pad.launch_draft
	var crew := []
	for id in d.get("crew", []):
		var u := colony.unit_by_id(int(id))
		if u != null and not u.child and crew.size() < RoomType.ship_beds(pad.rocket):
			crew.append(u)
	_launch = {"pad": pad, "planet": str(d.get("planet", "")), "crew": crew, "cargo": (d.get("cargo", {}) as Dictionary).duplicate()}
	if not _launch["planet"].is_empty() and _launch["planet"] != _planet and Colony.rocket_reaches(pad.rocket, _launch["planet"]):
		_launch_crew()
	else:
		_launch["planet"] = ""
		_launch_pick_planet(pad)


## Записать сборы в космодром (чтобы выйти и вернуться — и после перезапуска игры).
## Сколько берёт ракета на столе: ядерная — в 1,5 раза больше гавриков и груза.
func _launch_beds() -> int:
	return RoomType.ship_beds((_launch["pad"] as Project).rocket)


func _launch_hold() -> int:
	return RoomType.ship_hold((_launch["pad"] as Project).rocket)


func _launch_save() -> void:
	if _launch.is_empty():
		return
	var pad: Project = _launch["pad"]
	pad.launch_draft = {"planet": _launch["planet"], "crew": _launch["crew"].map(func(u: Unit) -> int: return u.id),
		"cargo": (_launch["cargo"] as Dictionary).duplicate()}


## Запуск, шаг 1: куда лететь.
func _launch_pick_planet(pad: Project) -> void:
	_info_target = []
	if _launch.is_empty() or _launch["pad"] != pad:
		_launch = {"pad": pad, "planet": "", "crew": [], "cargo": {}}
	var items := []
	var descs := []
	for id in Colony.flight_targets(_planet):
		var d := Planet.data(id)
		var ok := Colony.rocket_reaches(pad.rocket, id)
		var col := universe.entry(id)
		var row := {"name": d["name"], "tex": _planet_tex(id),
			"info": _first_sentence(d["desc"]) + ((" · там колония: гавриков %d" % (col["colony"] as Colony).units.size()) if not col.is_empty() else "")}
		if ok:
			row["button"] = "Сюда"
			row["style"] = "primary"
			row["pick"] = func() -> void:
				_launch["planet"] = id
				_launch_save()
				_launch_crew()
		else:
			row["warn"] = "нужен %s двигатель" % Planet.engine_name(d["engine"])
		items.append(row)
		descs.append("%s: %s%s" % [d["name"], d["desc"], (" " + Planet.absent_text(id)) if not Planet.absent_text(id).is_empty() else ""])
	hud.show_list({"title": "Запуск: куда лететь?", "subtitle": "ракета: %s двигатель · шаг 1 из 3" % Planet.engine_name(pad.rocket),
		"desc": [["Планеты", "planet", descs]],
		"tabs": [{"name": "Планеты", "items": items, "empty": "", "no_count": true}],
		"actions": [["Назад", func() -> void:
			hud.close_choice()
			_show_project(pad)]]}, 0)


## Запуск, шаг 2: экипаж (до 10).
func _launch_crew() -> void:
	_info_target = []
	var crew: Array = _launch["crew"]
	var planet: String = _launch["planet"]
	var items := []
	# Сначала — у кого больше шанс выжить на этой планете (хоть и заняты делом — это видно в строке).
	var pool := colony.units.filter(func(u: Unit) -> bool: return not u.child)
	var chances := {}
	for u: Unit in pool:
		chances[u] = colony.survival_chance(u, planet)
	pool.sort_custom(func(a: Unit, b: Unit) -> bool: return chances[a] > chances[b])
	# Взяли гаврика — его пара (если не взята) встаёт сразу под ним: взять ли и её (не обязательно).
	var invite := {}
	for u: Unit in crew:
		var mate := colony.unit_by_id(u.partner_id) if u.partner_id != 0 else null
		if mate != null and not crew.has(mate) and pool.has(mate):
			invite[mate] = u
	var ordered := []
	for u: Unit in pool:
		if invite.has(u):
			continue
		ordered.append(u)
		for m: Unit in invite:
			if invite[m] == u:
				ordered.append(m)
	pool = ordered
	for u: Unit in pool:
		var on := crew.has(u)
		var busy := u.workplace != 0 or u.profession != Unit.Prof.ANY \
			or (u.task != Unit.Task.NONE and u.task != Unit.Task.STROLL and u.task != Unit.Task.SLEEP and u.task != Unit.Task.EAT)
		var busy_text := ""
		if busy:
			var what: PackedStringArray = []
			if not colony.is_free(u):
				what.append(colony.role_name(u).to_lower())
			if u.task != Unit.Task.NONE and u.task != Unit.Task.STROLL:
				what.append(Unit.TASK_NAMES[u.task])
			busy_text = " · ЗАНЯТ%s: %s" % ["А" if u.sex == Unit.Sex.FEMALE else "", ", ".join(what)]
		# Шанс выжить; взять можно любого.
		var chance: int = chances[u]
		# Пара — на всю жизнь: видно, кто разлучится с парой, кто летит к своей.
		var mate := colony.unit_by_id(u.partner_id) if u.partner_id != 0 else null
		var pair_text := ""
		if invite.has(u):
			pair_text = "♥ ПАРА %s — взять вместе? · " % (invite[u] as Unit).name.to_upper()
		elif mate != null and on and not crew.has(mate):
			pair_text = "♥ ПАРА ОСТАЁТСЯ ЗДЕСЬ: %s — разлучённые не заведут детей · " % mate.name
		elif mate != null and on:
			pair_text = "♥ летит с парой · "
		elif not colony.partner_away(u).is_empty():
			pair_text = ("♥ летит к своей паре (%s)! · " % u.partner_name) if colony.partner_away(u) == planet \
				else "♥ пара на планете %s · " % Planet.planet_name(colony.partner_away(u))
		items.append({"looks": _looks(u), "open": _opener(u, _launch_crew), "name": ("♥ " if invite.has(u) else "") + _name_sex(u) + ("  ✓ летит" if on else ""),
			"warn": "шанс выжить %d%%" % chance if chance < 60 else "",
			"info": "%s%s%s%s%s" % [pair_text, ("шанс выжить %d%% · " % chance) if chance >= 60 else "", _family_text(u),
				busy_text if busy else " · " + colony.role_name(u).to_lower(), " · СУПЕР-ГАВРИК" if u.invulnerable() else ""],
			"button": "Убрать" if on else "Взять", "style": "danger" if on else "primary", "pick": func() -> void:
				if crew.has(u):
					crew.erase(u)
				elif crew.size() < _launch_beds():
					crew.append(u)
				else:
					hud.log_event("В ракете — до %d гавриков" % _launch_beds(), "warning")
				_launch_save()
				_launch_crew()})
	hud.show_list({"title": "Запуск: экипаж на %s" % Planet.planet_name(planet),
		"subtitle": "летят %d из %d · шаг 2 из 3 · сверху — у кого больше шанс выжить" % [crew.size(), _launch_beds()],
		"desc": [[Planet.planet_name(planet), "planet", _sentences_of(Planet.data(planet)["desc"])]],
		"tabs": [{"name": "Все", "items": items, "empty": "Нет взрослых гавриков."},
			{"name": "Летят", "items": items.filter(func(it: Dictionary) -> bool: return it["button"] == "Убрать"), "empty": "Пока никого."}],
		"actions": [["Назад", func() -> void: _launch_pick_planet(_launch["pad"])], ["Дальше: груз", _launch_cargo, "primary"]]})


## Запуск, шаг 3: груз (до 200) — и старт.
func _launch_cargo() -> void:
	_info_target = []
	var cargo: Dictionary = _launch["cargo"]
	var total := 0
	for k in cargo:
		total += int(cargo[k])
	var items := []
	var keys: Array = colony.inventory.keys()
	keys.sort()
	for k in keys:
		var have: int = colony.inventory[k]
		if have <= 0 or RoomType.BULK.has(k):
			continue
		var cur := int(cargo.get(k, 0))
		var room := _launch_hold() - total
		var set_to := func(v: int) -> void:
			cargo[k] = clampi(v, 0, mini(have, cur + maxi(0, _launch_hold() - total)))
			_launch_save()
			_launch_cargo()
		items.append({"name": "%s: %d" % [Mat.resource_name(k), cur], "glyph": "room", "icon_key": k,
			"info": "есть %d" % have,
			"buttons": [["−10", func() -> void: set_to.call(cur - 10), "off" if cur <= 0 else ""],
				["+10", func() -> void: set_to.call(cur + 10), "off" if cur >= have or room <= 0 else ""]]})
	var landing := "Домой: корабль сядет рядом с колонией на Земле, гаврики и груз — в нём." if _launch["planet"] == "earth" else \
		"Растений и озёр там нет: еды хватит только привезённой и с ферм (на грядки нужно дерево). Для тепла — дерево или уголь для очагов. Корабль — жильё на 10, с воздухом, теплом и светом; копайте вниз прямо из него."
	hud.show_list({"title": "Запуск: груз на %s" % Planet.planet_name(_launch["planet"]),
		"subtitle": "груз %d из %d · экипаж %d · шаг 3 из 3" % [total, _launch_hold(), _launch["crew"].size()],
		"desc": [["Что взять", "room", _sentences_of(landing)], ["Посадка", "rocket", _sentences_of(LANDING_TEXT)]],
		"tabs": [{"name": "Груз", "items": items, "empty": "На складе пусто.", "no_count": true}],
		"actions": [["Назад", _launch_crew], ["Старт!", func() -> void:
			hud.close_choice()
			_do_launch(), "primary"]]}, 0)


static func _sentences_of(t: String) -> Array:
	return Array(Hud._sentences(t))


func _launch_cargo_spec() -> Dictionary:
	var total := 0
	for k in _launch["cargo"]:
		total += int(_launch["cargo"][k])
	return {"id": "cargo", "title": "Груз: %d из %d" % [total, _launch_hold()],
		"subtitle": "экипаж %d · на %s" % [_launch["crew"].size(), Planet.planet_name(_launch["planet"])],
		"rows": [{"type": "text", "text": "Домой: корабль сядет рядом с колонией на Земле, гаврики и груз — в нём." if _launch["planet"] == "earth" else
			"Растений и озёр там нет: еды хватит только привезённой и с ферм (на грядки нужно дерево). Для тепла — дерево или уголь для очагов. Корабль — жильё на 10, с воздухом, теплом и светом; копайте вниз прямо из него."},
			{"type": "warning", "text": LANDING_TEXT}]}


const LANDING_TEXT := "Куда сядет корабль: на ближайшее к уже стоящим кораблям РОВНОЕ место — 9 клеток земли одной высоты, без построек рядом и не ближе 6 клеток к другому кораблю. Неровно или занято — садится дальше. Где можно сесть — кнопка «Места посадки» в карточке корабля или космодрома на той планете."


func _do_launch() -> void:
	var cargo := {}
	for k in _launch["cargo"]:
		if int(_launch["cargo"][k]) > 0:
			cargo[k] = int(_launch["cargo"][k])
	var flight := colony.launch(_launch["pad"], _launch["planet"], _launch["crew"], cargo)
	if flight.has("error"):
		hud.log_event(flight["error"], "warning")
		return
	universe.send(flight)
	# Ракета летит мгновенно — садится сразу, даже на паузе.
	universe.update(0.0)
	var pad: Project = _launch["pad"]
	pad.launch_draft = {}
	_launch = {}
	# Старт видно: камера — к космодрому, окно планет — когда ракета ушла в небо.
	hud.hide_info()
	world_view.focus_cell(pad.rect.get_center() + Vector2i(0, -5))
	get_tree().create_timer(StructureLayer.LAUNCH_IGNITE + 3.0).timeout.connect(_show_worlds)


const SKY_SEASONS := ["winter", "spring", "summer", "autumn"]
const SEASON_ENDS := [2.0, 5.0, 8.0, 11.0]
const HORIZON_COLORS := [Vector3(0.88, 0.91, 0.95), Vector3(0.83, 0.96, 0.95),
	Vector3(0.72, 0.90, 1.0), Vector3(1.0, 0.84, 0.65)]
const LOW_SKY_COLORS := [Vector3(0.52, 0.64, 0.80), Vector3(0.36, 0.70, 0.92),
	Vector3(0.20, 0.60, 0.94), Vector3(0.50, 0.63, 0.80)]
const SKY_LAYERS := {"mountains": "mountains", "forest": "forest", "near_hills": "near"}
const EARTH_SKY_GEO := {"mountains": Vector3(36.0, -6.354, 18.916),
	"forest": Vector3(30.0, -0.226, 5.354), "near_hills": Vector3(30.0, -6.602, 11.31)}
const PLANET_SKY_GEO := {"mountains": Vector2(19.0, 1.0), "forest": Vector2(12.5, 2.0), "near_hills": Vector2(8.5, 3.0)}
var _sky_season := -1


func _apply_planet_sky() -> void:
	_sky_season = -1
	var m := _sky.material as ShaderMaterial
	m.set_shader_parameter("world_seed", float(world.gen.world_seed % 1000))
	m.set_shader_parameter("planetary_sky", _planet != "earth")
	if _planet == "earth":
		m.set_shader_parameter("clouds", preload("res://assets/background/clouds.png"))
		_update_season_sky(colony.calendar_month())
	else:
		_set_sky_art(_planet)
		var sky: Texture2D = load("res://assets/background/painted/%s/sky.webp" % _planet)
		m.set_shader_parameter("sky_tex", sky)
		m.set_shader_parameter("sky_aspect", float(sky.get_width()) / sky.get_height())
		m.set_shader_parameter("horizon", _background_horizon(sky))
		m.set_shader_parameter("season_blend", 0.0)
	var geo: Dictionary = Planet.data(_planet).get("geo", {})
	ChunkView.palette = geo.get("palette", Color.WHITE)
	ChunkView.leaf = geo.get("leaf", Color.TRANSPARENT)
	ChunkView.ice_crust = float(world.gen.geo.get("ice", 0))


func _set_sky_art(folder: String, prefix := "") -> void:
	var dir := "res://assets/background/painted/%s/" % folder
	var m := _sky.material as ShaderMaterial
	for slot in SKY_LAYERS:
		var texture: Texture2D = load(dir + SKY_LAYERS[slot] + ".webp")
		m.set_shader_parameter(prefix + slot, texture)
		if not prefix.is_empty():
			continue
		var geo: Vector3 = EARTH_SKY_GEO[slot]
		if _planet != "earth":
			var dimensions: Vector2 = PLANET_SKY_GEO[slot]
			# Два куска в атласе, у каждого по 4 пикселя сверху и снизу.
			var aspect := float(texture.get_width()) / (texture.get_height() * 0.5 - 8.0)
			geo = Vector3(dimensions.x * aspect, -dimensions.y - dimensions.x * (1.0 - 1.0 / 1.3), dimensions.x)
		m.set_shader_parameter("geo_" + slot, geo)


static func _background_horizon(texture: Texture2D) -> Vector3:
	var image := texture.get_image()
	if image.is_compressed():
		image.decompress()
	var total := Vector3.ZERO
	var count := 0
	for x in range(0, image.get_width(), 8):
		var pixel := image.get_pixel(x, image.get_height() - 3)
		total += Vector3(pixel.r, pixel.g, pixel.b)
		count += 1
	return total / maxf(count, 1)


func _update_season_sky(month: float) -> void:
	var season := colony.season()
	if season != _sky_season:
		_sky_season = season
		var next := (season + 1) % SKY_SEASONS.size()
		_set_sky_art(SKY_SEASONS[season])
		_set_sky_art(SKY_SEASONS[next], "next_")
		var m := _sky.material as ShaderMaterial
		m.set_shader_parameter("horizon", HORIZON_COLORS[season])
		m.set_shader_parameter("low_sky", LOW_SKY_COLORS[season])
		m.set_shader_parameter("next_horizon", HORIZON_COLORS[next])
		m.set_shader_parameter("next_low_sky", LOW_SKY_COLORS[next])
	var end: float = SEASON_ENDS[season]
	if season == Colony.Season.WINTER and month >= 11.0:
		end += 12.0
	(_sky.material as ShaderMaterial).set_shader_parameter("season_blend", smoothstep(end - 0.22, end, month))


func _apply_offline(since_unix: float) -> void:
	var away := Time.get_unix_time_from_system() - since_unix
	if since_unix <= 0.0 or away < 60.0 or not _background:
		return
	var simulated := minf(away, OFFLINE_CAP_SEC)
	var inv_before := colony.inventory.duplicate()
	var built_before := _done_count()
	var units_before := colony.units.size()
	var dug := colony.advance_offline(simulated)
	for e in universe.worlds:
		if e["colony"] != colony:
			(e["colony"] as Colony).advance_offline(simulated)
	universe.update(simulated)
	var lines: PackedStringArray = ["Вас не было %s." % Fmt.duration(away)]
	if away > OFFLINE_CAP_SEC:
		lines.append("Гаврики работали первые %s — дальше им нужны ваши указания." % Fmt.duration(OFFLINE_CAP_SEC))
	var built := _done_count() - built_before
	if dug == 0 and built == 0 and inv_before == colony.inventory:
		lines.append("Работы стояли: нет заданий.")
	else:
		if dug > 0:
			lines.append("Выкопано клеток: %d." % dug)
		if built > 0:
			lines.append("Построено объектов: %d." % built)
		for k in colony.inventory:
			var gained: int = colony.inventory[k] - int(inv_before.get(k, 0))
			if gained > 0:
				lines.append("+%s %s" % [Fmt.int_spaced(gained), Mat.resource_name(k).to_lower()])
	var born := colony.units.size() - units_before
	if born > 0:
		lines.append("Родилось детей: %d!" % born)
	var hungry := colony.starving_count()
	if hungry > 0:
		lines.append("Голодают гавриков: %d — нужна еда (ягоды, ферма)." % hungry)
	var worn := 0
	for p in colony.projects:
		if p.wear >= Colony.WEAR_WARN[0] and not p.repairing:
			worn += 1
	if worn > 0:
		lines.append("Ветшают построек: %d — нужен ремонт, иначе рухнут." % worn)
	hud.show_message("С возвращением!", "\n".join(lines))


func _done_count() -> int:
	var n := 0
	for p in colony.projects:
		if p.phase == Project.Phase.DONE:
			n += 1
	return n


func _set_mode(m: int, room_width := 0) -> void:
	mode = m
	if room_width > 0:
		_room_w = room_width
	camera.paint_mode = m in [Hud.Mode.TUNNEL, Hud.Mode.ROOM, Hud.Mode.BRIDGE, Hud.Mode.MINE, Hud.Mode.LIFT, Hud.Mode.CARGO_LIFT, Hud.Mode.DRILL, Hud.Mode.DRILL_LIFT, Hud.Mode.PROBE]
	_clear_preview()
	if m != Hud.Mode.SEND:
		_select(null, null)


## Разовый режим закончен — снова обычный осмотр.
func _to_look() -> void:
	hud.set_mode(Hud.Mode.LOOK)
	_set_mode(Hud.Mode.LOOK)


# --- Нажатия ---------------------------------------------------------------------

func _on_tap(screen_pos: Vector2) -> void:
	if _rewarded_ads.showing:
		return
	var c := world_view.screen_to_cell(screen_pos)
	if mode == Hud.Mode.SEND:
		var su := colony.unit_by_id(_send_unit)
		_to_look()
		if su != null:
			var to = colony.send_unit(su, c)
			if to == null:
				hud.log_event("%s не может туда пройти" % su.name, "warning")
			else:
				hud.log_event("%s идёт на разведку" % su.name, "info")
				_select(su, null)
		return
	var u := colony.unit_at(world_view.screen_to_world_cells(screen_pos))
	if u != null:
		_select(u, null)
		return
	var p := _tap_project(c)
	if p != null:
		_select(null, p)
		return
	_select(null, null)
	hud.close_overlays()
	var fx = _feature_near(c)
	if fx != null and colony.is_explored(c.x):
		_show_feature(fx)
		return
	hud.show_panel(_cell_spec(c))


## Постройка под пальцем. Бур и зонд стоят внутри шахты или тоннеля — нажатие достаётся
## машине, а не выработке вокруг неё (раньше открывалась шахта, и до бура было не добраться).
func _tap_project(c: Vector2i) -> Project:
	for q in colony.projects:
		if (q.kind == Project.Kind.DRILL or q.kind == Project.Kind.PROBE) and q.has_cell(c):
			return q
	return colony.project_at(c)


const FEATURE_ACTIONS := {
	WorldGen.FEATURE_TREE: ["Дерево", "Срубить", "Срубить все рядом"],
	WorldGen.FEATURE_BOULDER: ["Валун", "Разбить", "Разбить все рядом"],
	WorldGen.FEATURE_BUSH: ["Куст с ягодами", "Собрать ягоды", "Собрать со всех рядом"],
}
const NEAR_RADIUS := 15


## Карточка дерева, валуна или куста: что даст и кнопки сбора.
func _show_feature(x: int) -> void:
	var f := world.feature_at(x)
	var names: Array = FEATURE_ACTIONS[f]
	var marked := world.feature_marks.has(x)
	var rows := []
	match f:
		WorldGen.FEATURE_TREE:
			rows.append(_progress("Рост", world.growth(x)))
		WorldGen.FEATURE_BUSH:
			rows.append(_progress("Ягоды", world.berries(x) / WorldData.BUSH_BERRIES,
				"%d из %d" % [floori(world.berries(x)), int(WorldData.BUSH_BERRIES)], Color(0.85, 0.3, 0.35)))
			rows.append({"type": "text", "text": "Куст остаётся — ягоды отрастают."})
	var y: Array = colony.feature_yield(x)
	if y[1] > 0:
		rows.append({"type": "resources", "label": "Даст", "items": [[y[0], y[1], -1, true]]})
	rows.append({"type": "text", "text": "Добытое ляжет здесь же, гаврики отнесут его на склад."})
	var actions := [
		["Отменить" if marked else names[1], func() -> void:
			var err := colony.toggle_harvest(x)
			if not err.is_empty():
				hud.log_event(err, "warning")
			_show_feature(x), "" if marked else "primary"],
		[names[2], func() -> void:
			var n := 0
			for nx in range(x - NEAR_RADIUS, x + NEAR_RADIUS + 1):
				if world.feature_at(nx) == f and not world.feature_marks.has(nx) and colony.is_explored(nx) \
						and colony.toggle_harvest(nx).is_empty():
					n += 1
			hud.log_event("Отмечено на сбор: %d" % n, "info")
			_show_feature(x)],
	]
	hud.show_panel({"title": names[0], "subtitle": "отмечено на сбор" if marked else "", "rows": rows, "actions": actions})


## Столбец дерева/валуна рядом с нажатием (или null).
func _feature_near(c: Vector2i) -> Variant:
	for dx in [0, -1, 1]:
		var x: int = c.x + dx
		var f := world.feature_at(x)
		if f == WorldGen.FEATURE_NONE:
			continue
		var base := world.gen.surface_y(x) - 1
		var top := base - (world.gen.tree_height(x) + 1 if f == WorldGen.FEATURE_TREE else 1)
		if c.y >= top and c.y <= base + 1:
			return x
	return null


func _select(u: Unit, p: Project) -> void:
	_card_back = []
	_tool_close()
	hud.close_choice()
	# Бур-лифт — одна постройка: касание по его лифту открывает бур-лифт.
	if p != null and p.kind == Project.Kind.LIFT and p.link_id != 0 and colony.project_by_id(p.link_id) != null:
		p = colony.project_by_id(p.link_id)
	world_view.units_layer.selected_unit = u.id if u != null else 0
	world_view.structures.selected_project = p.id if p != null else 0
	if u != null:
		_info_target = ["unit", u.id]
		_show_unit(u)
	elif p != null:
		_show_project(p)
	else:
		_info_target = []
		hud.hide_info()


func _show_unit(u: Unit) -> void:
	var spec := _unit_spec(u)
	if not u.child:
		spec["actions"] = [["Отправить", func() -> void:
			_send_unit = u.id
			_set_mode(Hud.Mode.SEND)
			hud.hide_info()
			hud.set_hint("Нажмите на карте, куда отправить: %s" % u.name), "primary"],
			["Работа", func() -> void: _work_window(u)],
			["Родословная", func() -> void: _show_lineage(colony.unit_uid(u), 2, func() -> void: _show_unit(u))],
			["Гаврики", _show_people]]
		if not colony.is_free(u) or u.next_prof >= 0 or u.next_workplace != 0:
			spec["actions"].insert(2, ["Снять с работы", func() -> void:
				colony.set_profession(u, Unit.Prof.ANY)
				_show_unit(u), "danger"])
	else:
		spec["actions"] = [["Родословная", func() -> void: _show_lineage(colony.unit_uid(u), 2, func() -> void: _show_unit(u))]]
	hud.show_panel(spec)


## «Работа» — окно поверх карточки гаврика: вкладки «Роль» и «Место работы».
func _work_window(u: Unit, start := 0) -> void:
	var tabs := []
	var roles := [[Unit.Prof.BUILDER, "helmet", "Идёт на стройки: копает, строит, обустраивает, чинит."],
		[Unit.Prof.MINER, "mine", "Сначала шахты: копает и укрепляет."],
		[Unit.Prof.HAULER, "room", "Носит материалы на стройки, сырьё в мастерские, добычу на склад."],
		[Unit.Prof.ANY, "people", "Стройка, если есть место, иначе переноска."]]
	var ropts := []
	for r: Array in roles:
		var fitness := ""
		if r[0] != Unit.Prof.ANY:
			fitness = "%d%% от обычной скорости" % roundi(colony.role_score(u, r[0]) * 100.0)
		ropts.append({"text": Unit.PROF_NAMES[r[0]], "desc": r[2], "glyph": r[1], "no_cost": true,
			"current": u.workplace == 0 and u.profession == r[0], "sub": fitness})
	tabs.append({"name": "Роль", "options": ropts,
		"hint": _current_job_text(u) + " · Свободный гаврик сам берёт ближайшее дело.",
		"on_pick": func(i: int) -> void:
			colony.set_profession(u, roles[i][0], _finish_first)
			_show_unit(u)})
	var places := colony.projects.filter(func(p: Project) -> bool: return colony.is_workplace(p))
	places.sort_custom(func(a: Project, b: Project) -> bool: return colony.suitability(u, a) > colony.suitability(u, b))
	var popts := []
	for p: Project in places:
		var task := colony.work_task(p)
		var taken := colony.assigned_to(p).size()
		var slots := colony.work_slots(p)
		popts.append({"text": colony.workplace_name(p), "current": u.workplace == p.id,
			"tex": "res://assets/furniture/%s.png" % ROOM_PICS[p.purpose] if ROOM_PICS.has(p.purpose) and not str(ROOM_PICS[p.purpose]).is_empty() else "",
			"sub": "подходит на %d%% · мест %d/%d" % [roundi(colony.suitability(u, p) * 100), taken, slots], "no_cost": true,
			"error": "мест нет" if taken >= slots and u.workplace != p.id else ""})
	tabs.append({"name": "Место работы", "options": popts,
		"hint": "Гаврик в первую очередь работает на своём месте. Сверху — где он лучше всего.",
		"empty": "Нет комнат для работы: ферма, лаборатория, печь, кузница, склад, пристань.",
		"on_pick": func(i: int) -> void:
			var err := colony.assign_work(u, places[i], _finish_first)
			if not err.is_empty():
				hud.log_event(err, "warning")
			_show_unit(u)})
	hud.show_tabs("Работа: " + u.name, tabs, start)


## Выбор места работы для гаврика: где есть места и насколько он там хорош.
func _pick_workplace(u: Unit) -> void:
	# Список выбора не обновляем каждую секунду — иначе его перезапишет карточка.
	_info_target = []
	var items := []
	for role in [[Unit.Prof.BUILDER, "в первую очередь идёт на стройки: копает, строит, обустраивает, чинит; носит только то, без чего его работа стоит прямо сейчас"],
			[Unit.Prof.MINER, "сначала шахты: копает и укрепляет, дерево на укрепление носит сам, если нет свободных подсобных; на других стройках только копает"],
			[Unit.Prof.HAULER, "в первую очередь носит: материалы на стройки, сырьё в мастерские, добычу и продукцию на склад"],
			[Unit.Prof.ANY, "стройка, если есть место, иначе переноска"]]:
		var prof: int = role[0]
		var here := u.workplace == 0 and u.profession == prof
		items.append({"name": Unit.PROF_NAMES[prof] + (" — сейчас" if here else ""), "info": role[1],
			"button": "Выбрать", "pick": func() -> void:
				colony.set_profession(u, prof, _finish_first)
				_show_unit(u)})
	var places := colony.projects.filter(func(p: Project) -> bool: return colony.is_workplace(p))
	places.sort_custom(func(a: Project, b: Project) -> bool: return colony.suitability(u, a) > colony.suitability(u, b))
	for p: Project in places:
		var taken := colony.assigned_to(p).size()
		var here := u.workplace == p.id
		items.append({"name": colony.workplace_name(p) + (" — здесь" if here else ""),
			"info": "мест %d/%d · подходит на %d%% · %s%s" % [taken, colony.work_slots(p), roundi(colony.suitability(u, p) * 100),
				_fit_text(u, colony.work_task(p)), _calling_text(u, colony.work_task(p))],
			"button": "Сюда", "pick": func() -> void:
				var err := colony.assign_work(u, p, _finish_first)
				if not err.is_empty():
					hud.log_event(err, "warning")
				_show_unit(u)})
	var controls := []
	if colony.busy_with_job(u):
		controls.append(_finish_control(func() -> void: _pick_workplace(u)))
	hud.show_panel({"title": "Работа: " + u.name, "subtitle": "сейчас: " + colony.role_name(u).to_lower() + _pending_text(u),
		"controls": controls + [{"type": "people", "label": "Куда поставить (лучшие места — сверху):", "items": items,
			"empty": "Нет комнат для работы: ферма, лаборатория, печь, кузница, склад, пристань."}],
		"actions": [["Назад", func() -> void: _show_unit(u)]]})


static func _need_bar(label: String, v: float) -> Dictionary:
	var col := Color(0.45, 0.82, 0.4)
	if v < 25.0:
		col = Color(0.9, 0.3, 0.25)
	elif v < 50.0:
		col = Color(0.95, 0.65, 0.2)
	return {"type": "progress", "label": label, "value": v / 100.0, "color": col, "text": "%d%%" % roundi(v)}


## Нажали на гаврика в списке — его карточка (сверху); закрыли её — снова этот список,
## на том же месте прокрутки.
func _opener(u: Unit, back := Callable()) -> Callable:
	return func() -> void:
		var at := hud.panel_scroll()
		_select(u, null)
		if back.is_valid():
			_card_back = [u.id, func() -> void:
				back.call()
				hud.set_panel_scroll(at)]


## Закрыли карточку гаврика или постройки, открытую из списка, — обратно в список.
func _on_info_closed() -> void:
	if _card_back.is_empty():
		return
	var back: Array = _card_back
	_card_back = []
	var who = back[0]
	var same: bool = _info_target == ["unit", who] if who is int \
		else (_info_target.size() >= 2 and _info_target[0] == who[0] and _info_target[1] == who[1])
	if same:
		(back[1] as Callable).call()


## --- Постройки: список всех с фильтрами ----------------------------------------------
## Тип (выпадающий список) и состояние (галочки: показываются постройки хотя бы с одним из
## отмеченных). Из списка — в карточку постройки; закрыли карточку — снова список.
var _obj_type := ""
var _obj_flags := {}
const OBJ_FLAGS := [["repair", "Требуют ремонта"], ["noworker", "Нет работников"], ["blocked", "Завал"],
	["building", "Строятся"], ["paused", "На паузе"]]
const KIND_PLURAL := {Project.Kind.TUNNEL: "Тоннели", Project.Kind.BRIDGE: "Мостики", Project.Kind.PIER: "Пристани",
	Project.Kind.MINE: "Шахты", Project.Kind.LIFT: "Лифты", Project.Kind.DRILL: "Буры", Project.Kind.PROBE: "Геоскважины"}


static func _obj_type_of(p: Project) -> String:
	return "r%d" % p.purpose if p.kind == Project.Kind.ROOM else "k%d" % p.kind


static func _obj_type_name(key: String) -> String:
	var n := int(key.substr(1))
	return RoomType.NAMES[n] if key.begins_with("r") else KIND_PLURAL.get(n, Project.kind_name(n))


func _obj_flag(p: Project, f: String) -> bool:
	match f:
		"repair":
			return colony.needs_repair(p)
		"noworker":
			return p.phase == Project.Phase.DONE and colony.is_workplace(p) and p.kind != Project.Kind.BRIDGE \
				and not p.paused and colony.assigned_to(p).is_empty()
		"blocked":
			return colony.has_blockage(p)
		"building":
			return p.phase != Project.Phase.DONE or p.repairing
		"paused":
			return p.paused
	return false


func _show_objects() -> void:
	_select(null, null)
	hud.close_overlays()
	_info_target = []
	var types := {}
	for p in colony.projects:
		types[_obj_type_of(p)] = true
	var keys := types.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return _obj_type_name(a) < _obj_type_name(b))
	if not types.has(_obj_type):
		_obj_type = ""
	var shown := colony.projects.filter(func(p: Project) -> bool:
		var any_on := false
		for f in OBJ_FLAGS:
			if _obj_flags.get(f[0], false):
				any_on = true
				if _obj_flag(p, f[0]):
					return true
		return not any_on)
	# Сначала то, что требует внимания; потом по типу и глубине.
	var urgent := func(p: Project) -> int:
		return 0 if _obj_flag(p, "repair") or _obj_flag(p, "blocked") or _obj_flag(p, "noworker") else 1
	shown.sort_custom(func(a: Project, b: Project) -> bool:
		if urgent.call(a) != urgent.call(b):
			return urgent.call(a) < urgent.call(b)
		if _obj_type_of(a) != _obj_type_of(b):
			return _obj_type_name(_obj_type_of(a)) < _obj_type_name(_obj_type_of(b))
		return a.rect.position.y < b.rect.position.y)
	var items := []
	for p: Project in shown:
		var bits: PackedStringArray = []
		if p.phase != Project.Phase.DONE or p.repairing:
			bits.append(p.phase_name())
		if colony.needs_repair(p):
			bits.append("ТРЕБУЕТ РЕМОНТА")
		if colony.has_blockage(p):
			bits.append("ЗАВАЛ")
		if p.paused:
			bits.append("на паузе")
		if colony.is_workplace(p) and p.kind != Project.Kind.BRIDGE:
			var n := colony.assigned_to(p).size()
			bits.append("НЕТ РАБОТНИКОВ" if n == 0 and p.phase == Project.Phase.DONE else "работников %d/%d" % [n, colony.work_slots(p)])
		if p.wear >= 0.05:
			bits.append("износ %d%%" % roundi(p.wear * 100))
		bits.append("глубина " + colony._depth_text(p.rect.get_center()))
		var open := func() -> void:
			_select(null, p)
			world_view.focus_cell(p.rect.get_center())
			_card_back = [["project", p.id], func() -> void: _show_objects()]
		var warn: PackedStringArray = []
		for f in [["repair", "требует ремонта"], ["blocked", "завал"], ["noworker", "нет работников"]]:
			if _obj_flag(p, f[0]):
				warn.append(f[1])
		# Тревоги — красной строкой, в описании их не повторяем.
		bits = PackedStringArray(Array(bits).filter(func(b: String) -> bool:
			return b != "ТРЕБУЕТ РЕМОНТА" and b != "ЗАВАЛ" and b != "НЕТ РАБОТНИКОВ"))
		var pic: String = ROOM_PICS.get(p.purpose, "") if p.kind == Project.Kind.ROOM else ""
		items.append({"name": p.title(), "info": " · ".join(bits), "open": open, "warn": ", ".join(warn),
			"tex": "res://assets/furniture/%s.png" % pic if not pic.is_empty() else "", "glyph": KIND_GLYPHS.get(p.kind, "room"),
			"type": _obj_type_of(p)})
	var to_fix := colony.projects.filter(func(p: Project) -> bool: return colony.needs_repair(p)).size()
	var actions := []
	if to_fix > 0:
		actions.append(["Отремонтировать все (%d)" % to_fix, func() -> void:
			var n := colony.repair_all()
			hud.log_event("Ремонт начат: %d" % n, "info")
			_update_repair_badge()
			_show_objects(), "primary"])
	# Вкладки — типы построек, фильтры состояния — переключателями над списком.
	var filters := []
	for f in OBJ_FLAGS:
		filters.append([f[0], f[1], bool(_obj_flags.get(f[0], false))])
	var on_filter := func(key: String, on: bool) -> void:
		_obj_flags[key] = on
		_show_objects()
	var empty := "Пока нет построек." if colony.projects.is_empty() else "Ничего не подходит под фильтр."
	var tabs := [{"name": "Все", "type": "", "items": [], "filters": filters, "on_filter": on_filter, "empty": empty}]
	for key in keys:
		tabs.append({"name": _obj_type_name(key), "type": key, "items": [], "filters": filters, "on_filter": on_filter,
			"empty": "Ничего не подходит под фильтр."})
	for t: Dictionary in tabs:
		var ty: String = t["type"]
		t["items"] = items.filter(func(it: Dictionary) -> bool: return ty.is_empty() or it["type"] == ty)
	var start := 0
	for ti in tabs.size():
		if tabs[ti]["type"] == _obj_type:
			start = ti
	hud.show_list({"title": "Постройки", "subtitle": "всего %d · требуют ремонта %d" % [colony.projects.size(), to_fix],
		"tabs": tabs, "actions": actions, "on_tab": func(ti: int) -> void: _obj_type = tabs[ti]["type"]}, start)


## Выбор типа построек: все типы, что есть в колонии (сколько каждого).
func _pick_obj_type(keys: Array) -> void:
	var count := {}
	for p in colony.projects:
		var k := _obj_type_of(p)
		count[k] = int(count.get(k, 0)) + 1
	var items := [["", "Все (%d)" % colony.projects.size(), _obj_type.is_empty()]]
	for k in keys:
		items.append([k, "%s (%d)" % [_obj_type_name(k), int(count.get(k, 0))], k == _obj_type])
	hud.show_panel({"title": "Тип построек", "subtitle": "что показать в списке",
		"controls": [{"type": "checks", "label": "Выберите:", "items": items, "toggled": func(k: String, _on: bool) -> void:
			_obj_type = k
			_show_objects()}],
		"actions": [["Назад", _show_objects]]})


## Ключ на кнопке «Постройки», если что-то требует ремонта.
func _update_repair_badge() -> void:
	var any := false
	for p in colony.projects:
		if colony.needs_repair(p):
			any = true
			break
	hud.set_repair_badge(any)


## Внешность для портрета: облучённым — знак радиации в углу.
static func _looks(u: Unit) -> Dictionary:
	var d := Genetics.looks(u.genome)
	if u.irradiated:
		d["irradiated"] = true
	# Значки в углах портрета: мутант (по редкости), пол.
	d["mutant"] = Genetics.rarity(u.genome) if Genetics.is_mutant(u.genome) else -1
	d["sex_badge"] = true
	return d


func _unit_spec(u: Unit) -> Dictionary:
	var g := u.genome
	var who := "♂ мужчина" if u.sex == Unit.Sex.MALE else "♀ женщина"
	if u.child:
		who = "%s %s, вырастет через %s" % ["♂" if u.sex == Unit.Sex.MALE else "♀",
			"малыш" if u.age < Unit.CHILD_TIME * 0.5 else "подросток", Colony.game_span(Unit.CHILD_TIME - u.age)]
	var task: String = Unit.TASK_NAMES[u.task]
	if u.gather_room != 0:
		task += " для склада"
	var rows := []
	if not g.is_empty():
		var tags := []
		var age_line := "Возраст: %s · %d-е поколение" % [u.age_text(), u.generation]
		tags.append([age_line, Color.WHITE])
		if u.is_elder():
			tags.append(["Пожилой — работает и ходит медленнее, детей не будет", Color(1.0, 0.75, 0.5)])
		if u.irradiated:
			tags.append(["Облучён ураном — живёт на 30% меньше (около 7 лет вместо 10), дети будут мутантами (оба родителя облучены — по две мутации)", Color(0.6, 1.0, 0.35)])
		var pers: String = g.get("personality", "")
		if not pers.is_empty():
			tags.append(["Характер: " + pers, Color.WHITE])
		if Genetics.is_super(g):
			tags.append(["СУПЕР-ГАВРИК — все характеристики ×1,5, неуязвим: умирает только от старости", Color(0.3, 0.9, 0.85)])
		var mt := Genetics.mutation_text(g)
		if not mt.is_empty():
			var rarity_cols := [Color(0.6, 0.85, 0.6), Color(0.5, 0.75, 1.0), Color(0.8, 0.6, 1.0), Color(1.0, 0.8, 0.3)]
			tags.append([mt, rarity_cols[maxi(0, Genetics.rarity(g))]])
		# Что даёт каждая мутация (узор — «ничего не даёт»).
		for line in Genetics.mutation_effects(g):
			tags.append(["• " + line, Color(0.85, 0.9, 0.8)])
		var ab := Genetics.ability_text(g)
		if not ab.is_empty():
			tags.append(["Умеет: " + ab, Hud.MUTED])
		tags.append(["Занятие: " + colony.role_name(u).to_lower() + _pending_text(u), Hud.MUTED])
		if not u.stuck_note.is_empty():
			tags.append(["Не может работать: %s — проложите путь (лестница, тоннель)" % u.stuck_note, Color(1.0, 0.6, 0.4)])
		# Почему не на своём месте: холодная ферма — грибы не растут, работы нет, помогает другим.
		var wp := colony.project_by_id(u.workplace) if u.workplace != 0 else null
		if wp != null and wp.purpose == RoomType.FARM and not colony.farm_warm(wp):
			tags.append(["Ферма холодная (%d °C, нужно от %d °C) — грибы не растут. Поставьте рядом очаг" % [
				roundi(colony.room_temp(wp)), roundi(Colony.FARM_MIN_TEMP)], Color(1.0, 0.7, 0.45)])
		elif u.task == Unit.Task.WARM:
			tags.append(["%s — здоровье %d%% (греется до %d%%%s)" % ["Остывает: перегрелся(лась) и ослаб(ла)" if u.too_hot else "Греется: замёрз(ла) и ослаб(ла)",
				roundi(u.health), roundi(Colony.WARM_UNTIL),
				", %d °C — поправляется ×%d" % [roundi(colony.elements.temperature(u.cell())), roundi(colony.warm_heal(u))] if u.state == Unit.State.WORK else ""],
				Color(1.0, 0.7, 0.45) if u.too_hot else Color(0.6, 0.8, 1.0)])
		if u.calling > 0:
			tags.append(["Работа по призванию: навык растёт быстрее, настроение лучше", Color(0.6, 0.9, 0.6)])
		elif u.calling < 0:
			tags.append(["Работа не по душе: навык растёт медленнее, настроение хуже", Color(1.0, 0.7, 0.45)])
		rows.append({"type": "portrait", "looks": _looks(u), "tags": tags})
	rows.append_array([_need_bar("Сытость", u.satiety), _need_bar("Настроение", u.mood())])
	if u.health < 99.5:
		rows.append(_need_bar("Здоровье", u.health))
	if u.task == Unit.Task.HAUL and u.carry_amount > 0:
		rows.append({"type": "resources", "label": "Несёт", "items": [[u.carry_key, u.carry_amount, -1, true]]})
	if not u.stats.is_empty():
		rows.append({"type": "section", "text": "Характеристики (100% — обычный гаврик)"})
		var items := []
		for k in Genetics.STATS:
			var v: float = u.stat(k)
			items.append([Genetics.STAT_NAMES[k], v, v >= 1.0 if k != "appetite" else v <= 1.0])
		rows.append({"type": "stats", "items": items})
	if not u.child:
		var skills := []
		for k in ["dig", "build", "gather", "farm", "science"]:
			skills.append(["", "%s %d" % [Unit.SKILL_NAMES[k], u.level(k)]])
		rows.append({"type": "chips", "label": "Навыки", "items": skills})
	# Семья и знакомые.
	var family := []
	if u.partner_id != 0:
		var partner := colony.unit_by_id(u.partner_id)
		if partner != null:
			family.append(["people", "пара: " + partner.name])
	elif not colony.partner_away(u).is_empty():
		family.append(["people", "пара: %s — на планете %s (вместе — только если снова встретятся)" % [u.partner_name, Planet.planet_name(colony.partner_away(u))]])
	if not u.mother_name.is_empty() or not u.father_name.is_empty():
		var parents: PackedStringArray = []
		for n in [u.mother_name, u.father_name]:
			if not n.is_empty():
				parents.append(n)
		family.append(["", "родители: " + " и ".join(parents)])
	var kids: PackedStringArray = []
	for o in colony.units:
		if o.mother_id == u.id or o.father_id == u.id:
			kids.append(o.name)
	if not kids.is_empty():
		family.append(["", "дети: " + ", ".join(kids)])
	if not u.child:
		var friends: PackedStringArray = []
		for f in colony.best_friends(u):
			friends.append("%s %d%%" % [f[0].name, roundi(minf(1.0, f[1] / Colony.ACQUAINT_PAIR) * 100)])
		if not friends.is_empty():
			family.append(["", "знакомые: " + ", ".join(friends)])
	if not family.is_empty():
		rows.append({"type": "chips", "label": "Семья", "items": family})
	var extra := [["home", "кровать есть" if u.bed_room != 0 else "нет кровати",
		Color.WHITE if u.bed_room != 0 else Color(1.0, 0.6, 0.5)]]
	if u.pregnancy >= 0.0:
		extra.append(["", "ждёт ребёнка", Color(1.0, 0.7, 0.8)])
	if u.child:
		extra.append(["", "ест вдвое больше"])
	if u.state == Unit.State.WORK and colony.light_factor(u) < 1.0:
		extra.append(["", "темно — работает медленнее (%d%%)" % roundi(colony.light_factor(u) * 100.0), Color(1.0, 0.8, 0.5)])
	var cold := Colony.cold_limit(u)
	if colony.elements.temperature(u.cell()) < cold:
		extra.append(["", "мёрзнет", Color(0.6, 0.8, 1.0)])
	rows.append({"type": "chips", "items": extra})
	var spec := {"title": u.name, "subtitle": "%s · %s" % [who, task], "rows": rows}
	spec["room"] = _unit_view(u, rows)
	return spec


## Широкая карточка гаврика (как у комнаты): слева портрет и черты, в середине — проблемы,
## потребности, занятие, характеристики и навыки, справа — семья списком; подробности — «Описание».
func _unit_view(u: Unit, rows: Array) -> Dictionary:
	var g := u.genome
	var out := {"size": u.age_text(), "tex": "", "glyph": "people", "portrait": _looks(u), "conds_title": "Черты"}
	# Статус в шапке.
	var task: String = Unit.TASK_NAMES[u.task]
	var bad := u.satiety < 25.0 or u.health < 50.0
	out["status"] = [task.capitalize(), "bad" if bad else ("good" if u.state == Unit.State.WORK else "warn")]
	# Черты — плашками слева.
	var conds := []
	# Занятие — первой плашкой (по призванию — зелёным, не по душе — оранжевым).
	var job := colony.role_name(u) + _pending_text(u)
	if u.calling > 0:
		conds.append(["build", job + " · по призванию", Color(0.6, 0.95, 0.6)])
	elif u.calling < 0:
		conds.append(["build", job + " · не по душе", Color(1.0, 0.7, 0.45)])
	else:
		conds.append(["build", job])
	conds.append(["", "♂ мужчина" if u.sex == Unit.Sex.MALE else "♀ женщина"])
	conds.append(["", "%d-е поколение" % u.generation])
	if Genetics.is_super(g):
		conds.append(["", "Супер-Гаврик", Color(0.3, 0.9, 0.85)])
	elif Genetics.is_mutant(g):
		conds.append(["", "Мутант", Color(0.8, 0.6, 1.0)])
	var pers: String = g.get("personality", "")
	if not pers.is_empty():
		conds.append(["", pers])
	if u.is_elder():
		conds.append(["", "пожилой", Color(1.0, 0.75, 0.5)])
	if u.irradiated:
		conds.append(["", "облучён", Color(0.6, 1.0, 0.35)])
	if u.pregnancy >= 0.0:
		conds.append(["", "ждёт ребёнка", Color(1.0, 0.7, 0.8)])
	if not u.child:
		conds.append(["home", "своя кровать" if u.bed_room != 0 else "без кровати"])
	out["conds"] = conds
	# Потребности — справа от портрета.
	out["needs"] = [_need_bar("Сытость", u.satiety), _need_bar("Настроение", u.mood()), _need_bar("Здоровье", u.health)]
	# Семья — список справа.
	var fam := []
	var add := func(o: Unit, role: String) -> void:
		fam.append({"name": o.name + ("  ♀" if o.sex == Unit.Sex.FEMALE else "  ♂"), "looks": _looks(o), "sub": role,
			"state": Unit.TASK_NAMES[o.task].capitalize(), "working": o.state == Unit.State.WORK,
			"open": _opener(o, func() -> void: _show_unit(u))})
	if u.partner_id != 0 and colony.unit_by_id(u.partner_id) != null:
		add.call(colony.unit_by_id(u.partner_id), "пара")
	for pid in [u.mother_id, u.father_id]:
		var par := colony.unit_by_id(pid) if pid != 0 else null
		if par != null:
			add.call(par, "мама" if par.sex == Unit.Sex.FEMALE else "папа")
	for o in colony.units:
		if o.mother_id == u.id or o.father_id == u.id:
			add.call(o, "дочь" if o.sex == Unit.Sex.FEMALE else "сын")
	out["workers"] = fam
	out["side_title"] = "Семья"
	# Описание: гены, мутации и что они дают, умения, знакомые.
	var secs := []
	var gl := []
	var mt := Genetics.mutation_text(g)
	if not mt.is_empty():
		gl.append(mt)
	for line in Genetics.mutation_effects(g):
		gl.append(line)
	if Genetics.is_super(g):
		gl.append("Супер-Гаврик: все характеристики ×1,5, неуязвим — умирает только от старости.")
	if u.irradiated:
		gl.append("Облучён ураном: живёт на 30% меньше, дети будут мутантами.")
	if not gl.is_empty():
		secs.append(["Гены и мутации", "flask", gl])
	var ab := Genetics.ability_text(g)
	if not ab.is_empty():
		secs.append(["Умеет", "build", [ab]])
	var friends := []
	if not u.child:
		for f in colony.best_friends(u):
			friends.append("%s — знакомы на %d%%" % [f[0].name, roundi(minf(1.0, f[1] / Colony.ACQUAINT_PAIR) * 100)])
	if not friends.is_empty():
		secs.append(["Знакомые", "people", friends])
	var mother_father := []
	for n in [u.mother_name, u.father_name]:
		if not n.is_empty():
			mother_father.append(n)
	if not mother_father.is_empty():
		secs.append(["Родители", "people", [" и ".join(mother_father)]])
	out["desc_sections"] = secs
	# В середине — только характеристики, навыки и что несёт: остальное разложено выше.
	var keep := rows.filter(func(r: Dictionary) -> bool:
		return r.get("type", "") == "stats" or r.get("type", "") == "section" or r.get("label", "") == "Навыки" or r.get("label", "") == "Несёт")
	# Проблемы — оранжевыми плашками сверху.
	var warns := []
	if not u.stuck_note.is_empty():
		warns.append("Не может работать: %s — проложите путь (лестница, тоннель)." % u.stuck_note)
	if u.satiety < 25.0:
		warns.append("Голодает — нужна еда на складе или в столовой.")
	if colony.elements.temperature(u.cell()) < Colony.cold_limit(u):
		warns.append("Мёрзнет — поставьте рядом очаг.")
	# Без кровати настроение на 20 ниже; тревожно, только когда из-за этого не заводит пару
	# (настроение ниже 45) — иначе это лишь плашка в чертах.
	if u.bed_room == 0 and not u.child and u.mood() < 45.0:
		warns.append("Нет кровати — настроение низкое, пару не заведёт.")
	var wp := colony.project_by_id(u.workplace) if u.workplace != 0 else null
	if wp != null and wp.purpose == RoomType.FARM and not colony.farm_warm(wp):
		warns.append("Ферма холодная (%d °C) — грибы не растут, фермер ждёт. Поставьте рядом очаг." % roundi(colony.room_temp(wp)))
	rows.clear()
	for w in warns:
		rows.append({"type": "warning", "text": w})
	rows.append_array(keep)
	return out


# --- Мини-меню на карте: сдвиг комнаты, продление, бур ------------------------------------
## Карточка закрывается, камера — на постройку, внизу — маленькое меню, рамка нового места —
## на карте (зелёная — можно, красная — нельзя).
var _tool_on := false


func _tool_start(p: Project) -> void:
	hud.hide_info()
	_info_target = []
	# Постройка, которую двигают или продлевают, остаётся выделенной.
	world_view.structures.selected_project = p.id
	_pick_fresh = _tool_pick
	_manual_pick = []
	_tool_on = true
	_tool_fresh = true


func _tool_close() -> void:
	if not _tool_on:
		return
	_tool_on = false
	_tool_ctx = {}
	hud.hide_tool()
	world_view.structures.preview = Rect2i()
	world_view.structures.tool_arrows = []


# --- «Выбрать на карте»: стрелки вокруг постройки тянут пальцем -----------------------------
## Включено ли (запоминается между мини-меню).
var _tool_pick := false
## Текущее мини-меню: {"dirs", "dir_i", "n", "max", "base", "reach", "apply": Callable(номер, n)}.
var _tool_ctx := {}
var _grab_dir_i := -1
var _grab_off := 0
var _tool_dragging := false


## Запоминает, что сейчас настраивают, и ставит стрелки (у выбранной стороны — за концом рамки).
func _tool_set(ctx: Dictionary, spec: Dictionary) -> void:
	_tool_ctx = ctx
	var fresh := _tool_pick and _pick_fresh
	if fresh and _manual_pick.is_empty():
		_manual_pick = [int(ctx["dir_i"]), int(ctx["n"])]
	var arrows := []
	if _tool_pick:
		for i in ctx["dirs"].size():
			var d: Vector2i = ctx["dirs"][i]
			# Стрелки — от самой постройки (тянут от начала, а не от конца рамки).
			arrows.append([_arrow_area(ctx["base"], d), d, not fresh and i == int(ctx["dir_i"])])
	world_view.structures.tool_arrows = arrows
	if fresh:
		# Режим «на карте» только включили — прежний выбор не показываем: рамка появится,
		# когда потянут стрелку.
		world_view.structures.preview = Rect2i()
		spec["dir"] = -1
		spec.erase("len")
		spec["cost"] = []
		spec["no_cost"] = true
		spec["warn"] = ""
		spec["blocked"] = true
		spec["info"] = "Зажмите зелёную стрелку у постройки и тяните: куда и на сколько — покажет рамка."
		spec["on_ok"] = func() -> void: pass
	spec["pick"] = _tool_pick
	spec["on_pick"] = func() -> void:
		var c: Dictionary = _tool_ctx
		_tool_pick = not _tool_pick
		_pick_fresh = _tool_pick
		if c.is_empty():
			return
		if _tool_pick:
			# Запоминаем ручной выбор — выключат «на карте», он вернётся.
			_manual_pick = [int(c["dir_i"]), int(c["n"])]
			c["apply"].call(int(c["dir_i"]), int(c["n"]))
		elif not _manual_pick.is_empty():
			c["apply"].call(_manual_pick[0], _manual_pick[1])
		else:
			c["apply"].call(int(c["dir_i"]), int(c["n"]))
	hud.show_tool(spec)


## «На карте» включено, а стрелку ещё не тянули — выбора нет (начинаем с нуля).
var _pick_fresh := false
## Ручной выбор (сторона, длина) до включения «на карте» — возвращается при выключении.
var _manual_pick: Array = []


## Клетки стрелки: полоса в клетку шириной вдоль стороны r в сторону d.
static func _arrow_area(r: Rect2i, d: Vector2i) -> Rect2i:
	match d:
		Vector2i.RIGHT:
			return Rect2i(r.end.x, r.position.y, 1, r.size.y)
		Vector2i.LEFT:
			return Rect2i(r.position.x - 1, r.position.y, 1, r.size.y)
		Vector2i.DOWN:
			return Rect2i(r.position.x, r.end.y, r.size.x, 1)
	return Rect2i(r.position.x, r.position.y - 1, r.size.x, 1)


## На сколько клеток от стороны постройки палец (вдоль направления).
static func _cells_from(base: Rect2i, d: Vector2i, c: Vector2i) -> int:
	match d:
		Vector2i.RIGHT:
			return c.x - base.end.x + 1
		Vector2i.LEFT:
			return base.position.x - c.x
		Vector2i.DOWN:
			return c.y - base.end.y + 1
	return base.position.y - c.y


func _grab_test(pos: Vector2) -> bool:
	if not _tool_on or not _tool_pick or _tool_ctx.is_empty():
		return false
	var c := world_view.screen_to_cell(pos)
	for a: Array in world_view.structures.tool_arrows:
		if (a[0] as Rect2i).grow(1).has_point(c):
			var i: int = _tool_ctx["dirs"].find(a[1])
			if i < 0:
				continue
			_grab_dir_i = i
			_grab_off = 0
			_tool_dragging = true
			_pick_fresh = false
			# Длина — сколько клеток от края постройки до пальца: зажал у края — 1 м, тянешь дальше.
			_tool_ctx["apply"].call(i, clampi(_cells_from(_tool_ctx["base"], a[1], c), 1, maxi(1, int(_tool_ctx["max"]))))
			return true
	return false


func _grab_moved(pos: Vector2) -> void:
	if _grab_dir_i < 0 or _tool_ctx.is_empty():
		return
	var d: Vector2i = _tool_ctx["dirs"][_grab_dir_i]
	var n := clampi(_cells_from(_tool_ctx["base"], d, world_view.screen_to_cell(pos)) + _grab_off, 1, maxi(1, int(_tool_ctx["max"])))
	if n != int(_tool_ctx["n"]) or _grab_dir_i != int(_tool_ctx["dir_i"]):
		_tool_ctx["apply"].call(_grab_dir_i, n)


func _grab_ended(_pos: Vector2) -> void:
	_grab_dir_i = -1
	_tool_dragging = false


func _tool_back(p: Project) -> void:
	_tool_close()
	if colony.projects.has(p):
		_select(null, p)


func _tool_preview(r: Rect2i, ok: bool, text: String, base: Rect2i) -> void:
	var s := world_view.structures
	s.preview = r
	s.preview_ok = ok
	s.preview_text = text
	# Пока тянут стрелку — камеру не дёргаем.
	if not _tool_dragging:
		_tool_focus(r.merge(base), _tool_fresh)
	_tool_fresh = false


var _tool_fresh := false


## Камера — на постройку и рамку нового места по центру свободной части экрана (без мини-меню
## справа); не влезают — отдаляем. Без force двигаем, только если рамка ушла из этой части.
func _tool_focus(r: Rect2i, force: bool) -> void:
	var cam := world_view.camera
	var vp := get_viewport().get_visible_rect().size
	var free := hud.tool_free_rect()
	var a := world_view.cell_to_local(r.position)
	var b := world_view.cell_to_local(r.end)
	var need := b - a
	var z := cam.zoom.x
	if need.y * z > free.size.y * 0.85 or need.x * z > free.size.x * 0.85:
		z = maxf(0.3, minf(free.size.y * 0.85 / maxf(1.0, need.y), free.size.x * 0.85 / maxf(1.0, need.x)))
	if not force and is_equal_approx(z, cam.zoom.x):
		var sa := (a - cam.position) * z + vp * 0.5
		var sb := (b - cam.position) * z + vp * 0.5
		if free.has_point(sa) and free.has_point(sb):
			return
	cam.zoom = Vector2(z, z)
	# Середина рамки — в середину свободной части.
	cam.position = (a + b) * 0.5 - (free.get_center() - vp * 0.5) / z


const DIR_ARROWS := {Vector2i.LEFT: "←", Vector2i.RIGHT: "→", Vector2i.UP: "↑", Vector2i.DOWN: "↓"}


func _move_tool(p: Project) -> void:
	_tool_start(p)
	_move_tool_show(p)


func _move_tool_show(p: Project) -> void:
	var dir: Vector2i = MOVE_DIRS[_move_dir_i]
	var mx := maxi(1, Colony.move_max(p, dir))
	_move_len = clampi(_move_len, 1, mx)
	var check: Array = colony.move_check(p, dir, _move_len)
	_tool_preview(Rect2i(p.rect.position + dir * _move_len, p.rect.size), (check[0] as String).is_empty(), "%s %d м" % [DIR_ARROWS[dir], _move_len], p.rect)
	var go := func() -> void:
		var err := colony.start_move(p, dir, _move_len)
		if not err.is_empty():
			hud.log_event(err, "warning")
		_tool_back(p)
	_tool_set({"dirs": MOVE_DIRS.duplicate(), "dir_i": _move_dir_i, "n": _move_len, "max": mx, "base": p.rect,
		"reach": p.rect.merge(Rect2i(p.rect.position + dir * _move_len, p.rect.size)),
		"apply": func(i: int, n: int) -> void:
			_move_dir_i = i
			_move_len = n
			_move_tool_show(p)}, {"title": "Сдвинуть: " + p.title(), "icon": "bridge",
		"dir_vecs": MOVE_DIRS.duplicate(), "dir": _move_dir_i,
		"on_dir": func(i: int) -> void:
			_move_dir_i = i
			_move_tool_show(p),
		"len": _move_len, "len_min": 1, "len_max": mx,
		"on_len": func(n: int) -> void:
			_move_len = n
			_move_tool_show(p),
		"cost": _cost_items(colony.move_cost(p)),
		"info": "Вбок — до %d м за раз, вверх и вниз — до 3 м. Всё внутри едет вместе с комнатой." % p.rect.size.x,
		"warn": check[0] if not (check[0] as String).is_empty() else check[1],
		"blocked": not (check[0] as String).is_empty(),
		"ok": "Сдвинуть",
		"on_ok": func() -> void:
			var c: Array = colony.move_check(p, dir, _move_len)
			if not (c[0] as String).is_empty():
				hud.log_event(c[0], "warning")
			elif not (c[1] as String).is_empty():
				hud.ask("Сдвиг комнаты", c[1], "Продолжить", go)
			else:
				go.call(),
		"on_cancel": func() -> void: _tool_back(p)})


var _ext_dir_i := 0


func _extend_tool(p: Project) -> void:
	_tool_start(p)
	_extend_tool_show(p)


func _extend_tool_show(p: Project) -> void:
	var dirs := Colony.extend_dirs(p)
	if dirs.is_empty():
		_tool_back(p)
		return
	_ext_dir_i = clampi(_ext_dir_i, 0, dirs.size() - 1)
	var d: Vector2i = dirs[_ext_dir_i]
	var n := clampi(p.order_len, 1, Colony.EXTEND_MAX)
	var err := colony.extend_error(p, d, n)
	_tool_preview(Colony.extend_rect(p, d, n), err.is_empty(), "+%d м" % n, p.rect)
	_taken = {}
	var cost := _extend_cost(p, d, n)
	_tool_set({"dirs": Array(dirs), "dir_i": _ext_dir_i, "n": n, "max": Colony.EXTEND_MAX, "base": p.rect,
		"reach": p.rect.merge(Colony.extend_rect(p, d, n)),
		"apply": func(i: int, v: int) -> void:
			_ext_dir_i = i
			p.order_len = v
			_extend_len = v
			_extend_tool_show(p)}, {"title": "Продлить: " + p.title(), "icon": "build",
		"dir_vecs": Array(dirs), "dir": _ext_dir_i,
		"on_dir": func(i: int) -> void:
			_ext_dir_i = i
			_extend_tool_show(p),
		"len": n, "len_min": 1, "len_max": Colony.EXTEND_MAX,
		"on_len": func(v: int) -> void:
			p.order_len = v
			_extend_len = v
			_extend_tool_show(p),
		"cost": _cost_items(cost, true),
		"info": "Продолжение копают и укрепляют, потом оно сливается с этой постройкой." if not cost.is_empty() else "Там пусто — копать и укреплять нечего.",
		"warn": err, "blocked": not err.is_empty(), "ok": "Продлить",
		"on_ok": func() -> void:
			var e := colony.extend_error(p, d, n)
			if not e.is_empty():
				hud.log_event(e, "warning")
				return
			var q := colony.extend_project(p, d, n)
			_tool_close()
			_select(null, q if q != null else p),
		"on_cancel": func() -> void: _tool_back(p)})


var _drill_dir_i := 0


func _drill_tool(p: Project) -> void:
	_tool_start(p)
	_drill_tool_show(p)


func _drill_tool_show(p: Project) -> void:
	# Бур-лифт — только в свою сторону: лифт идёт следом.
	var dirs: Array = [p.drill_lift_dir()] if p.link_id != 0 else MOVE_DIRS.duplicate()
	_drill_dir_i = clampi(_drill_dir_i, 0, dirs.size() - 1)
	var d: Vector2i = dirs[_drill_dir_i]
	var n := clampi(p.order_len, 1, Colony.DRILL_MAX)
	var err := colony.drill_error(p, d, n)
	_tool_preview(Colony.drill_path(p, d, n), err.is_empty(), "%s %d м" % [DIR_ARROWS[d], n], p.rect)
	_tool_set({"dirs": dirs.duplicate(), "dir_i": _drill_dir_i, "n": n, "max": Colony.DRILL_MAX, "base": p.rect,
		"reach": p.rect.merge(Colony.drill_path(p, d, n)),
		"apply": func(i: int, v: int) -> void:
			_drill_dir_i = i
			p.order_len = v
			_drill_len = v
			_drill_tool_show(p)}, {"title": "Сверлить: " + p.title(), "icon": "build",
		"dir_vecs": dirs.duplicate(), "dir": _drill_dir_i,
		"on_dir": func(i: int) -> void:
			_drill_dir_i = i
			_drill_tool_show(p),
		"len": n, "len_min": 1, "len_max": Colony.DRILL_MAX,
		"on_len": func(v: int) -> void:
			p.order_len = v
			_drill_len = v
			_drill_tool_show(p),
		"cost": _cost_items({"iron": Colony.drill_casing(n)}),
		"info": "Железо — на обсадку хода: 1 на %d м." % Colony.DRILL_CASING_M,
		"warn": err, "blocked": not err.is_empty(), "ok": "Сверлить",
		"on_ok": func() -> void:
			var e := colony.start_drill(p, d, n)
			if not e.is_empty():
				hud.log_event(e, "warning")
				return
			_tool_back(p),
		"on_cancel": func() -> void: _tool_back(p)})


func _reward_offer(p: Project) -> Dictionary:
	var boost := colony.reward_boost
	if boost.project_id == p.id and boost.kind != RewardBoost.Kind.NONE:
		return {"text": "%s ×2 · %s" % [RewardBoost.TITLES[boost.kind], boost.time_text(boost.remaining)]}
	var kind := colony.reward_kind(p)
	if kind == RewardBoost.Kind.NONE or p.paused or not _can_offer_rewards():
		return {}
	return {"text": "Ролик · %s ×2 на 5 мин" % RewardBoost.TITLES[kind],
		"show": _show_reward_ad.bind(p)}


func _can_offer_rewards() -> bool:
	return _rewarded_ads.available and not _rewarded_ads.showing and universe.reward_boost_world().is_empty()


func _show_reward_list() -> void:
	if not _can_offer_rewards() or hud.menu_open():
		return
	var items: Array[Dictionary] = []
	for p in colony.projects:
		var kind := colony.reward_kind(p)
		if p.paused or kind == RewardBoost.Kind.NONE:
			continue
		var detail := p.phase_name()
		var glyph: String = KIND_GLYPHS.get(p.kind, "room")
		var texture_path := ""
		if kind == RewardBoost.Kind.HARVEST:
			detail = "двойной урожай"
			texture_path = "res://assets/furniture/" + ROOM_PICS[RoomType.FARM] + ".png"
		elif kind == RewardBoost.Kind.SCIENCE:
			detail = Research.tech_name(colony.research.current)
			glyph = "flask"
		var center := p.rect.get_center()
		var offset := center.x - colony.home.x
		var location := "%d м %s базы" % [absi(offset), "левее" if offset < 0 else "правее"] if offset != 0 else "у базы"
		items.append({
			"name": "%s ×2 · %s" % [RewardBoost.TITLES[kind], p.title()],
			"info": "%s · %s · %s" % [detail, location, colony._depth_text(center)],
			"glyph": glyph,
			"tex": texture_path,
			"button": "Смотреть ролик",
			"style": "reward",
			"pick": func() -> void:
				hud.close_choice()
				_show_reward_ad(p),
		})
	if not items.is_empty():
		hud.show_reward_list(items)


func _show_reward_ad(p: Project) -> void:
	var kind := colony.reward_kind(p)
	if kind == RewardBoost.Kind.NONE or p.paused or colony.project_by_id(p.id) != p \
			or not _can_offer_rewards() or hud.menu_open():
		return
	var target_colony := colony
	var technology := colony.research.current if kind == RewardBoost.Kind.SCIENCE else ""
	var reward := func() -> void:
		if universe.reward_boost_world().is_empty() and not p.paused \
				and target_colony.project_by_id(p.id) == p and target_colony.reward_kind(p) == kind \
				and (kind != RewardBoost.Kind.SCIENCE or target_colony.research.current == technology) \
				and target_colony.reward_boost.start(kind, p.id, technology):
			_save()
			_status_timer = 0.0
			hud.log_event("%s ×2 на 5 минут" % RewardBoost.TITLES[kind], "good", p.rect.get_center())
	if _rewarded_ads.show_ad(reward, func() -> void:
		hud.log_event("Реклама пока недоступна", "info")):
		hud.set_rewards_available(false)
		_status_timer = 0.0


func _show_project(p: Project) -> void:
	var actions := []
	var controls := []
	if p.phase == Project.Phase.DIG or p.phase == Project.Phase.BUILD or p.phase == Project.Phase.EQUIP:
		actions.append(["Продолжить" if p.paused else "Пауза", func() -> void:
			colony.set_paused(p, not p.paused)
			_show_project(p)])
		if (p.kind == Project.Kind.MINE or p.kind == Project.Kind.TUNNEL or p.kind == Project.Kind.DRILL) and p.phase == Project.Phase.DIG \
				or p.kind == Project.Kind.BRIDGE and p.phase == Project.Phase.BUILD:
			# Шахту, тоннель и мост можно остановить в любой момент: готовые метры остаются.
			actions.append(["Остановить", func() -> void:
				colony.cancel_project(p)
				if colony.projects.has(p):
					_show_project(p)
				else:
					_select(null, null), "danger"])
		else:
			actions.append(["Отменить", func() -> void:
				colony.cancel_project(p)
				_select(null, null), "danger"])
		controls.append(_workers_stepper(p.workers, func(v: int) -> void: p.workers = v))
	if p.purpose == RoomType.FORGE and p.phase == Project.Phase.DONE:
		controls.append_array(_forge_controls(p))
	# Приоритет: бригада бросает другие стройки и идёт сюда.
	if colony.can_prioritize(p):
		actions.push_front(["Снять приоритет" if p.priority else "Приоритет", func() -> void:
			colony.set_priority(p, not p.priority)
			_show_project(p), "" if p.priority else "primary"])
	if colony.has_blockage(p):
		actions.push_front(["Разобрать завал", func() -> void:
			colony.clear_blockage(p)
			_show_project(p), "primary"])
	if p.phase == Project.Phase.DONE and p.paused:
		actions.append(["Продолжить", func() -> void:
			colony.set_paused(p, false)
			_show_project(p)])
	if p.kind == Project.Kind.ROOM and p.phase == Project.Phase.DONE and not p.repairing \
			and p.purpose != RoomType.SHIP and p.purpose != RoomType.LAUNCHPAD:
		actions.append(["Сдвинуть", func() -> void: _move_tool(p)])
	if p.phase == Project.Phase.DONE:
		if p.repairing:
			controls.append(_workers_stepper(p.workers, func(v: int) -> void: p.workers = v))
			actions.append(["Отменить сдвиг" if p.move_dir != Vector2i.ZERO else "Отменить ремонт", func() -> void:
				colony.cancel_project(p)
				_show_project(p)])
		elif p.wear >= 0.05:
			actions.append(["Ремонт", func() -> void:
				if colony.start_repair(p):
					_show_project(p)
				else:
					hud.log_event(colony.repair_error(p), "warning"), "primary"])
		# Геоскважина: куда пустить зонд; идущий — пауза и остановка.
		if p.kind == Project.Kind.PROBE:
			if colony.probing(p):
				if not p.paused:
					actions.push_front(["Пауза", func() -> void:
						colony.set_paused(p, true)
						_show_project(p)])
				actions.push_front(["Остановить", func() -> void:
					colony.stop_probe(p)
					_show_project(p), "danger"])
			else:
				for d: Vector2i in [Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT]:
					var label: String = UiIcon.DIRECTION_TIPS[d]
					actions.push_front([label, func() -> void:
						var err := colony.start_probe(p, d)
						if not err.is_empty():
							hud.log_event(err, "warning")
						_show_project(p)])
		# Бур: куда и сколько сверлить; сверлящий — пауза и остановка.
		if p.kind == Project.Kind.DRILL:
			if colony.drilling(p):
				if not p.paused:
					actions.push_front(["Пауза", func() -> void:
						colony.set_paused(p, true)
						_show_project(p)])
				actions.push_front(["Остановить", func() -> void:
					colony.stop_drill(p)
					_show_project(p), "danger"])
			else:
				# Куда и сколько сверлить — в мини-меню на карте (рамка хода видна).
				if p.order_len <= 0:
					p.order_len = _drill_len
				actions.push_front(["Сверлить", func() -> void: _drill_tool(p), "primary"])
		# Шахту, тоннель и лифт продлевают: продолжение копают и сливают с этой постройкой.
		var dirs := Colony.extend_dirs(p)
		if not dirs.is_empty() and not p.repairing:
			var ext := colony.extension_of(p)
			if ext != null:
				actions.append(["К продолжению", func() -> void: _select(null, ext)])
			else:
				# Куда и на сколько — в мини-меню на карте (рамка продолжения видна).
				if p.order_len <= 0:
					p.order_len = _extend_len
				actions.push_front(["Продлить", func() -> void: _extend_tool(p), "primary"])
		# Тоннелю и шахте можно сменить крепь, лифту и буру — материал (обычный или супер).
		if p.kind != Project.Kind.ROOM and Colony.changeable_material(p) and p.phase == Project.Phase.DONE and not p.repairing:
			var tmats := colony.materials_for(p.kind)
			if not tmats.has(p.material):
				tmats.push_front(p.material)
			if tmats.size() > 1:
				actions.append(["Изменить", func() -> void: _change_material_window(p, tmats)])
		if not colony.drilling(p):
			actions.append(["Снести", func() -> void:
				var err := colony.demolish_error(p)
				if not err.is_empty():
					hud.log_event(err, "warning")
					return
				colony.demolish(p)
				_select(null, null), "danger"])
	# Свет — во всей комнате сразу: включить, выключить или вернуть «сам».
	if colony.lightable(p) and colony.research.has("electricity"):
		if p.light != -1:
			actions.append(["Свет: сам", func() -> void:
				p.light = -1
				_show_project(p)])
		actions.append(["Выключить свет" if p.lit or p.light == 1 else "Включить свет", func() -> void:
			p.light = 0 if p.lit or p.light == 1 else 1
			colony.relight()
			_show_project(p)])
	var current := RoomType.current_purpose(p)
	var preview := {"v": maxi(current, 1)}
	if p.phase == Project.Phase.DONE and p.purpose == RoomType.SHIP:
		controls.append(_storage_control(p))
	if p.phase == Project.Phase.DONE and (p.purpose == RoomType.SHIP or p.purpose == RoomType.LAUNCHPAD):
		actions.append([("Скрыть места посадки" if _landing_on else "Места посадки"), func() -> void:
			_toggle_landing()
			_show_project(p)])
	if p.phase == Project.Phase.DONE and p.kind == Project.Kind.ROOM and p.purpose != RoomType.SHIP:
		if RoomType.is_store(p.purpose):
			controls.append(_storage_control(p))
		# Из чего мебель и лестницы: дерево, железо или супер-материал (камня и кирпича — нет).
		# Выбирают до обустройства: обустроенную комнату не переделывают.
		if p.purpose == RoomType.NONE:
			var fm := colony.available_materials().filter(func(m: String) -> bool: return RoomType.FURNISH.has(m))
			var cur_f := RoomType.furnish_material(p)
			if not fm.has(cur_f):
				fm.push_front(cur_f)
			if fm.size() > 1:
				controls.append({"label": "Мебель и лестницы", "value": maxi(0, fm.find(cur_f)), "min": 0, "max": fm.size() - 1,
					"options": fm.map(func(m: String) -> String: return Project.MATERIALS[m][0]),
					"changed": func(i: int) -> void:
						p.furnish_choice = fm[i]
						hud.refresh_panel(_project_spec(p, preview["v"]))})
		# Готовая комната: выбор назначения (только изученные).
		var purposes := []
		for t in range(1, RoomType.NAMES.size()):
			# Газовый генератор — в списке сразу за обычным.
			if t == RoomType.GAS_GEN:
				continue
			if colony.purpose_unlocked(t):
				purposes.append(t)
			if t == RoomType.GENERATOR and colony.research.has(RoomType.REQUIRES[RoomType.GAS_GEN]):
				purposes.append(RoomType.GAS_GEN)
			# Очаг — с каменными или (после обжига кирпича) кирпичными печами.
			if t == RoomType.HEARTH and colony.research.has(RoomType.REQUIRES[RoomType.HEARTH_BRICK]):
				purposes.append(RoomType.HEARTH_BRICK)
			# Газовый очаг — сразу (кирпичные печи с котлами) или котлами на готовый очаг.
			if t == RoomType.HEARTH and colony.research.has(RoomType.REQUIRES[RoomType.HEARTH_GAS]):
				purposes.append(RoomType.HEARTH_GAS)
		# Космодром: собрать ракету, запустить готовую.
		if p.purpose == RoomType.LAUNCHPAD:
			if not p.rocket.is_empty():
				actions.push_front(["Запустить", func() -> void: _launch_open(p), "primary"])
			else:
				if colony.research.has("nuclear_engine"):
					actions.push_front(["Ядерная ракета", func() -> void:
						var err := colony.start_rocket(p, "nuclear")
						if not err.is_empty():
							hud.log_event(err, "warning")
						_show_project(p), "primary"])
				actions.push_front(["Собрать ракету", func() -> void:
					var err := colony.start_rocket(p, "chem")
					if not err.is_empty():
						hud.log_event(err, "warning")
					_show_project(p), "primary"])
		# «Изменить» — одно окно с вкладками: назначение, стены, улучшения.
		var ups := _room_upgrades(p)
		actions.push_front(["Изменить", func() -> void: _change_window(p, purposes, 0), "", "dot" if not ups.is_empty() else ""])
	if colony.is_workplace(p):
		controls.push_front(_workers_list(p))
		actions.push_front(["Назначить", func() -> void: _project_at = hud.panel_scroll(); _pick_worker(p), "primary"])
	_info_target = ["project", p.id, preview["v"]]
	var spec := _project_spec(p, preview["v"])
	spec["actions"] = actions
	spec["controls"] = controls
	spec["controls_first"] = RoomType.is_store(p.purpose) and p.phase == Project.Phase.DONE
	_info_shape = _project_shape(p)
	hud.show_panel(spec)


const KIND_GLYPHS := {Project.Kind.TUNNEL: "tunnel", Project.Kind.MINE: "mine", Project.Kind.LIFT: "lift",
	Project.Kind.DRILL: "drill", Project.Kind.BRIDGE: "bridge", Project.Kind.PIER: "pier", Project.Kind.PROBE: "probe",
	Project.Kind.ROOM: "room"}


## Карточка стройки (копка, стройка, обустройство) — в стиле карточки комнаты: этап в шапке,
## превью, плитки хода работ, кто работает — справа.
func _site_view(p: Project) -> Dictionary:
	var target := p.equip_target if p.phase == Project.Phase.EQUIP else p.plan_purpose
	var pic: String = ROOM_PICS.get(target, "") if p.kind == Project.Kind.ROOM and target > 0 else ""
	var out := {"size": "%d×%d" % [p.rect.size.x, p.rect.size.y], "tex": "res://assets/furniture/%s.png" % pic if not pic.is_empty() else "",
		"glyph": KIND_GLYPHS.get(p.kind, "build"), "site": true, "context": p.kind != Project.Kind.ROOM,
		"conds_title": "Условия", "workers": [], "side_title": "Работают",
		"side_empty": "Сейчас никого: придут свободные строители (шахтёры — в шахту)."}
	var ph := p.phase_name()
	if p.paused:
		out["status"] = ["Пауза", "bad"]
	elif not p.blocked.is_empty():
		out["status"] = ["Стоит", "bad"]
	else:
		out["status"] = [ph.left(1).to_upper() + ph.substr(1), "warn"]
	if p.kind == Project.Kind.ROOM and target > 0:
		out["desc"] = "После постройки: %s — %s" % [RoomType.purpose_name(target), RoomType.purpose_hint(target)]
	var a := world_view.cell_to_local(p.rect.position)
	var b := world_view.cell_to_local(p.rect.end)
	out["preview"] = world_view.get_global_transform() * Rect2(a, b - a)
	# Кто здесь сейчас работает.
	for u in colony.units:
		if u.project_id != p.id or u.child:
			continue
		out["workers"].append({"name": u.name + ("  ♀" if u.sex == Unit.Sex.FEMALE else "  ♂"), "looks": _looks(u),
			"sub": colony.role_name(u), "state": Unit.TASK_NAMES[u.task].capitalize(),
			"working": u.state == Unit.State.WORK, "open": _opener(u, func() -> void: _show_project(p))})
	return out


## Карточка готовой шахты или тоннеля — как у комнаты: превью, плитки, крепь, описание.
func _passage_view(p: Project) -> Dictionary:
	var tunnel := p.kind == Project.Kind.TUNNEL
	var passage := tunnel or p.kind == Project.Kind.MINE
	var out := {"size": "%d×%d" % [p.rect.size.x, p.rect.size.y], "tex": "", "glyph": KIND_GLYPHS.get(p.kind, "build"),
		"material": Project.MATERIALS[p.material][0], "mat_key": p.material, "mat_label": "Крепь" if passage else "Материал",
		"context": true, "conds_title": "Условия"}
	var st := BuildInfo.super_text(p.kind, p.material, p.purpose)
	if Project.SUPER.has(p.material) and not st.is_empty():
		out["bonus"] = st
	out["desc"] = {Project.Kind.TUNNEL: "Вертикальный ход: по нему спускаются и поднимаются по лестнице, от него копают шахты вбок.",
		Project.Kind.MINE: "Горизонтальный ход высотой 3 м: в нём ставят комнаты, лифты и копают дальше.",
		Project.Kind.LIFT: "Кабина возит гавриков и грузы вверх и вниз по шахте лифта.",
		Project.Kind.DRILL: "Машина сама сверлит ход на энергии; добытое уносят гаврики или везёт лифт.",
		Project.Kind.PROBE: "Геоскважина: зонд открывает породу полосой, ничего не копая.",
		Project.Kind.BRIDGE: "Мост через воду: по нему ходят, с него ловят рыбу.",
		Project.Kind.PIER: "Пристань: с неё ловят рыбу."}.get(p.kind, "")
	if p.paused:
		out["status"] = ["Пауза", "bad"]
	elif p.repairing:
		out["status"] = ["Ремонт", "warn"]
	var a := world_view.cell_to_local(p.rect.position)
	var b := world_view.cell_to_local(p.rect.end)
	out["preview"] = world_view.get_global_transform() * Rect2(a, b - a)
	# Длина и глубина — плитками рядом с износом.
	var surf := world.gen.surface_y(p.rect.get_center().x)
	var top := p.rect.position.y - surf
	var tall := p.rect.size.y > p.rect.size.x
	var len_m := p.rect.size.y if tall else p.rect.size.x
	out["tiles"] = [["bridge", "Высота" if p.kind == Project.Kind.LIFT else "Длина", {"text": "%d м" % len_m, "value": -1.0}],
		["build", "Глубина", {"text": ("%d–%d м" % [maxi(0, top), maxi(0, top + p.rect.size.y)]) if tall else "%d м" % maxi(0, top), "value": -1.0}]]
	if p.kind == Project.Kind.DRILL or p.kind == Project.Kind.PROBE:
		out["tiles"] = [out["tiles"][1]]
	out["workers"] = []
	return out


## Улучшения комнаты (без смены назначения): [назначение, что даёт]. Сейчас — печи очага.
func _room_upgrades(p: Project) -> Array:
	var out := []
	if colony.is_hearth_upgrade(p, RoomType.HEARTH_BRICK) and colony.research.has(RoomType.REQUIRES[RoomType.HEARTH_BRICK]):
		out.append([RoomType.HEARTH_BRICK, "Дров в 1,5 раза меньше, греют в 1,5 раза дальше, служат вдвое дольше и топятся углём."])
	if colony.is_hearth_upgrade(p, RoomType.HEARTH_GAS) and colony.research.has(RoomType.REQUIRES[RoomType.HEARTH_GAS]):
		out.append([RoomType.HEARTH_GAS, "Котлы жгут метан от дегазации (1 метан — как 3 дерева) и греют на 1–2 м дальше. Метан кончился — топят углём и дровами."])
	return out


## Окно «Изменить» шахты, тоннеля, лифта, бура: материал (крепь).
func _change_material_window(p: Project, tmats: Array) -> void:
	var tunnel := p.kind == Project.Kind.TUNNEL or p.kind == Project.Kind.MINE
	var opts := []
	for m: String in tmats:
		var st := BuildInfo.super_text(p.kind, m, p.purpose) if Project.SUPER.has(m) else ""
		opts.append({"text": Project.MATERIALS[m][0] if m != "wood" or tunnel else "Обычный", "icon": m, "current": m == p.material,
			"sub": "супер: " + st if not st.is_empty() else "",
			"cost": [] if m == p.material else _cost_items(RoomType.material_cost(p, m)),
			"error": "" if m == p.material else colony.material_error(p, m)})
	hud.show_tabs("Изменить: " + p.title(), [{"name": "Крепь" if tunnel else "Материал", "options": opts,
		"hint": "Из чего крепь: прочнее — дольше служит и держит больше груза сверху. Пока меняют, по ходу ходить можно." if tunnel
			else "Из чего сделано: супер-материал усиливает постройку.",
		"on_pick": func(i: int) -> void:
			var m: String = tmats[i]
			if m == p.material:
				return
			var err := colony.material_error(p, m)
			if not err.is_empty():
				hud.log_event(err, "warning")
			elif colony.change_material(p, m):
				_show_project(p)}], 0)


## Окно «Изменить» комнату: вкладки «Назначение», «Стены», «Улучшения».
func _change_window(p: Project, purposes: Array, start: int) -> void:
	var tabs := []
	var cur := RoomType.current_purpose(p)
	# Назначение. Улучшения очага — на своей вкладке, здесь их не повторяем.
	var ups := _room_upgrades(p)
	var up_ids := ups.map(func(u: Array) -> int: return u[0])
	var pl := purposes.filter(func(t: int) -> bool: return not up_ids.has(t))
	var popts := []
	for t: int in pl:
		popts.append({"text": RoomType.purpose_name(t), "current": t == cur,
			"tex": "res://assets/furniture/%s.png" % ROOM_PICS[t] if ROOM_PICS.has(t) else "",
			"cost": [] if t == cur else _cost_items(RoomType.equip_cost(t, p))})
	tabs.append({"name": "Назначение", "options": popts,
		"hint": "Что будет в комнате. Новую мебель ставят строители из материалов на складе; работники и вещи остаются.",
		"on_pick": func(i: int) -> void:
			if pl[i] != cur and colony.set_purpose(p, pl[i]):
				_show_project(p)})
	# Стены: материал (супер-материал — только подходящий назначению).
	var mats := colony.available_materials().filter(func(m: String) -> bool:
		return not Project.SUPER.has(m) or RoomType.SUPER_MAT.get(p.purpose, "") == m)
	if mats.size() > 1:
		var mopts := []
		for m: String in mats:
			var st := BuildInfo.super_text(p.kind, m, p.purpose) if Project.SUPER.has(m) else ""
			mopts.append({"text": Project.MATERIALS[m][0], "icon": m, "current": m == p.material,
				"sub": "супер: " + st if not st.is_empty() else "",
				"cost": [] if m == p.material else _cost_items(RoomType.material_cost(p, m)),
				"error": "" if m == p.material else colony.material_error(p, m)})
		tabs.append({"name": "Стены", "options": mopts,
			"hint": "Из чего стены: прочнее — дольше служат и держат больше груза сверху. Супер-материал, подходящий назначению, усиливает комнату. Пока перестраивают, комната не работает.",
			"on_pick": func(i: int) -> void:
				var m: String = mats[i]
				if m == p.material:
					return
				var err := colony.material_error(p, m)
				if not err.is_empty():
					hud.log_event(err, "warning")
				elif colony.change_material(p, m):
					_show_project(p)})
	# Улучшения.
	if not ups.is_empty():
		var uopts := []
		for u: Array in ups:
			uopts.append({"text": RoomType.purpose_name(u[0]), "desc": u[1],
				"tex": "res://assets/furniture/%s.png" % ROOM_PICS[u[0]] if ROOM_PICS.has(u[0]) else "",
				"cost": _cost_items(RoomType.equip_cost(u[0], p))})
		tabs.append({"name": "Улучшения", "options": uopts, "wide": true,
			"hint": "Комната остаётся той же, но работает лучше.",
			"on_pick": func(i: int) -> void:
				if colony.set_purpose(p, ups[i][0]):
					_show_project(p)})
	hud.show_tabs("Изменить: " + RoomType.purpose_name(p.purpose), tabs, start)


## От чего зависят кнопки карточки постройки. Раз в секунду карточка обновляет только текст;
## поменялось это (бур досверлил — вместо «Остановить» выбор, куда сверлить; стройка
## закончилась, ремонт начался) — карточку строим заново.
var _info_shape := []


func _project_shape(p: Project) -> Array:
	return [p.id, p.phase, p.paused, p.repairing, p.purpose, p.priority, p.material,
		colony.drilling(p), colony.probing(p)]


## Родословная гаврика: сам, родители, бабушки и дедушки (depth = 2) или все предки.
## У каждого — портрет (цвет, мутации видно), цвет словами и мутации.


func _show_lineage(key: String, depth: int, back: Callable) -> void:
	_info_target = []
	colony.ensure_lineage()
	var rec: Dictionary = colony.lineage.get(key, {})
	if rec.is_empty():
		hud.log_event("Родословная не записана", "warning")
		return
	# Всегда вся родословная; открывается на самом гаврике, родителях и бабушках с дедушками —
	# дальше листают вверх или уменьшают масштаб.
	depth = LINEAGE_MAX
	var again := func() -> void: _show_lineage(key, depth, back)
	# По поколениям: в поколении g — 2^g мест (мама ребёнка i — место 2i, папа — 2i+1).
	var nodes := [_lineage_node(key, [], 0, 0, again)]
	var level := {0: key}
	var chains := {0: []}
	var g := 0
	var more := false
	while true:
		var next := {}
		var next_chains := {}
		for i in level:
			var r: Dictionary = colony.lineage.get(level[i], {})
			for side in ["m", "f"]:
				var pk := str(r.get(side, ""))
				if pk.is_empty() or not colony.lineage.has(pk):
					continue
				var j: int = i * 2 + (0 if side == "m" else 1)
				next[j] = pk
				next_chains[j] = (chains[i] as Array) + [side]
		if next.is_empty():
			break
		if g >= depth:
			more = true
			break
		g += 1
		for j in next:
			nodes.append(_lineage_node(next[j], next_chains[j], g, j, again))
		level = next
		chains = next_chains
	var actions := [["Назад", back]]
	var sub := "поколение %d · " % int(rec.get("gen", 1))
	if g == 0:
		sub += "предки неизвестны — основатель или прилетел без записи"
	else:
		sub += "предков: %d поколений%s · листайте вверх или «−» · нажмите на предка — его родословная" % [g, " (показано %d)" % LINEAGE_MAX if more else ""]
	hud.show_family_tree({"title": "Родословная: " + str(rec.get("n", "")), "subtitle": sub, "nodes": nodes, "actions": actions})


## Полная родословная — не глубже стольких поколений (дальше карточек слишком много).
const LINEAGE_MAX := 7


## Карточка предка для дерева: портрет, цвет, мутации, кем приходится, жив ли.
func _lineage_node(key: String, chain: Array, g: int, i: int, again: Callable) -> Dictionary:
	var r: Dictionary = colony.lineage.get(key, {})
	var gs: Dictionary = r.get("g", {})
	var gen := Genetics.from_save(gs) if not gs.is_empty() else {}
	var fem := int(r.get("s", 0)) == Unit.Sex.FEMALE
	var live := colony.unit_by_uid(key)
	var n := {"g": g, "i": i, "name": "%s · %s" % [str(r.get("n", "?")), "жен." if fem else "муж."]}
	var lines: PackedStringArray = []
	if not chain.is_empty():
		lines.append(_relation(chain, int(r.get("s", 0))))
	if gen.is_empty():
		lines.append("цвет и мутации не записаны")
	else:
		n["color"] = Genetics.color_of(gen)
		if Genetics.is_super(gen):
			lines.append("СУПЕР-ГАВРИК")
		var muts: PackedStringArray = []
		for m in Genetics.visible_mutations(gen):
			if not Genetics.COSMETIC.has(m):
				muts.append(Genetics.MUTATION_NAMES.get(m, m))
		lines.append(("мутации: " + ", ".join(muts)) if not muts.is_empty() else "без мутаций")
		var looks := Genetics.looks(gen)
		looks["mutant"] = Genetics.rarity(gen) if Genetics.is_mutant(gen) else -1
		looks["sex_badge"] = true
		if bool(r.get("irr", false)):
			looks["irradiated"] = true
		n["looks"] = looks
	# Живых не подписываем; умерший — «умер» и значок гроба.
	if live == null and bool(r.get("d", false)):
		var why := str(r.get("why", ""))
		var died := "умерла" if fem else "умер"
		if why == "от старости":
			died += " от старости"
		elif not why.is_empty():
			died += ": " + why
		if r.has("age"):
			died += " (%s)" % str(r["age"])
		lines.append(died)
		n["dead"] = true
	elif live == null:
		lines.append("на другой планете")
	n["lines"] = lines
	if g > 0:
		n["pick"] = func() -> void: _show_lineage(key, 2, again)
	return n


## Кем приходится: chain — путь от гаврика к предку («m» — через маму, «f» — через папу).
## «мама», «бабушка (по папе)», «прабабушка (мама мамы папы)».
func _relation(chain: Array, sex: int) -> String:
	var n := chain.size()
	if n == 1:
		return "мама" if chain[0] == "m" else "папа"
	var base := "бабушка" if sex == Unit.Sex.FEMALE else "дедушка"
	if n == 2:
		return "%s (по %s)" % [base, "маме" if chain[0] == "m" else "папе"]
	var words: PackedStringArray = ["мама" if chain[n - 1] == "m" else "папа"]
	for i in range(n - 2, -1, -1):
		words.append("мамы" if chain[i] == "m" else "папы")
	return "%s%s (%s)" % ["пра".repeat(n - 2), base, " ".join(words)]


## Имя с полом: «Анна ♀» — чтобы сразу видеть, кого с кем сводить.
func _name_sex(u: Unit) -> String:
	return "%s · %s" % [u.name, "жен." if u.sex == Unit.Sex.FEMALE else "муж."]


## Семейное положение: пара или без пары (дети, беременность).
func _family_text(u: Unit) -> String:
	var mut := "мутант · " if Genetics.is_mutant(u.genome) else ""
	if u.child:
		return mut + "ребёнок"
	var partner := colony.unit_by_id(u.partner_id) if u.partner_id != 0 else null
	var away := colony.partner_away(u)
	var out := ("пара: " + partner.name) if partner != null \
		else ("пара: %s (на планете %s)" % [u.partner_name, Planet.planet_name(away)]) if not away.is_empty() \
		else ("без пары" if not u.is_elder() else "без пары (пожилой)")
	if u.pregnancy >= 0.0:
		out += ", ждёт ребёнка"
	return mut + out


## Нужные для работы характеристики гаврика: «сила 130% + выносливость 90%».
func _fit_text(u: Unit, task: int) -> String:
	var st: Array = Colony.JOB_STATS.get(task, [])
	if st.is_empty():
		return ""
	return "%s %d%% + %s %d%%" % [Genetics.STAT_NAMES[st[0]].to_lower(), roundi(u.stat(st[0]) * 100),
		Genetics.STAT_NAMES[st[1]].to_lower(), roundi(u.stat(st[1]) * 100)]


## Насколько быстро гаврик работает в роли (×1 — обычный новичок): шахтёр — порода и руда в
## глубине, строитель — стройка и копка, подсобный — как раньше, характеристики.
func _rates_text(u: Unit, prof: int, task: int) -> String:
	var r := colony.role_rates(u)
	match prof:
		Unit.Prof.MINER:
			var t := "копает ×%s" % _x(r["rock"])
			if absf(r["ore"] - r["rock"]) > 0.05:
				t += ", руда в глубине ×%s" % _x(r["ore"])
			return t
		Unit.Prof.BUILDER:
			return "строит ×%s, копает ×%s" % [_x(r["build"]), _x(r["rock"])]
	return _fit_text(u, task)


static func _x(v: float) -> String:
	return ("%.1f" % v).replace(".", ",")


func _calling_text(u: Unit, task: int) -> String:
	match colony.calling_of(u, task):
		1:
			return " · по призванию"
		-1:
			return " · не по душе"
	return ""


func _current_job_text(u: Unit) -> String:
	var place := colony.project_by_id(u.workplace)
	var activity: Project
	if u.task in [Unit.Task.DIG, Unit.Task.SUPPORT, Unit.Task.BUILD, Unit.Task.EQUIP, Unit.Task.REPAIR]:
		activity = colony.project_by_id(u.project_id)
	if place != null:
		var c := place.rect.get_center()
		var assignment := "%s · x %d, отметка %d м" % [colony.workplace_name(place), c.x, -c.y]
		if activity != null and activity != place:
			return "Сейчас на стройке: %s · место работы: %s" % [activity.title(), assignment]
		return "Место работы: " + assignment
	if activity != null:
		return "Сейчас на стройке: %s · %s" % [activity.title(), colony.role_name(u).to_lower()]
	if colony.is_free(u):
		return "Место работы: не назначено"
	return "Роль: " + colony.role_name(u).to_lower()


## «сила, выносливость (вполовину)».
func _job_stats_text(task: int) -> String:
	var st: Array = Colony.JOB_STATS.get(task, [])
	if st.is_empty():
		return ""
	return "%s, %s (вполовину)" % [Genetics.STAT_NAMES[st[0]].to_lower(), Genetics.STAT_NAMES[st[1]].to_lower()]


## Кто работает в комнате (назначенные игроком).
func _workers_list(p: Project) -> Dictionary:
	var items := []
	for u in colony.assigned_to(p):
		items.append({"looks": _looks(u), "open": _opener(u, func() -> void: _show_project(p)), "name": _name_sex(u),
			"info": _family_text(u) + " · подходит на %d%%%s · %s" % [roundi(colony.suitability(u, p) * 100), _calling_text(u, colony.work_task(p)), Unit.TASK_NAMES[u.task]],
			"button": "Снять", "style": "danger", "pick": func() -> void:
				colony.unassign_work(u)
				_show_project(p)})
	for u in colony.pending_to(p):
		items.append({"looks": _looks(u), "open": _opener(u, func() -> void: _show_project(p)), "name": _name_sex(u),
			"info": "придёт, когда доделает: " + Unit.TASK_NAMES[u.task].to_lower(),
			"button": "Отменить", "style": "danger", "pick": func() -> void:
				colony.cancel_pending(u)
				_show_project(p)})
	return {"type": "people", "label": "Работники %d/%d — работают только назначенные:" % [
		items.size(), colony.work_slots(p)], "items": items, "empty": "Никто не назначен."}


## Кого поставить в комнату: взрослые, лучшие для этой работы — сверху.
func _pick_worker(p: Project) -> void:
	# Список выбора не обновляем каждую секунду — иначе его перезапишет карточка.
	_info_target = []
	var items := []
	var cands := colony.units.filter(func(u: Unit) -> bool: return not u.child and u.workplace != p.id)
	# Сначала свободные, занятые (на работе, строители, шахтёры, подсобные) — ниже, с пометкой.
	cands.sort_custom(func(a: Unit, b: Unit) -> bool:
		if colony.is_free(a) != colony.is_free(b):
			return colony.is_free(a)
		return colony.suitability(a, p) > colony.suitability(b, p))
	var task := colony.work_task(p)
	cands = cands.filter(func(u: Unit) -> bool: return _pick_pass(u, task))
	for u: Unit in cands:
		var info := "Подходит на %d%% · %s · навык %d%s" % [roundi(colony.suitability(u, p) * 100),
			_fit_text(u, task), u.level(colony.work_skill(p)), _calling_text(u, task)]
		var busy := not colony.is_free(u)
		items.append({"looks": _looks(u), "open": _opener(u, func() -> void: _pick_worker(p)), "name": _name_sex(u),
			"info": "%s\n%s\n%s" % [info, _current_job_text(u), _family_text(u)],
			"button": "Забрать" if busy else "Назначить", "style": "danger" if busy else "",
			"pick": func() -> void:
				var err := colony.assign_work(u, p, _finish_first)
				if not err.is_empty():
					hud.log_event(err, "warning")
				# Остаёмся в том же списке и на том же месте — можно назначить следующего.
				_pick_worker(p)})
	hud.show_panel({"title": "Назначить: " + colony.workplace_name(p),
		"subtitle": "мест %d/%d · важно: %s" % [colony.assigned_to(p).size(), colony.work_slots(p), _job_stats_text(task)],
		"controls": [_pick_filter_control(func() -> void: _pick_worker(p)), _finish_control(func() -> void: _pick_worker(p)),
			{"type": "people", "label": "Лучшие для этой работы — сверху. Кто работает вместе или по соседству, быстрее становится парой:", "items": items,
			"empty": "Никто не подходит под фильтр." if _pick_filters.values().has(true) else "Все взрослые уже здесь."}],
		"actions": [["Назад", func() -> void:
			_show_project(p)
			hud.set_panel_scroll(_project_at)]]})


## Выбор гаврика поверх карточки комнаты: карточка остаётся открытой и обновляется.
func _pick_worker_over(p: Project) -> void:
	var cands := colony.units.filter(func(u: Unit) -> bool: return not u.child and u.workplace != p.id)
	cands.sort_custom(func(a: Unit, b: Unit) -> bool:
		if colony.is_free(a) != colony.is_free(b):
			return colony.is_free(a)
		return colony.suitability(a, p) > colony.suitability(b, p))
	var task := colony.work_task(p)
	cands = cands.filter(func(u: Unit) -> bool: return _pick_pass(u, task))
	var items := []
	for u: Unit in cands:
		var info := "Подходит на %d%% · %s · навык %d%s" % [roundi(colony.suitability(u, p) * 100),
			_fit_text(u, task), u.level(colony.work_skill(p)), _calling_text(u, task)]
		var busy := not colony.is_free(u)
		items.append({"looks": _looks(u), "name": _name_sex(u),
			"info": "%s\n%s\n%s" % [info, _current_job_text(u), _family_text(u)],
			"button": "Забрать" if busy else "Назначить", "style": "danger" if busy else "",
			"pick": func() -> void:
				var err := colony.assign_work(u, p, _finish_first)
				if not err.is_empty():
					hud.log_event(err, "warning")
				_show_project(p)
				# Мест не осталось — окно закрываем, иначе остаёмся: можно назначить следующего.
				if colony.assigned_to(p).size() >= colony.work_slots(p):
					hud.close_choice()
				else:
					_pick_worker_over(p)})
	hud.show_people_pick({"title": "Назначить: " + colony.workplace_name(p),
		"subtitle": "мест %d/%d · важно: %s" % [colony.assigned_to(p).size(), colony.work_slots(p), _job_stats_text(task)],
		"checks": [["single", "без пары", _pick_filters["single"]], ["calling", "по призванию", _pick_filters["calling"]],
			["mutant", "мутанты", _pick_filters["mutant"]], ["finish", "занятый сначала доделает своё", _finish_first]],
		"toggled": func(k: String, on: bool) -> void:
			if k == "finish":
				_finish_first = on
			else:
				_pick_filters[k] = on
			_pick_worker_over(p),
		"items": items,
		"empty": "Никто не подходит под фильтр." if _pick_filters.values().has(true) else "Все взрослые уже здесь."})


## Где была прокручена карточка места работы перед списком «Назначить» — туда и вернуться.
var _project_at := 0


## «· потом: ферма» — куда гаврик пойдёт, доделав своё.
func _pending_text(u: Unit) -> String:
	if u.next_workplace != 0:
		return " · потом: " + colony.workplace_name(colony.project_by_id(u.next_workplace)).to_lower()
	if u.next_prof >= 0:
		return " · потом: " + Unit.PROF_NAMES[u.next_prof].to_lower()
	return ""


## Занятый гаврик: сразу на новое место или сначала доделает текущее дело.
func _finish_control(refresh: Callable) -> Dictionary:
	return {"type": "checks", "label": "Если гаврик занят:", "items": [
		["finish", "сначала доделает своё (докопает, донесёт)", _finish_first]],
		"toggled": func(_k: String, on: bool) -> void:
			_finish_first = on
			refresh.call()}


## Переключатели фильтров над списком выбора гавриков (по умолчанию выключены).
func _pick_filter_control(refresh: Callable) -> Dictionary:
	return {"type": "checks", "label": "Показать только:", "items": [
		["single", "без пары", _pick_filters["single"]], ["calling", "по призванию", _pick_filters["calling"]],
		["mutant", "мутанты", _pick_filters["mutant"]]],
		"toggled": func(k: String, on: bool) -> void:
			_pick_filters[k] = on
			refresh.call()}


## Проходит ли гаврик включённые фильтры (для работы task).
func _pick_pass(u: Unit, task: int) -> bool:
	if _pick_filters["single"] and (u.partner_id != 0 or not u.pair_token.is_empty()):
		return false
	if _pick_filters["mutant"] and not Genetics.is_mutant(u.genome):
		return false
	if _pick_filters["calling"] and colony.calling_of(u, task) != 1:
		return false
	return true


## Нормы запаса склада: сколько держать каждого ресурса.
## Склад и амбар: что хранить (галочки), сколько держать (предел) и до скольки добывать.
func _storage_control(p: Project) -> Dictionary:
	# Трюм корабля — тоже склад: туда носят всё (и топливо в баки), работников у него нет.
	var ship := p.purpose == RoomType.SHIP
	var keys: Array = []
	for k in Colony.GATHER_SOURCES:
		if RoomType.same_kind(p, k):
			keys.append(k)
	var known: Array = colony.known_resources.keys()
	known.sort()
	for k in known:
		if not keys.has(k) and not RoomType.BULK.has(k) and (ship or not RoomType.PIPED.has(k)) and RoomType.same_kind(p, k):
			keys.append(k)
	# Что уже лежит — всегда в списке (даже если ресурс ещё не «найден» на этой планете).
	for k in p.held:
		if not keys.has(k) and int(p.held[k]) > 0:
			keys.append(k)
	var cap0 := RoomType.ship_hold(p.ship_engine) if ship else RoomType.CAPACITY_PER_CELL * RoomType.usable_width(p)
	if not ship and colony.research.has("shelving"):
		cap0 = roundi(cap0 * 1.5)
	var items := []
	for k in keys:
		var on := RoomType.stores(p, k)
		# Вместимость без галочки не считается — берём, какой она будет с галочкой.
		var cap := cap0
		items.append({"key": k, "on": on, "held": colony.held_in(p, k), "cap": cap,
			"limit": mini(cap, int(p.limits.get(k, cap))),
			"target": int(p.targets.get(k, 0)) if Colony.GATHER_SOURCES.has(k) and not ship else -1})
	var total := 0
	for k in p.held:
		total += int(p.held[k])
	var head := "Трюм: по %s каждого ресурса (нефть, дизель и метан — в баки). Сейчас лежит всего %s.\nГалочка — складывать ли сюда этот ресурс, ниже — сколько держать:" % [
		Fmt.int_spaced(cap0), Fmt.int_spaced(total)] if ship else \
		"Вместимость: по %s каждого %s. Сейчас лежит всего %s.\nГалочка — хранить ли здесь этот ресурс:" % [
		Fmt.int_spaced(cap0), "вида еды" if p.purpose == RoomType.GRANARY else "ресурса", Fmt.int_spaced(total)]
	return {"type": "store", "label": head,
		"items": items,
		"toggled": func(key: String, on: bool) -> void:
			colony.set_store_on(p, key, on)
			_show_project(p),
		"limit": func(key: String, v: int) -> void:
			colony.set_store_limit(p, key, v),
		"target": func(key: String, v: int) -> void:
			p.targets[key] = mini(v, colony.room_limit(p, key))
			colony.wake_idle()}


## Кузница: что плавит сейчас и нормы — сколько держать каждого металла (как на складе).
func _forge_rows(p: Project, rows: Array) -> void:
	var key := colony.forge_pick(p)
	rows.append({"type": "text", "text": "Из любой руды — 2 единицы металла. Плавит то, чего меньше всего до нормы и для чего есть руда. Нормы — ниже. Сейчас: %s." % (
		Mat.resource_name(key).to_lower() if not key.is_empty() else "ничего")})
	if key.is_empty():
		rows.append({"type": "warning", "text": colony.forge_idle_text(p)})


## Нормы кузницы — по ступеньке на каждый металл.
func _forge_controls(p: Project) -> Array:
	var controls := []
	for k in RoomType.FORGE_RECIPES:
		var src: String = RoomType.FORGE_RECIPES[k][0].keys()[0]
		controls.append({"label": "%s: есть %d, руды %d" % [Mat.resource_name(k), colony._have_any(k),
				colony._have_any(src) if src.ends_with("_ore") else colony._have_any("iron")],
			"value": int(p.targets.get(k, 0)), "min": 0, "max": 500, "step": 10,
			"changed": func(v: int) -> void:
				p.targets[k] = v
				p.forge_at = -INF
				colony.wake_idle()})
	return controls


func _workers_stepper(value: int, changed: Callable) -> Dictionary:
	return {"label": "Рабочих", "value": value, "min": 1, "max": maxi(1, colony.adults()), "changed": changed}


static func _progress(label: String, v: float, text := "", col := Color(0.45, 0.82, 0.4)) -> Dictionary:
	return {"type": "progress", "label": label, "value": v, "text": text if not text.is_empty() else "%d%%" % roundi(v * 100.0), "color": col}


## Цвет износа: зелёный → оранжевый → красный.
static func _wear_color(w: float) -> Color:
	if w >= Colony.WEAR_WARN[1]:
		return Color(0.9, 0.28, 0.24)
	if w >= Colony.WEAR_WARN[0]:
		return Color(0.95, 0.62, 0.2)
	return Color(0.5, 0.75, 0.45)


func _project_spec(p: Project, preview_purpose := -1) -> Dictionary:
	var rows := []
	var blocked_passage := colony.has_blockage(p)
	if blocked_passage:
		rows.append({"type": "warning", "text": "Завал: %d м³ обломков перекрыли проход — дальше гаврики не пройдут. «Разобрать завал» — его раскопают %s, укрепление останется." % [
			colony.remaining_dig(p).size(), "шахтёры" if p.kind == Project.Kind.MINE else "строители"]})
	var sub := "на паузе" if p.paused else p.phase_name()
	var accent := Hud.ACCENT
	match p.phase:
		Project.Phase.DIG:
			var left := colony.remaining_dig(p).size()
			rows.append(_progress("Копка", 1.0 - float(left) / p.area(), "осталось %d клеток" % left))
			if not p.needs_support.is_empty():
				rows.append(_progress("Укрепление", float(p.supported.size()) / p.needs_support.size(),
					"%d из %d срезов" % [p.supported.size(), p.needs_support.size()], Color(0.75, 0.55, 0.3)))
			var clear := colony.uncleared(p).size()
			if clear > 0:
				rows.append({"type": "text", "text": "Сначала убрать с места стройки: %d (деревья, кусты, валуны)" % clear})
		Project.Phase.BUILD:
			rows.append(_progress("Строительство", p.build_done / p.build_work() if p.paid else 0.0))
		Project.Phase.EQUIP:
			var w := RoomType.job_work(p)
			var what: String = "Сборка ракеты" if not p.equip_rocket.is_empty() else "Лестница" if p.equip_ladder else (Colony.material_job_name(p) + " — " + Project.MATERIALS[p.equip_material][0].to_lower()
				if not p.equip_material.is_empty() else "Обустройство")
			rows.append(_progress(what, p.equip_done / w if p.equip_paid else 0.0))
	if p.repairing:
		rows.append(_progress("Ремонт", p.repair_done / maxf(1.0, p.repair_work) if p.repair_paid else 0.0))
	var supply := colony.supply_status(p)
	if not supply.is_empty():
		rows.append({"type": "resources", "label": "Материалы", "items": supply})
	if p.plan_purpose > 0 and p.phase != Project.Phase.DONE:
		rows.append({"type": "text", "text": "После постройки сразу обустроят: %s" % RoomType.purpose_name(p.plan_purpose)})
	if Project.SUPER.has(p.material):
		var st := BuildInfo.super_text(p.kind, p.material, p.purpose)
		if not st.is_empty():
			rows.append({"type": "text", "text": "%s — супер-постройка: %s" % [Project.MATERIALS[p.material][0], st], "super": true})
		elif p.kind == Project.Kind.ROOM:
			var need: String = RoomType.SUPER_MAT.get(p.purpose, "")
			rows.append({"type": "text", "text": "%s подходит для: %s.%s" % [Project.MATERIALS[p.material][0], BuildInfo.super_purposes(p.material),
				(" Для «%s» нужно %s." % [RoomType.purpose_name(p.purpose), Project.MATERIALS[need][0].to_lower()]) if not need.is_empty() else ""]})
	var wall: String = _wall_choice.get(p.id, p.material)
	if p.phase == Project.Phase.DONE and wall != p.material:
		var wc := RoomType.material_cost(p, wall)
		var witems := []
		for k in wc:
			witems.append([k, colony.inventory.get(k, 0), wc[k], colony.inventory.get(k, 0) >= wc[k]])
		var wname: String = Project.MATERIALS[wall][0].to_lower() if wall != "wood" or p.kind == Project.Kind.ROOM or p.kind == Project.Kind.TUNNEL or p.kind == Project.Kind.MINE else "обычный"
		rows.append({"type": "resources", "label": "%s — %s (%d с работы; на время работ %s не работает):" % [
			Colony.material_job_name(p), wname, roundi(RoomType.material_work(p, wall)),
			"комната" if p.kind == Project.Kind.ROOM else "постройка"], "items": witems})
		if wc.is_empty():
			rows[-1] = {"type": "text", "text": "%s — %s: материалов не нужно, %d с работы." % [Colony.material_job_name(p), wname, roundi(RoomType.material_work(p, wall))]}
		var werr := colony.material_error(p, wall)
		if not werr.is_empty():
			rows.append({"type": "warning", "text": werr})
	var chips := []
	if p.phase != Project.Phase.DONE or p.repairing:
		chips.append(["people", "рабочие %d/%d" % [colony.workers_on(p), p.workers]])
	if p.priority:
		chips.append(["", "приоритет: %s идут сюда первыми" % ("шахтёры" if p.kind == Project.Kind.MINE else "строители"), Color(1.0, 0.8, 0.4)])
	match p.kind:
		Project.Kind.ROOM:
			chips.append(["", "стены: " + p.material_name().to_lower()])
		Project.Kind.TUNNEL:
			chips.append(["", "потоков: %d" % Colony.tunnel_lanes(p.rect)])
			if p.phase == Project.Phase.DIG:
				var tdone := colony.mine_meters_done(p)
				var unit := "по 2 м" if p.vertical() else "м"
				rows.append(_progress("Готово", float(tdone) / maxf(1.0, p.slice_count()), "%d из %d (%s)" % [tdone, p.slice_count(), unit]))
				rows.append({"type": "text", "text": "Тоннель строится по метру: выкопан и закреплён — готов. «Остановить» — готовая часть остаётся тоннелем."})
		Project.Kind.BRIDGE when p.phase == Project.Phase.BUILD:
			var bdone := colony.bridge_meters_done(p)
			rows.append(_progress("Готово", float(bdone) / p.rect.size.x, "%d из %d м" % [bdone, p.rect.size.x]))
			rows.append({"type": "text", "text": "Мост строят по метру от берега. «Остановить» — построенная часть остаётся пристанью, дерево за остальное возвращается."})
		Project.Kind.PROBE:
			var lv := colony.probe_level()
			if colony.probing(p):
				var all: int = p.probe_done + p.drill_left
				rows.append(_progress("Зонд", float(p.probe_done) / maxf(1.0, all), "%d из %d м" % [p.probe_done, all], Color(0.6, 0.7, 0.8)))
			if not lv.is_empty():
				chips.append(["", "зонд до %d м" % lv[0]])
				chips.append(["", "полоса обзора %d м" % (int(lv[1]) * 2)])
			if p.phase == Project.Phase.DONE:
				chips.append(["power", "энергия: %s" % ("есть" if colony.powered() else "нет — зонд стоит")])
				rows.append({"type": "text", "text": "Зонд из середины скважины уходит вниз, вверх, влево или вправо и открывает породу полосой — ничего не копая: видно, есть ли там руда, вода, газ или магма. Длина и ширина полосы растут с «Геоскважиной II» и «III». Идёт со скоростью алмазного бура, на энергии. Что нашёл — в журнале."})
			else:
				rows.append({"type": "text", "text": "Место под скважину выкапывают, потом собирают вышку. Готовой скважиной командуют из её карточки: куда пустить зонд."})
		Project.Kind.DRILL:
			if p.link_id != 0:
				var lift := colony.drill_lift_of(p)
				var stores := colony.lift_stores(lift, 0) if lift != null and lift.phase == Project.Phase.DONE else []
				var dw: String = DL_DIR_NAMES[DL_DIRS.find(p.drill_lift_dir())]
				var far_end := 1 if p.drill_lift_dir() == Vector2i.UP or p.drill_lift_dir() == Vector2i.LEFT else 0
				stores = colony.lift_stores(lift, far_end) if lift != null and lift.phase == Project.Phase.DONE else []
				rows.append({"type": "text", "text": "Бур-лифт: бурит только %s (так поставлен), шахта грузового лифта растёт следом, и всё добытое кабина сама везёт к дальнему концу. %s" % [dw.substr(2),
					"Выгружает на склад: %s." % stores[0].title() if not stores.is_empty() else "Склада у дальнего конца лифта нет — добытое ляжет у лифта, гаврики разнесут. Поставьте склад вплотную к концу лифта."]})
			if colony.drilling(p):
				var went := absi(p.rect.position.x - p.bore_from.position.x) + absi(p.rect.position.y - p.bore_from.position.y)
				var all := went + p.drill_left
				rows.append(_progress("Пройдено", float(went) / maxf(1.0, all), "%d из %d м" % [went, all], Color(0.6, 0.7, 0.8)))
			if p.link_id != 0:
				var lift := colony.drill_lift_of(p)
				if lift != null and lift.phase == Project.Phase.DONE:
					chips.append(["", "лифт %d м" % maxi(lift.rect.size.x, lift.rect.size.y)])
					chips.append(["", "в кабине %d из %d" % [colony._load_total(lift.lift_load), Colony.CARGO_CAP]])
					var riders := colony.units.filter(func(o: Unit) -> bool: return o.lift_id == lift.id and o.riding).size()
					chips.append(["people", "людей %d из %d" % [riders, colony.lift_cap(lift)]])
			if colony.drilling(p):
				rows.append({"type": "text", "text": ("Бур идёт, шахта лифта растёт следом, добытое кабина сама везёт к дальнему концу. " if p.link_id != 0 else "Бур едет и сверлит ход 3 м шириной втрое быстрее гаврика. Породу уносят гаврики. ") + "«Остановить» — пройденное остаётся ходом, бур стоит, где остановился."})
			if p.phase == Project.Phase.DONE and not colony.drilling(p):
				var diesel := colony.research.has("combustion")
				chips.append(["power", "энергия: %s" % ("есть" if colony.powered() else ("нет — на дизеле" if diesel else "нет — бур стоит"))])
				chips.append(["", "скорость ×%.1f от гаврика" % colony.drill_speed(true)])
				if p.link_id != 0:
					rows.append({"type": "text", "text": "Выберите, на сколько метров бурить. Бур идёт сам, на энергии%s; обсадка — 1 железо на %d м со склада. Добытое кабина сама везёт к дальнему концу — гаврики его не носят. Перед газом, водой или магмой бур останавливается с тревогой. Вокруг бура видно породу на дальность геологоразведки." % [
						" или дизеле" if diesel else "", Colony.DRILL_CASING_M]})
				else:
					rows.append({"type": "text", "text": "Выберите, на сколько метров и куда сверлить. Бур сам едет и сверлит ход 3 м шириной втрое быстрее гаврика, на энергии%s. Обсадка хода — 1 железо на %d м, берётся со склада. Породу уносят гаврики. Перед газом, водой или магмой бур останавливается с тревогой. Ход вниз — тоннель, вбок — как шахта: можно ставить лифт и комнаты. «Остановить» — пройденное остаётся ходом." % [
						" или дизеле" if diesel else "", Colony.DRILL_CASING_M]})
			else:
				rows.append({"type": "text", "text": "Место под бур выкапывают, потом собирают машину. Готовым буром командуют из его карточки: куда и сколько сверлить."})
		Project.Kind.LIFT:
			chips.append(["", "по вертикали" if p.lift_vertical() else "по горизонтали"])
			if p.phase == Project.Phase.DONE:
				chips.append(["power", "энергия: %s" % ("есть" if colony.lift_powered(p) else "нет — кабина стоит")])
				chips.append(["", "скорость %.0f м/с (пешком %.0f)" % [colony.lift_speed(p), Colony.WALK_SPEED]])
			if p.cargo:
				var load := 0
				for k in p.lift_load:
					load += int(p.lift_load[k])
				chips.append(["", "в кабине %d из %d" % [load, Colony.CARGO_CAP]])
				var riders := colony.units.filter(func(o: Unit) -> bool: return o.lift_id == p.id and o.riding).size()
				chips.append(["people", "людей %d из %d" % [riders, colony.lift_cap(p)]])
				var names := ["верхнего" if p.lift_vertical() else "левого", "нижнего" if p.lift_vertical() else "правого"]
				for e in 2:
					var st := colony.lift_stores(p, e)
					rows.append({"type": "text", "text": "У %s конца: %s" % [names[e],
						("склад вплотную — разгрузка и погрузка сами" if not st.is_empty() else "склада нет — груз выгружается на площадку")]})
				rows.append({"type": "text", "text": "Возит грузы и людей (до %d человек — вдвое больше пассажирского; сначала людей, потом груз). Подсобные и работники складов несут добычу в лифт, если до него ближе, чем до склада; у склада вплотную к другому концу лифт разгружается сам. Материалы для строек у дальнего конца лифт сам берёт из склада у своего конца — со склада их туда руками не носят." % colony.lift_cap(p)})
			else:
				var riding := colony.units.filter(func(o: Unit) -> bool: return o.lift_id == p.id and o.riding).size()
				chips.append(["people", "в кабине %d из %d" % [riding, Colony.LIFT_CAP]])
				rows.append({"type": "text", "text": "Кабина на 6 человек ездит втрое быстрее пешехода и останавливается только там, где садятся и выходят; ждёт тех, кто уже идёт к ней. Без энергии стоит — по шахте лезут по аварийной лестнице."})
		Project.Kind.MINE:
			chips.append(["", "шахтёров %d" % colony.units.filter(func(o: Unit) -> bool: return o.workplace == 0 and o.profession == Unit.Prof.MINER).size()])
			if p.phase == Project.Phase.DONE:
				rows.append({"type": "text", "text": "Готовая шахта: здесь можно ставить комнаты на всю её высоту."})
			else:
				var done := colony.mine_meters_done(p)
				rows.append(_progress("Готово", float(done) / maxf(1.0, p.slice_count()), "%d из %d м" % [done, p.slice_count()]))
				rows.append({"type": "text", "text": "Шахта строится по метру: метр выкопан и закреплён — готов. «Остановить» — готовая часть остаётся шахтой. Шахтёры копают и ставят укрепление; дерево на укрепление носят работники складов (шахта у них в первую очередь) и подсобные, а если свободных подсобных нет — сами шахтёры. Добытое уносят склады и подсобные."})
		_:
			chips.append(["people", "рыбаков %d/%d" % [colony.workers_on(p), p.fish_slots()]])
			chips.append(["", "рыбы ~%d" % int(colony.fish_left(p))])
			if not colony.can_fish_from(p):
				rows.append({"type": "warning", "text": "Зима: озеро подо льдом — ловить можно только с пристани."})
			elif colony.is_winter():
				chips.append(["", "зимой улов вдвое медленнее"])
	if p.phase == Project.Phase.DONE and p.kind == Project.Kind.ROOM:
		chips.append(["", "внутри %+d °C" % roundi(colony.room_temp(p))])
		# Готовое у производства — в его ящиках (до 100), пока подсобные не унесут.
		if colony.is_producer(p):
			var held := colony.output_held(p)
			rows.append(_progress("Готовое в ящиках", float(held) / Colony.PRODUCE_CAP, "%d из %d%s" % [held, Colony.PRODUCE_CAP,
				" — работа стоит, унесите в амбар или на склад" if held >= Colony.PRODUCE_CAP else ""],
				Color(1.0, 0.5, 0.4) if held >= Colony.PRODUCE_CAP else Color(0.6, 0.8, 0.5)))
		var lying := {}
		for c: Vector2i in colony.drops:
			if p.rect.has_point(c):
				for k in colony.drops[c]:
					lying[k] = lying.get(k, 0) + int(colony.drops[c][k])
		if not lying.is_empty():
			var items := []
			for k in lying:
				items.append([k, lying[k], -1, true])
			rows.append({"type": "resources", "label": "В ящиках" if colony.is_producer(p) else "Лежит на полу", "items": items})
		if not p.stock.is_empty() and RoomType.RECIPES.has(p.purpose):
			var st := []
			for k in p.stock:
				st.append([k, p.stock[k], -1, true])
			rows.append({"type": "resources", "label": "Сырьё в мастерской", "items": st})
	if p.phase == Project.Phase.DONE or p.phase == Project.Phase.EQUIP:
		rows.append(_progress("Износ", p.wear, "%d%% · ещё ~%s" % [roundi(p.wear * 100.0), _years(colony.years_left(p))],
			_wear_color(p.wear)))
		if p.kind == Project.Kind.ROOM:
			var util := colony.loads.utilization(p)
			rows.append(_progress("Нагрузка", minf(util, 1.0), "%d т из %d т" % [roundi(colony.loads.load_on(p)),
				roundi(Loads.bearing(p))], _wear_color(util * 0.9)))
			if not colony.is_underground(p):
				var tower := colony.loads.tower_of(p.rect, p.material)
				chips.append(["", "ветер %d м/с" % roundi(colony.loads.wind(tower[0]))])
	if p.phase == Project.Phase.DONE and p.kind == Project.Kind.ROOM:
		match p.purpose:
			RoomType.HOME:
				var used := 0
				for u in colony.units:
					if u.bed_room == p.id:
						used += 1
				chips.append(["home", "кроватей %d, занято %d" % [RoomType.beds(p), used]])
				if colony.home_freezing(p):
					rows.append({"type": "warning", "text": "В доме мороз (%d °C) — жильцы мёрзнут во сне и могут погибнуть. Поставьте рядом очаг (греет от стен на 6–10 м)." % roundi(colony.room_temp(p))})
				var free := colony.beds_total() - colony.units.size() - colony.pregnant_count()
				chips.append(["people", "мест для детей в колонии: %d" % maxi(0, free)])
			RoomType.STORAGE, RoomType.GRANARY:
				chips.append(["people", "работников %d/%d" % [colony.assigned_to(p).size(), colony.work_slots(p)]])
				var held_total := 0
				for k in p.held:
					held_total += int(p.held[k])
				chips.append(["", "лежит всего %s · по %s мест каждому %s" % [Fmt.int_spaced(held_total),
					Fmt.int_spaced(roundi(RoomType.CAPACITY_PER_CELL * RoomType.usable_width(p) * (1.5 if colony.research.has("shelving") else 1.0))),
					"виду еды" if p.purpose == RoomType.GRANARY else "ресурсу"]])
				if colony.assigned_to(p).is_empty():
					rows.append({"type": "warning", "text": "Нет работника — добывать до нормы некому. Назначьте гаврика на свободное место."})
				if not colony.drops_note.is_empty():
					rows.append({"type": "warning", "text": colony.drops_note})
				var lacking := colony.storage_deficit(p)
				if not colony.assigned_to(p).is_empty() and not lacking.is_empty():
					var names := lacking.map(func(k: String) -> String: return Mat.resource_name(k).to_lower())
					rows.append({"type": "text", "text": "Добывают до нормы: " + ", ".join(names), "info": true})
			RoomType.FARM:
				chips.append(["people", "фермеров %d/%d" % [colony.workers_on(p), RoomType.farm_slots(p)]])
				if not colony.farm_warm(p):
					rows.append({"type": "warning", "text": "Холодно (%d °C) — грибы растут от %d °C. Нужен очаг рядом (греет от стен на 6–10 м) или генератор." \
						% [roundi(colony.room_temp(p)), roundi(Colony.FARM_MIN_TEMP)]})
			RoomType.DINING:
				chips.append(["", "еда сытнее, настроение лучше"])
			RoomType.KILN, RoomType.FORGE, RoomType.REFINERY, RoomType.ENRICHMENT:
				var recipe: Array = colony.recipe(p)
				if p.purpose == RoomType.ENRICHMENT:
					rows.append({"type": "warning", "text": "Уран радиоактивен: мастер фабрики, носильщики урана и кто копает урановую руду облучаются — живут на 30% меньше (около 7 лет вместо 10), а их дети всегда рождаются с мутацией."})
				if p.purpose == RoomType.FORGE:
					_forge_rows(p, rows)
				if recipe.is_empty():
					recipe = RoomType.FORGE_RECIPES["iron"]
				if p.purpose == RoomType.REFINERY:
					rows.append({"type": "text", "text": "Нефть берёт по трубам из нефтехранилища, дизель туда же и отдаёт — носить ничего не надо. Нужны мастер и энергия."})
					if colony.rooms_of(RoomType.OIL_TANK).is_empty() and colony.rooms_of(RoomType.SHIP).is_empty():
						rows.append({"type": "warning", "text": "Нет нефтехранилища — нефть и дизель хранить негде."})
				rows.append(_progress("Производство", p.farm_progress / recipe[2]))
				var items := []
				for k in recipe[0]:
					var have: int = colony.inventory.get(k, 0)
					items.append([k, have, recipe[0][k], have >= recipe[0][k]])
				rows.append({"type": "resources", "label": "Сырьё на цикл", "items": items})
				if RoomType.FUELED.has(p.purpose):
					var fuel := []
					for k in ["coal", "wood"]:
						fuel.append([k, colony.inventory.get(k, 0), -1, colony.inventory.get(k, 0) > 0])
					rows.append({"type": "resources", "label": "Топливо", "items": fuel})
					rows.append({"type": "text", "text": "На цикл обжига — 1 дерево или ½ угля (уголь берут первым). В печи топлива на %d цикл(ов)." % int(colony.fuel_have(p))})
				var out := []
				for k in recipe[1]:
					out.append([k, recipe[1][k], -1, true])
				rows.append({"type": "resources", "label": "Даёт", "items": out})
				chips.append(["people", "мастеров %d/%d" % [colony.workers_on(p), RoomType.farm_slots(p)]])
			RoomType.LAB:
				var minds := 0.0
				for w in colony.assigned_to(p):
					minds += w.stat("intellect") * w.speed("science")
				chips.append(["flask", "Скорость науки %d%%" % roundi(minds * 100.0)])
				if colony.assigned_to(p).is_empty():
					rows.append({"type": "warning", "text": "Нет учёных — назначьте гаврика на свободное место: исследуют только назначенные, быстрее — умные."})
				var cur := colony.research.current
				if cur.is_empty():
					rows.append({"type": "warning", "text": "Нечего изучать — выберите исследование («Наука»)."})
				else:
					rows.append(_progress(Research.tech_name(cur), colony.research.progress / colony.research.cost(cur)))
			RoomType.LAUNCHPAD:
				_rocket_rows(p, rows)
			RoomType.SHIP:
				chips.append(["home", "мест %d" % RoomType.beds(p)])
				chips.append(["power", "реактор: %d" % RoomType.SHIP_POWER])
				rows.append({"type": "text", "text": "Корабль — жильё на 10 человек: внутри воздух, тепло (+20 °C) и свет, трюм держит груз. Наружу на поверхность без воздуха не выйти — копайте тоннель вниз прямо из корабля."})
				rows.append({"type": "text", "text": LANDING_TEXT})
			RoomType.OIL_PUMP:
				chips.append(["", "качает на %d м вокруг" % RoomType.effect_radius(p)])
				var oil_cell = colony._nearest_oil(p)
				chips.append(["", "нефть рядом: %s" % ("есть" if oil_cell != null else "нет")])
				rows.append(_progress("Следующая порция", clampf(p.farm_progress / Colony.OIL_PUMP_TIME, 0.0, 1.0), "", Color(0.35, 0.3, 0.25)))
				rows.append({"type": "text", "text": "Раз в %d с выкачивает ближайшую клетку нефтеносного пласта (+%d нефти) по трубам в нефтехранилище. Нефть залегает глубже 200 м, в осадочных слоях. Нужна энергия." % [int(Colony.OIL_PUMP_TIME), Colony.OIL_PER_CELL_YIELD]})
			RoomType.OIL_TANK:
				for k in ["oil", "diesel"]:
					var tcap := colony.room_cap(p, k)
					rows.append(_progress(Mat.resource_name(k), float(colony.held_in(p, k)) / maxf(1.0, tcap),
						"%d из %d" % [colony.held_in(p, k), tcap], Color(0.25, 0.2, 0.15) if k == "oil" else Color(0.95, 0.65, 0.15)))
				rows.append({"type": "text", "text": "Нефть и дизельное топливо хранятся только здесь и идут по трубам. Если хранилище рухнет — взрыв: всё вокруг на 3, 6 или 9 м (по размеру)."})
			RoomType.GENERATOR, RoomType.GAS_GEN, RoomType.DIESEL_GEN:
				var gas := p.purpose == RoomType.GAS_GEN
				chips.append(["power", "даёт %d, колонии нужно %d" % [RoomType.POWER_MAKE, colony.power_used]])
				rows.append(_progress("Топливо", clampf(p.farm_progress / RoomType.FUEL_TIME, 0.0, 1.0),
					"%d с" % maxi(0, roundi(p.farm_progress)), Color(0.45, 0.7, 1.0) if gas else Color(0.95, 0.6, 0.2)))
				if p.purpose == RoomType.DIESEL_GEN:
					chips.append(["", "дизеля в хранилище: %d" % colony.inventory.get("diesel", 0)])
					rows.append({"type": "text", "text": "Жжёт 1 дизель за %d с по трубам из нефтехранилища и даёт в полтора раза больше энергии." % int(RoomType.FUEL_TIME * 2.0)})
				elif gas:
					chips.append(["", "метан в баках: %d" % colony.inventory.get("methane", 0)])
					rows.append({"type": "text", "text": "Жжёт 1 метан за %d с — по трубам из баков дегазации, носить ничего не надо. Уголь и дрова не берёт. Работая, греет всё вокруг (на 6 м от стен)." % int(RoomType.FUEL_TIME)})
					if colony.rooms_of(RoomType.DEGAS).is_empty() and int(colony.inventory.get("methane", 0)) <= 0:
						rows.append({"type": "warning", "text": "Нет дегазации — метана для генератора не будет."})
				else:
					rows.append({"type": "text", "text": "Жжёт 1 уголь или 2 дерева за %d с (сначала уголь). Метан не жжёт — для него нужен газовый генератор. Работая, греет всё вокруг (на 6 м от стен)." % int(RoomType.FUEL_TIME)})
				rows.append({"type": "text", "text": "Свет: лампочка на каждые 3 м комнаты, 1 ед. энергии каждая. Сам свет включается в комнатах ближе к генератору, пока хватает энергии; в любой комнате его можно включить или выключить (всю сразу). На стройке и в шахте — одна лампа там, где сейчас работают."})
			RoomType.DEGAS:
				var cap := colony.room_cap(p, "methane")
				rows.append(_progress("Метан в баке", float(colony.held_in(p, "methane")) / maxf(1.0, cap),
					"%d из %d" % [colony.held_in(p, "methane"), cap], Color(0.45, 0.7, 1.0)))
				rows.append({"type": "text", "text": "Газ хранится только здесь, в баке. По трубам его берут газовые генераторы и газовые котлы очагов. Бак полон — откачка останавливается: поставьте ещё одну дегазацию или жгите газ."})
			RoomType.HEARTH:
				chips.append(["", "горит" if p.burning else ("не горит — греть некого" if colony.is_cold_at(p) and not colony.hearth_needed(p) else "не горит")])
				var n := RoomType.stoves(p)
				var zone := RoomType.heat_zone(p, colony.research.has("insulation"))
				var per_log := RoomType.HEARTH_FUEL_TIME * (RoomType.BRICK_STOVE_GAIN if p.brick_stoves else 1.0)
				chips.append(["", "печей %d, %s%s" % [n, "кирпичные" if p.brick_stoves else "каменные", ", с котлами" if p.gas_boiler else ""]])
				if p.gas_boiler:
					chips.append(["", "на газу" if p.on_gas else "на дровах/угле"])
				rows.append({"type": "text", "text": "Каждая печь жжёт 1 дерево за %d с%s, пока вокруг холоднее %d °C и есть кого греть: рядом гаврик, ферма в холоде или кто-то в колонии замерзает. Иначе огонь гаснет, а недогоревшее ждёт. Греет от стен комнаты: в %d м — полное тепло (+%d °C), дальше слабее, до %d м. Жилые и ферму — ставьте рядом." \
					% [int(per_log), " (уголь — вдвое дольше, его берут первым)" if p.brick_stoves else " (каменные печи углём не топят — только дрова)", int(Colony.HEARTH_ON_BELOW), zone.x, int(Colony.HEAT), zone.y]})
				if p.gas_boiler:
					rows.append({"type": "text", "text": "Газовые котлы: первым жгут метан от дегазации (1 метан — как 3 дерева), на газу греют на 1–2 м дальше. Метан кончился — печи топят углём и дровами."})
				elif colony.research.has("gas_heating"):
					rows.append({"type": "text", "text": "Печь метан не жжёт. Поставьте кирпичные газовые котлы — тогда очаг будет топиться метаном от дегазации."})
				if not p.brick_stoves:
					rows.append({"type": "text", "text": "Кирпичные печи (после «Обжига кирпича»): дров в 1,5 раза меньше, греют в 1,5 раза дальше, служат вдвое дольше и топятся углём."})
		if RoomType.POWER_USE.has(p.purpose) and colony.research.has("electricity"):
			chips.append(["power", "энергия: %s" % ("есть" if colony.powered() and colony.power_ratio >= 0.99 else
				("не хватает" if colony.powered() else "нет"))])
		if colony.is_workplace(p) and colony.assigned_to(p).is_empty() \
				and p.purpose not in [RoomType.STORAGE, RoomType.GRANARY, RoomType.LAB]:
			rows.append({"type": "warning", "text": "Никто не работает — назначьте гаврика на свободное место: здесь работают только назначенные."})
		if colony.lightable(p) and colony.research.has("electricity"):
			var n := RoomType.blocks(p)
			var state := "горит" if p.lit else ("выключен" if p.light == 0 else ("не хватает энергии" if colony.powered() else "нет генератора"))
			chips.append(["power", "свет: %s · %d ламп. = %d ед." % [state, n, n]])
		var radius := RoomType.effect_radius(p)
		if radius > 0:
			chips.append(["", "радиус %d м" % radius])
		var current := RoomType.current_purpose(p)
		if preview_purpose > 0 and preview_purpose != current:
			var cost := RoomType.equip_cost(preview_purpose, p)
			rows.append({"type": "text", "text": "«%s»: %s" % [RoomType.purpose_name(preview_purpose), RoomType.purpose_hint(preview_purpose)],
				"color": Color.WHITE})
			if not cost.is_empty():
				rows.append({"type": "resources", "label": "Обустройство", "items": _cost_items(cost)})
	rows.append({"type": "chips", "items": chips})
	if not p.found.is_empty():
		var found := []
		for k in p.found:
			found.append([k, p.found[k], -1, true])
		rows.append({"type": "resources", "label": "Найдено", "items": found})
	rows.append({"type": "text", "text": "Условия: " + _env_text(p.rect.get_center(),
		p.kind != Project.Kind.ROOM or p.phase != Project.Phase.DONE)})
	if not p.blocked.is_empty():
		rows.append({"type": "warning", "text": p.blocked})
		accent = Color(1.0, 0.5, 0.4)
	elif p.wear >= Colony.WEAR_WARN[0] and not p.repairing:
		rows.append({"type": "warning", "text": "Постройка ветшает — отремонтируйте, иначе она рухнет."})
	var spec := {"title": p.title(), "subtitle": sub, "accent": accent, "rows": rows}
	if p.kind == Project.Kind.ROOM and p.phase == Project.Phase.DONE:
		spec["room"] = _room_view(p)
	elif p.phase == Project.Phase.DONE:
		spec["room"] = _passage_view(p)
	elif p.phase != Project.Phase.DONE:
		spec["room"] = _site_view(p)
	spec["room"]["activity"] = ProjectActivity.describe(colony, p, blocked_passage)
	spec["room"]["reward"] = _reward_offer(p)
	return spec


## Карточка готовой комнаты — широкая, по прототипу: размер, статус, превью, работники.
func _room_view(p: Project) -> Dictionary:
	var pic: String = ROOM_PICS.get(p.purpose, "")
	var out := {"size": "%d×%d" % [p.rect.size.x, p.rect.size.y],
		"tex": "res://assets/furniture/%s.png" % pic if not pic.is_empty() else ""}
	# Материал стен и что он даёт (супер-материал по назначению — бонус).
	var st := BuildInfo.super_text(p.kind, p.material, p.purpose)
	out["desc"] = RoomType.purpose_hint(p.purpose)
	out["material"] = Project.MATERIALS[p.material][0]
	out["mat_key"] = p.material
	if Project.SUPER.has(p.material) and not st.is_empty():
		out["bonus"] = st
	else:
		var need: String = RoomType.SUPER_MAT.get(p.purpose, "")
		if not need.is_empty():
			out["mat_hint"] = "супер-постройка — из: %s" % Project.MATERIALS[need][0].to_lower()
	var work := colony.is_workplace(p)
	var full := colony.is_producer(p) and colony.output_held(p) >= Colony.PRODUCE_CAP
	if p.paused:
		out["status"] = ["Пауза", "bad"]
	elif not p.blocked.is_empty() or full:
		out["status"] = ["Работа остановлена", "bad"]
	elif p.repairing:
		out["status"] = ["Ремонт", "warn"]
	elif work and colony.assigned_to(p).is_empty():
		out["status"] = ["Нет работников", "warn"]
	elif work:
		out["status"] = ["Работает", "good"]
	# Превью: прямоугольник комнаты в координатах мира (там, где его рисует WorldView).
	var a := world_view.cell_to_local(p.rect.position)
	var b := world_view.cell_to_local(p.rect.end)
	out["preview"] = world_view.get_global_transform() * Rect2(a, b - a)
	var workers := []
	if work:
		for u in colony.assigned_to(p):
			var partner := colony.unit_by_id(u.partner_id) if u.partner_id != 0 else null
			var here := u.state == Unit.State.WORK and u.project_id == p.id
			workers.append({"name": u.name + ("  ♀" if u.sex == Unit.Sex.FEMALE else "  ♂"), "looks": _looks(u),
				"sub": ("Мутант" if Genetics.is_mutant(u.genome) else "Обычный") + (" · Пара: " + partner.name if partner != null else ""),
				"state": "Работает" if here else Unit.TASK_NAMES[u.task].capitalize(), "working": here,
				"pct": roundi(colony.suitability(u, p) * 100), "open": _opener(u, func() -> void: _show_project(p))})
		out["slots"] = colony.work_slots(p)
		out["assign"] = func() -> void: _pick_worker_over(p)
	out["workers"] = workers
	return out


static func _years(y: float) -> String:
	if y >= 1.0:
		return "%d %s" % [roundi(y), _plural(roundi(y), "год", "года", "лет")]
	return "%d мес." % maxi(1, roundi(y * 12.0))


static func _plural(n: int, one: String, few: String, many: String) -> String:
	var m := n % 100
	if m >= 11 and m <= 14:
		return many
	match n % 10:
		1:
			return one
		2, 3, 4:
			return few
	return many


## Плашки стоимости: [ресурс, есть на складе, нужно, хватает]. free — для новой стройки:
## «есть» без того, что уже ждут другие стройки (иначе прогноз «хватает», а железо уйдёт им).
## В одном прогнозе стены, крепь и обустройство берут из одного запаса: каждая строка видит, что
## осталось после предыдущих (_taken сбрасывают в начале прогноза).
var _taken := {}


func _cost_items(cost: Dictionary, free := false) -> Array:
	var out := []
	for k in cost:
		var have: int = colony.inventory.get(k, 0)
		if free:
			have = maxi(0, _free(colony, k) - int(_taken.get(k, 0)))
			_taken[k] = int(_taken.get(k, 0)) + int(cost[k])
		out.append([k, have, cost[k], have >= cost[k]])
	return out


## Сколько ресурса на складе ещё никому не обещано (минус то, что ждут начатые стройки).
static func _free(c: Colony, k: String) -> int:
	return maxi(0, int(c.inventory.get(k, 0)) - c.promised(k))


## Сколько ресурса key уйдёт на крепь постройки (по срезам с породой, как будет на деле).
func _support_for(kind: int, r: Rect2i, mat: String, sup: String, key: String) -> int:
	var tmp := Project.new()
	tmp.kind = kind
	tmp.rect = r
	tmp.material = mat
	tmp.support_choice = sup
	tmp.support_wood = colony.support_needed(kind, r)
	var n := 0
	for i in tmp.slice_count():
		for c in tmp.slice_cells(i):
			if Mat.is_solid(world.get_mat(c.x, c.y)):
				n += 1
				break
	tmp.needs_support.resize(n)
	return n * Colony.support_amount(tmp, key)


# --- Гаврики: кто чем занят, строители и подсобные -----------------------------------------

## Что гаврик делает прямо сейчас.
func _doing(u: Unit) -> String:
	var t: String = Unit.TASK_NAMES[u.task]
	if u.task == Unit.Task.HAUL and u.carry_amount > 0:
		t += " (%s)" % Mat.resource_name(u.carry_key).to_lower()
	return t


func _people_spec() -> Dictionary:
	var counts := {}
	var adults := 0
	for u in colony.units:
		if u.child:
			continue
		adults += 1
		var d: String = Unit.TASK_NAMES[u.task]
		counts[d] = counts.get(d, 0) + 1
	var chips := []
	for d in counts:
		chips.append(["", "%s: %d" % [d, counts[d]]])
	return {"title": "Гаврики", "subtitle": "взрослых %d · детей %d" % [adults, colony.units.size() - adults],
		"rows": [{"type": "chips", "label": "Сейчас", "items": chips},
			{"type": "text", "text": "Шахтёры работают только в шахтах, строители — на остальных стройках (в шахтах — только если шахтёров нет); на работу идут ближайшие. Свободные помогают везде, где есть места («Рабочих» в карточке — это места для помощников): пока строитель далеко, работает ближайший свободный, а когда строитель дойдёт — уступает ему. Гаврик докапывает свою стройку, а не бежит на другую. Строитель и шахтёр сами берут дерево на укрепление полной ношей, только если его не принесли; добытое и материалы носят работники складов, подсобные и свободные — на любой склад, работник склада для этого не нужен."}]}


## Где был прокручен список «Гаврики» — туда и вернуться, назначив кого-то из списка выбора
## (раньше список после назначения открывался с самого верха).
var _people_at := 0


func _show_people(keep := false, tab := -1) -> void:
	_select(null, null)
	hud.close_overlays()
	_info_target = []
	var groups := [["Все", func(u: Unit) -> bool: return true],
		["Строители", func(u: Unit) -> bool: return u.workplace == 0 and u.profession == Unit.Prof.BUILDER and not u.child],
		["Шахтёры", func(u: Unit) -> bool: return u.workplace == 0 and u.profession == Unit.Prof.MINER and not u.child],
		["Подсобные", func(u: Unit) -> bool: return u.workplace == 0 and u.profession == Unit.Prof.HAULER and not u.child],
		["На местах", func(u: Unit) -> bool: return not u.child and u.workplace != 0],
		["Свободные", func(u: Unit) -> bool: return colony.is_free(u)],
		["Дети", func(u: Unit) -> bool: return u.child]]
	var tabs := []
	for g in groups:
		var items := []
		for u: Unit in colony.units.filter(g[1]):
			var item := {"looks": _looks(u), "open": _opener(u, func() -> void: _show_people(true, _people_tab)), "name": _name_sex(u),
				"info": colony.role_name(u) + " · " + _doing(u)}
			if u.satiety < 25.0:
				item["warn"] = "голодает"
			elif u.health < 50.0:
				item["warn"] = "здоровье %d%%" % roundi(u.health)
			if not u.child and u.workplace == 0 and not colony.is_free(u) and g[0] != "Все":
				item["button"] = "Снять"
				item["style"] = "danger"
				item["pick"] = func() -> void:
					colony.set_profession(u, Unit.Prof.ANY)
					_show_people(true, _people_tab)
			items.append(item)
		tabs.append({"name": g[0], "items": items, "empty": "Никого."})
	var counts := {}
	var adults := 0
	for u in colony.units:
		if not u.child:
			adults += 1
			var d: String = Unit.TASK_NAMES[u.task]
			counts[d] = counts.get(d, 0) + 1
	var now: PackedStringArray = []
	for d in counts:
		now.append("%s %d" % [d.to_lower(), counts[d]])
	if tab >= 0:
		_people_tab = tab
	hud.show_list({"title": "Гаврики", "subtitle": "взрослых %d · детей %d · сейчас: %s" % [adults, colony.units.size() - adults, ", ".join(now)],
		"desc": [["Кто чем занят", "people", [
			"Шахтёры работают только в шахтах, строители — на остальных стройках (в шахтах — только если шахтёров нет); на работу идут ближайшие.",
			"Свободные помогают везде, где есть места («Рабочих» в карточке стройки): пока строитель далеко, работает ближайший свободный, а когда строитель дойдёт — уступает ему.",
			"Гаврик докапывает свою стройку, а не бежит на другую.",
			"Строитель и шахтёр сами берут дерево на укрепление полной ношей, только если его не принесли.",
			"Добытое и материалы носят работники складов, подсобные и свободные — на любой склад."]]],
		"tabs": tabs,
		"actions": [["Строитель", func() -> void: _pick_role(Unit.Prof.BUILDER), "primary"],
			["Шахтёр", func() -> void: _pick_role(Unit.Prof.MINER), "primary"],
			["Подсобный", func() -> void: _pick_role(Unit.Prof.HAULER), "primary"]]}, _people_tab)


var _people_tab := 0


## Кого назначить строителем или подсобным: сначала свободные, лучшие — сверху.
func _pick_role(prof: int) -> void:
	_info_target = []
	var task: int = {Unit.Prof.BUILDER: Unit.Task.BUILD, Unit.Prof.MINER: Unit.Task.DIG}.get(prof, Unit.Task.HARVEST)
	var skill := "build" if prof == Unit.Prof.BUILDER else ("dig" if prof == Unit.Prof.MINER else "gather")
	var cands := colony.units.filter(func(o: Unit) -> bool:
		return not o.child and not (o.workplace == 0 and o.profession == prof))
	# По настоящей скорости работы (характеристики, мутации, навык); при равной — свободные первыми.
	var scores := {}
	for o: Unit in cands:
		scores[o] = colony.role_score(o, prof)
	cands = cands.filter(func(o: Unit) -> bool: return _pick_pass(o, task))
	cands.sort_custom(func(a: Unit, b: Unit) -> bool:
		if absf(scores[a] - scores[b]) > 0.01:
			return scores[a] > scores[b]
		return colony.is_free(a) and not colony.is_free(b))
	var items := []
	for o: Unit in cands:
		var busy := not colony.is_free(o)
		items.append({"looks": _looks(o), "name": _name_sex(o),
			"info": "Подходит на %d%% · %s · навык %d%s\n%s\n%s" % [roundi(scores[o] * 100), _rates_text(o, prof, task),
				o.level(skill), _calling_text(o, task), _current_job_text(o), _family_text(o)],
			"button": "Забрать" if busy else "Назначить", "style": "danger" if busy else "", "pick": func() -> void:
				# Остаёмся в том же списке и на том же месте — можно назначить следующего.
				colony.set_profession(o, prof, _finish_first)
				_pick_role(prof)})
	hud.show_people_pick({"title": "Назначить: " + Unit.PROF_NAMES[prof].to_lower(),
		"subtitle": "кто быстрее работает — сверху (характеристики, мутации, навык)",
		"checks": [["single", "без пары", _pick_filters["single"]], ["calling", "по призванию", _pick_filters["calling"]],
			["mutant", "мутанты", _pick_filters["mutant"]], ["finish", "занятый сначала доделает своё", _finish_first]],
		"toggled": func(k: String, on: bool) -> void:
			if k == "finish":
				_finish_first = on
			else:
				_pick_filters[k] = on
			_pick_role(prof),
		"back": func() -> void: _show_people(true, _people_tab),
		"items": items,
		"empty": "Никто не подходит под фильтр." if _pick_filters.values().has(true) else "Некого назначить."})


## Наука: текущее исследование и дерево технологий.
func _show_science() -> void:
	_select(null, null)
	hud.close_overlays()
	_info_target = ["science"]
	hud.show_tech_tree(_science_tree_spec())


## Наука для дерева: шапка, прогресс и все исследования с требованиями.
func _science_tree_spec() -> Dictionary:
	var spec := _science_spec()
	var items := []
	for id in Research.TECHS:
		var it := _tech_item(id)
		it["id"] = id
		it["needs"] = Research.TECHS[id][3]
		it["branch"] = Research.branch_of(id)
		it["row"] = Research.TECHS[id][5]
		it["col"] = Research.TECHS[id][6]
		it["spent"] = int(colony.research.points(id))
		items.append(it)
	spec["items"] = items
	return spec


func _tech_item(id: String) -> Dictionary:
	var r := colony.research
	var state := "locked"
	if r.has(id):
		state = "done"
	elif r.current == id:
		state = "current"
	elif r.available(id):
		state = "available"
	var needs: Array = Research.TECHS[id][3]
	var desc: String = Research.TECHS[id][1]
	if state == "locked":
		desc = "Сначала: " + ", ".join(needs.map(func(n: String) -> String: return Research.tech_name(n))) + ".\n" + desc
	return {"name": Research.tech_name(id), "desc": desc, "cost": int(r.cost(id)), "state": state,
		"pick": func() -> void:
			r.start(id)
			colony.wake_idle()
			_update_science_badge()
			_show_science()}


func _science_spec() -> Dictionary:
	var r := colony.research
	var rows := []
	if r.current.is_empty():
		rows.append({"type": "text", "text": "Выберите, что изучать. Изучают только назначенные в лабораторию учёные; чем выше интеллект — тем быстрее."})
	else:
		rows.append(_progress(Research.tech_name(r.current), r.progress / r.cost(r.current),
			"%d / %d" % [int(r.progress), int(r.cost(r.current))], Color(0.45, 0.7, 1.0)))
	var labs := colony.rooms_of(RoomType.LAB)
	var scientists := 0
	for p in labs:
		scientists += colony.workers_on(p)
	if labs.is_empty():
		rows.append({"type": "warning", "text": "Нет лаборатории — постройте комнату и выберите назначение «Лаборатория»."})
	return {"title": "Наука", "subtitle": "изучено %d из %d · лабораторий %d · учёных за работой %d" % [
		r.done.size(), Research.TECHS.size(), labs.size(), scientists], "rows": rows}


func _refresh_info() -> void:
	if _info_target.is_empty() or not hud.info_visible():
		return
	if _info_target[0] == "unit":
		var u := colony.unit_by_id(_info_target[1])
		if u != null:
			hud.refresh_panel(_unit_spec(u))
	elif _info_target[0] == "science":
		hud.refresh_tech_tree(_science_tree_spec())
	elif _info_target[0] == "people":
		hud.refresh_panel(_people_spec())
	elif _info_target[0] == "project":
		var p := colony.project_by_id(_info_target[1])
		if p == null:
			_select(null, null)
		elif _project_shape(p) != _info_shape:
			_show_project(p)
		else:
			hud.refresh_panel(_project_spec(p, _info_target[2]))


# --- Рамка стройки -------------------------------------------------------------------

func _on_paint(screen_pos: Vector2, first: bool) -> void:
	var c := world_view.screen_to_cell(screen_pos)
	if first:
		_drag_start = c
		hud.hide_info()
	var r := Rect2i(Vector2i(mini(c.x, _drag_start.x), mini(c.y, _drag_start.y)),
		(c - _drag_start).abs() + Vector2i.ONE)
	var kind := _mode_kind()
	var err := ""
	if mode == Hud.Mode.ROOM:
		var placed := _room_rect(c)
		r = placed[0]
		err = placed[1]
	elif mode == Hud.Mode.BRIDGE:
		# Над водой ряд сам привязывается к уровню воды и тянется до берега.
		_water_options = []
		var w := colony.water_rects(_drag_start.x, c.x)
		for k in [Project.Kind.BRIDGE, Project.Kind.PIER]:
			var wr: Rect2i = w["bridge" if k == Project.Kind.BRIDGE else "pier"]
			if wr.size != Vector2i.ZERO and colony.validate(k, wr).is_empty():
				_water_options.append([k, wr])
		if _water_options.is_empty():
			r = Rect2i(r.position.x, _drag_start.y, r.size.x, 1)
			err = "Проведите пальцем над озером"
		else:
			# Длинный жест через воду — мостик, короткий от берега — пристань.
			var pick: Array = _water_options[0]
			if _water_options.size() > 1 and absi(c.x - _drag_start.x) + 1 < (pick[1] as Rect2i).size.x * 0.6:
				pick = _water_options[1]
			kind = pick[0]
			r = pick[1]
	elif mode == Hud.Mode.TUNNEL:
		err = colony.validate(kind, r)
	elif mode == Hud.Mode.MINE:
		# Шахта — всегда 3 м: полоса тянется по горизонтали от места, где коснулись.
		r = Rect2i(r.position.x, _drag_start.y - 1, r.size.x, Project.MINE_HEIGHT)
		err = colony.validate(kind, r)
	elif mode == Hud.Mode.DRILL:
		# Бур — машина 3×3 под пальцем; сама прилипает к земле или полу рядом.
		r = Rect2i(c.x - 1, c.y - 1, 3, 3)
		err = colony.validate(kind, r)
		for dy in [1, -1, 2, -2]:
			if err.is_empty():
				break
			var rr := Rect2i(c.x - 1, c.y - 1 + dy, 3, 3)
			if colony.validate(kind, rr).is_empty():
				r = rr
				err = ""
	elif mode == Hud.Mode.PROBE:
		# Геоскважина 2×2 под пальцем; сама прилипает к земле или полу рядом.
		r = Rect2i(c.x, c.y - 1, 2, 2)
		err = colony.validate(kind, r)
		for dy in [1, -1, 2, -2]:
			if err.is_empty():
				break
			var rr := Rect2i(c.x, c.y - 1 + dy, 2, 2)
			if colony.validate(kind, rr).is_empty():
				r = rr
				err = ""
	elif mode == Hud.Mode.DRILL_LIFT:
		# Бур-лифт под пальцем (палец — на буре, лифт позади него по выбранному направлению);
		# прилипает к земле или полу рядом.
		r = Colony.drill_lift_rect(Rect2i(c.x - 1, c.y - 1, 3, 3), _dl_dir)
		err = colony.drill_lift_error(r, _dl_dir)
		for dy in [1, -1, 2, -2]:
			if err.is_empty():
				break
			var rr := Rect2i(r.position.x, r.position.y + dy, r.size.x, r.size.y)
			if colony.drill_lift_error(rr, _dl_dir).is_empty():
				r = rr
				err = ""
	elif mode == Hud.Mode.LIFT or mode == Hud.Mode.CARGO_LIFT:
		# Лифт — строго вертикально или строго горизонтально (ход 3 м).
		if absi(c.y - _drag_start.y) > absi(c.x - _drag_start.x):
			r = Rect2i(_drag_start.x, r.position.y, 3 if mode != Hud.Mode.LIFT else 2, r.size.y)
		else:
			r = Rect2i(r.position.x, _drag_start.y - 1, r.size.x, 3 if mode != Hud.Mode.LIFT else 2)
		err = colony.validate(kind, r, _tool_material())
	var s := world_view.structures
	s.preview = r
	s.preview_ok = err.is_empty()
	s.preview_text = "%d×%d" % [r.size.x, r.size.y] if mode != Hud.Mode.BRIDGE else \
		("%s %d м" % [Project.kind_name(kind), r.size.x] if err.is_empty() else err)


func _on_paint_end(_screen_pos: Vector2) -> void:
	var r := world_view.structures.preview
	if r.size == Vector2i.ZERO:
		return
	var kind := _mode_kind()
	var err := colony.validate(kind, r, hud.room_material() if kind == Project.Kind.ROOM else _tool_material())
	if mode == Hud.Mode.DRILL_LIFT:
		err = colony.drill_lift_error(r, _dl_dir)
	if mode == Hud.Mode.BRIDGE:
		err = "Мостик и пристань строятся над озером" if _water_options.is_empty() else ""
		for o in _water_options:
			if o[1] == r:
				kind = o[0]
	if not err.is_empty():
		hud.log_event(err, "warning")
		_clear_preview()
		return
	_pending = r
	_pending_kind = kind
	_pending_workers = Project.recommended_workers(kind, r, colony.adults())
	_pending_material = hud.room_material() if kind == Project.Kind.ROOM else _tool_material()
	if mode == Hud.Mode.DRILL_LIFT:
		_pending_material = "drill_lift"
	_show_pending()


## Поменяли размер или материал комнаты: рамка и карточка обновляются на месте.
func _on_room_options(width: int, material: String) -> void:
	_room_w = width
	_pending_material = material
	var s := world_view.structures
	if mode != Hud.Mode.ROOM or s.preview.size == Vector2i.ZERO:
		return
	var placed := _room_rect(s.preview.position + Vector2i(s.preview.size.x / 2, 1))
	s.preview = placed[0]
	s.preview_ok = (placed[1] as String).is_empty()
	s.preview_text = "%d×%d" % [s.preview.size.x, s.preview.size.y]
	if s.preview_ok:
		_pending = s.preview
		_pending_kind = Project.Kind.ROOM
		_pending_workers = Project.recommended_workers(_pending_kind, _pending, colony.adults())
		_show_pending()
	elif not s.preview_ok:
		hud.hide_info()


## Комната выбранного размера под пальцем; сама прилипает к земле или этажу рядом.
## Возвращает [рамка, ошибка (пусто — можно)].
func _room_rect(c: Vector2i) -> Array:
	# Космодром — только на поверхности: сам встаёт полом на землю (где ниже — фундамент).
	if hud.room_purpose() == RoomType.LAUNCHPAD:
		var lp := colony.launchpad_rect(c.x - _room_w / 2, _room_w)
		return [lp, colony.launchpad_place_error(lp, hud.room_material())]
	var base := Rect2i(c.x - _room_w / 2, c.y - 1, _room_w, Project.ROOM_HEIGHT)
	# Касание в готовой шахте: комната встаёт ровно по её высоте и в её пределах,
	# а ошибка — настоящая причина (например, вес сверху), а не «сдвиг по высоте».
	var m := colony.project_at(c)
	if m != null and m.kind == Project.Kind.MINE and m.phase == Project.Phase.DONE:
		var x := base.position.x
		if _room_w <= m.rect.size.x:
			x = clampi(x, m.rect.position.x, m.rect.end.x - _room_w)
		var snapped := Rect2i(x, m.rect.position.y, _room_w, Project.ROOM_HEIGHT)
		return [snapped, colony.validate(Project.Kind.ROOM, snapped, hud.room_material())]
	for dy in [0, 1, -1, 2, -2, 3, -3]:
		var r := Rect2i(base.position + Vector2i(0, dy), base.size)
		if colony.validate(Project.Kind.ROOM, r, hud.room_material()).is_empty():
			return [r, ""]
	return [base, colony.validate(Project.Kind.ROOM, base, hud.room_material())]


func _mode_kind() -> int:
	match mode:
		Hud.Mode.ROOM:
			return Project.Kind.ROOM
		Hud.Mode.BRIDGE:
			return Project.Kind.BRIDGE
		Hud.Mode.MINE:
			return Project.Kind.MINE
		Hud.Mode.LIFT, Hud.Mode.CARGO_LIFT:
			return Project.Kind.LIFT
		Hud.Mode.DRILL, Hud.Mode.DRILL_LIFT:
			return Project.Kind.DRILL
		Hud.Mode.PROBE:
			return Project.Kind.PROBE
	return Project.Kind.TUNNEL


## Материал стройки из полоски выбора; лифт передаёт ещё и «грузовой ли» («cargo:gold»).
func _tool_material() -> String:
	var m := hud.tool_material(mode)
	if mode == Hud.Mode.LIFT or mode == Hud.Mode.CARGO_LIFT:
		var base := "cargo" if mode == Hud.Mode.CARGO_LIFT else "wood"
		return base if m == "wood" else base + ":" + m
	return m


## Поменяли материал в полоске: рамка и карточка постановки — заново.
func _on_tool_material(m: int, _material: String) -> void:
	if m != mode or _pending.size == Vector2i.ZERO or _pending_material == "drill_lift":
		return
	_pending_material = _tool_material()
	var err := colony.validate(_pending_kind, _pending, _pending_material)
	world_view.structures.preview_ok = err.is_empty()
	_show_pending()


func _show_pending() -> void:
	var r := _pending
	var kind := _pending_kind
	var controls := [_workers_stepper(_pending_workers, func(v: int) -> void: _pending_workers = v)]
	if kind == Project.Kind.ROOM and Colony.build_material(kind, _pending_material) == "stone":
		# Камнем не крепят: у каменной комнаты крепь — дерево, кирпич или железо.
		var opts := colony.support_options()
		var tmp := Project.new()
		tmp.kind = kind
		tmp.material = Colony.build_material(kind, _pending_material)
		tmp.support_choice = _pending_support
		var cur := Colony.room_support(tmp)
		if not opts.has(cur):
			opts.append(cur)
		if opts.size() > 1:
			controls.push_front({"label": "Укрепление", "value": opts.find(cur), "min": 0, "max": opts.size() - 1,
				"options": opts.map(func(m: String) -> String: return Project.MATERIALS[m][0]),
				"changed": func(v: int) -> void:
					_pending_support = opts[v]
					_show_pending.call_deferred(),
			})
	if _pending_material == "drill_lift":
		# Направление — один раз, до постановки: лифт стоит позади бура и идёт следом.
		controls.push_front({"label": "Бурить", "value": DL_DIRS.find(_dl_dir), "min": 0, "max": DL_DIRS.size() - 1,
			"options": DL_DIR_NAMES,
			"changed": func(v: int) -> void:
				var drill: Rect2i = Colony.drill_lift_parts(_pending, _dl_dir)[0]
				_dl_dir = DL_DIRS[v]
				_pending = Colony.drill_lift_rect(drill, _dl_dir)
				var s := world_view.structures
				s.preview = _pending
				s.preview_ok = colony.drill_lift_error(_pending, _dl_dir).is_empty()
				_show_pending.call_deferred(),
		})
	if kind == Project.Kind.BRIDGE or kind == Project.Kind.PIER:
		var opts := []
		var idx := 0
		for i in _water_options.size():
			opts.append(Project.kind_name(_water_options[i][0]))
			if _water_options[i][0] == kind:
				idx = i
		if opts.size() > 1:
			controls.push_front({
				"label": "Постройка", "value": idx, "min": 0, "max": opts.size() - 1,
				"options": opts,
				"changed": func(v: int) -> void:
					_pending_kind = _water_options[v][0]
					_pending = _water_options[v][1]
					world_view.structures.preview = _pending
					hud.refresh_panel(_pending_spec()),
			})
	var spec := _pending_spec()
	spec["controls"] = controls
	spec["controls_first"] = true
	spec["actions"] = [["Построить", func() -> void:
		if _confirm_pending():
			_to_look(), "primary"], ["Отмена", _to_look]]
	hud.show_panel(spec)


func _pending_spec() -> Dictionary:
	var r := _pending
	var kind := _pending_kind
	var rows := []
	_taken = {}
	var tp := Project.new()
	tp.id = -1
	tp.kind = kind
	tp.rect = r
	tp.material = Colony.build_material(kind, _pending_material)
	tp.cargo = kind == Project.Kind.LIFT and Colony.lift_cargo(_pending_material)
	if kind == Project.Kind.ROOM:
		tp.support_choice = _pending_support
	var launchpad := kind == Project.Kind.ROOM and hud.room_purpose() == RoomType.LAUNCHPAD
	if launchpad:
		var fc = colony.foundation_cells(r)
		if fc != null:
			tp.foundation.assign(fc)
	var cost := tp.cost()
	if _pending_material == "drill_lift":
		# Бур и кабина грузового лифта над ним.
		cost = Project.drill_cost(r, hud.tool_material(Hud.Mode.DRILL_LIFT)).duplicate()
		var lc := Project.lift_cost(Rect2i(0, 0, 3, 2), true)
		for k in lc:
			cost[k] = int(cost.get(k, 0)) + int(lc[k])
	if not cost.is_empty():
		rows.append({"type": "resources", "label": "Материалы", "items": _cost_items(cost, true)})
	var chips := []
	if kind == Project.Kind.ROOM or kind == Project.Kind.TUNNEL or kind == Project.Kind.MINE:
		var sw := _support_estimate(kind, r, tp.material, tp.support_choice)
		var have: int = colony.inventory.get("wood", 0)
		var fixed := Colony.support_fixed(tp)
		if sw > 0 and not fixed.is_empty():
			# Крепь из материала постройки — столько, сколько уйдёт на деле (по срезам).
			var fn := _support_for(kind, r, tp.material, tp.support_choice, fixed)
			rows.append({"type": "resources", "label": "Укрепление", "items": _cost_items({fixed: fn}, true)})
		elif sw > 0:
			# Нет дерева — крепь из железа, после «Железного каркаса».
			var iron := _free(colony, "iron")
			if _free(colony, "wood") < sw and iron > 0 and colony.research.has("steel_frame"):
				rows.append({"type": "resources", "label": "Укрепление", "items": _cost_items({"iron": _support_for(kind, r, tp.material, tp.support_choice, "iron")}, true)})
			else:
				rows.append({"type": "resources", "label": "Укрепление", "items": _cost_items({"wood": sw}, true)})
	var support := colony.support_needed(kind, r)
	if support > 0:
		var span: Array = colony.ceiling_span(r)
		rows.append({"type": "text", "text": "Потолок из «%s» держит без опор %d м — укрепление усиленное" % [
			Mat.name_of(span[1]).to_lower(), span[0]]})
	for lower in colony.ladders_needed(r):
		rows.append({"type": "resources", "label": "Лестница внизу", "items": _cost_items(RoomType.ladder_cost(lower))})
	if kind == Project.Kind.ROOM:
		var tmp := Project.new()
		tmp.id = -1
		tmp.kind = kind
		tmp.rect = r
		tmp.material = _pending_material
		var predicted := colony.loads.compute(tmp)
		# Будущая нагрузка на саму комнату: вес этажей, которые уже стоят над ней.
		var own := colony.loads.utilization(tmp, predicted)
		rows.append(_progress("Нагрузка на неё", minf(own, 1.0), "%d т из %d т" % [
			roundi(float(predicted.get(-1, 0.0))), roundi(Loads.bearing(tmp))], _wear_color(own * 0.9)))
		for lower in colony.rooms_below(r):
			var util := colony.loads.utilization(lower, predicted)
			rows.append(_progress("Нагрузка внизу", minf(util, 1.0), "%s: %d%%" % [lower.title(), roundi(util * 100.0)],
				_wear_color(util * 0.9)))
	if kind == Project.Kind.ROOM and r.position.y < world.gen.surface_y(r.get_center().x):
		var tower := colony.loads.tower_of(r, _pending_material)
		var limit := int(tower[1] * Loads.SLENDER.get(tower[2], 3.0))
		chips.append(["", "башня %d м из %d возможных" % [tower[0], limit]])
	var verr := colony.launchpad_place_error(r, _pending_material) if launchpad else colony.validate(kind, r, _pending_material)
	if not verr.is_empty():
		rows.append({"type": "warning", "text": verr})
	elif launchpad and not tp.foundation.is_empty():
		rows.append({"type": "text", "text": "Земля неровная: под полом — фундамент, %d м³ (в «Материалах»)" % tp.foundation.size()})
	if kind == Project.Kind.TUNNEL:
		var lanes := Colony.tunnel_lanes(r)
		chips.append(["people", "%d %s" % [lanes, "поток" if lanes == 1 else "потока"]])
	if kind == Project.Kind.BRIDGE or kind == Project.Kind.PIER:
		var tmp := Project.new()
		tmp.kind = kind
		tmp.rect = r
		var lake := world.gen.lake_at(r.get_center().x)
		chips.append(["people", "рыбаков до %d" % tmp.fish_slots()])
		chips.append(["", "улов раз в %d с" % int(tmp.fish_time())])
		chips.append(["", "рыбы ~%d" % int(colony.fish_in(lake))])
	if not chips.is_empty():
		rows.append({"type": "chips", "items": chips})
	if not colony.has_access(r):
		rows.append({"type": "warning", "text": "К зоне нет прохода — сначала проложите к ней тоннель."})
	elif not colony.can_reach(r):
		rows.append({"type": "warning", "text": "Гаврики не могут сюда дойти — стройка не начнётся."})
	if kind == Project.Kind.ROOM:
		tp.purpose = hud.room_purpose()
	if Project.SUPER.has(tp.material):
		var st := BuildInfo.super_text(tp.kind, tp.material, tp.purpose)
		if not st.is_empty():
			rows.append({"type": "text", "text": "Супер-постройка: %s" % st})
		elif kind == Project.Kind.ROOM:
			var need: String = RoomType.SUPER_MAT.get(tp.purpose, "")
			rows.append({"type": "warning" if tp.purpose > 0 else "text", "text": "%s подходит для: %s.%s" % [Project.MATERIALS[tp.material][0], BuildInfo.super_purposes(tp.material),
				(" Для «%s» — %s." % [RoomType.purpose_name(tp.purpose), Project.MATERIALS[need][0].to_lower()] if not need.is_empty() else " Этому назначению супер-материал не нужен.") if tp.purpose > 0 else ""]})
	var title := "%s %d×%d" % [("Грузовой лифт" if tp.cargo else "Лифт") if kind == Project.Kind.LIFT
		else Project.kind_name(kind), r.size.x, r.size.y]
	if kind == Project.Kind.ROOM:
		var plan := hud.room_purpose()
		if plan > 0:
			title = "%s %d×%d" % [RoomType.purpose_name(plan), r.size.x, r.size.y]
			var tmp2 := Project.new()
			tmp2.kind = kind
			tmp2.rect = r
			tmp2.material = tp.material
			var ec := RoomType.equip_cost(plan, tmp2)
			if not ec.is_empty():
				rows.insert(1 if not rows.is_empty() else 0, {"type": "resources", "label": "Обустройство (после постройки)", "items": _cost_items(ec, true)})
	if kind == Project.Kind.ROOM or tp.material != "wood":
		title += " · " + Project.MATERIALS[tp.material][0].to_lower()
	return {"title": title, "rows": rows}


## Материалы на продолжение p в сторону d на n м: сама постройка (у лифта — рельсы и провода)
## и крепь по срезам, где есть порода.
func _extend_cost(p: Project, d: Vector2i, n: int) -> Dictionary:
	var tp := Project.new()
	tp.id = -1
	tp.kind = p.kind
	tp.rect = Colony.extend_rect(p, d, n)
	tp.material = p.material
	tp.cargo = p.cargo
	tp.extends_id = p.id
	var cost := tp.cost().duplicate()
	if p.kind == Project.Kind.TUNNEL or p.kind == Project.Kind.MINE or p.kind == Project.Kind.LIFT:
		var sw := _support_estimate(p.kind, tp.rect, p.material)
		if sw > 0:
			var key := Colony.support_fixed(tp)
			if key.is_empty():
				# Дерево, а нет его — железо (вдвое меньше), после «Железного каркаса».
				key = "wood" if int(colony.inventory.get("wood", 0)) >= sw or not colony.research.has("steel_frame") else "iron"
			cost[key] = int(cost.get(key, 0)) + _support_for(p.kind, tp.rect, p.material, "", key)
	return cost


## Сколько дерева уйдёт на крепь по срезам (оценка до закладки).
func _support_estimate(kind: int, r: Rect2i, mat := "wood", sup := "") -> int:
	var tmp := Project.new()
	tmp.kind = kind
	tmp.rect = r
	tmp.material = mat
	tmp.support_choice = sup
	tmp.support_wood = colony.support_needed(kind, r)
	var n := 0
	for i in tmp.slice_count():
		for c in tmp.slice_cells(i):
			if Mat.is_solid(world.get_mat(c.x, c.y)):
				n += 1
				break
	tmp.needs_support.resize(n)
	return tmp.slice_wood() * n


## Картинки плиток меню стройки: назначение -> мебель.
const ROOM_PICS := {
	RoomType.NONE: "", RoomType.HOME: "home/bed_blue", RoomType.STORAGE: "storage/crate_wood",
	RoomType.GRANARY: "granary/basket_fish", RoomType.FARM: "farm/shoots_3", RoomType.DINING: "dining/table",
	RoomType.HEARTH: "hearth/stone_on", RoomType.HEARTH_BRICK: "hearth/brick_on", RoomType.HEARTH_GAS: "hearth/gas_on", RoomType.LAB: "lab/microscope",
	RoomType.PUMP: "pump/pump_on", RoomType.VENT: "degas/compressor", RoomType.DEGAS: "degas/tank_2",
	RoomType.KILN: "kiln/kiln_on", RoomType.FORGE: "storage/crate_metal", RoomType.GENERATOR: "generator/coal_on",
	RoomType.GAS_GEN: "generator/gas_on", RoomType.OIL_PUMP: "pump/pump_on", RoomType.OIL_TANK: "degas/tank_3",
	RoomType.REFINERY: "lab/still", RoomType.DIESEL_GEN: "generator/coal_on", RoomType.ENRICHMENT: "lab/crystal",
}


## Неизученные инструменты стройки: режим -> почему нельзя.
func _build_tool_locks() -> Dictionary:
	var out := {}
	for pair in [[Hud.Mode.LIFT, "lifts"], [Hud.Mode.CARGO_LIFT, "cargo_lifts"], [Hud.Mode.DRILL, "drill_rig"], [Hud.Mode.DRILL_LIFT, "drill_lift"], [Hud.Mode.PROBE, "geoprobe"]]:
		if not colony.research.has(pair[1]):
			out[pair[0]] = "Сначала изучите «%s» (Наука)" % Research.tech_name(pair[1])
	return out


## Плитки комнат для меню стройки: все виды, неизученные — неактивные с подсказкой.
func _build_room_items() -> Array:
	var order := [RoomType.NONE, RoomType.HOME, RoomType.STORAGE, RoomType.GRANARY, RoomType.FARM, RoomType.DINING,
		RoomType.HEARTH, RoomType.HEARTH_BRICK, RoomType.HEARTH_GAS, RoomType.LAB, RoomType.PUMP, RoomType.VENT, RoomType.DEGAS,
		RoomType.KILN, RoomType.FORGE, RoomType.GENERATOR, RoomType.GAS_GEN,
		RoomType.OIL_PUMP, RoomType.OIL_TANK, RoomType.REFINERY, RoomType.DIESEL_GEN, RoomType.ENRICHMENT, RoomType.LAUNCHPAD]
	# Телепорт — тайна: в меню он появляется, только когда найден рубин.
	if colony.purpose_unlocked(RoomType.TELEPORT):
		order.append(RoomType.TELEPORT)
	var out := []
	for t in order:
		var need: String = RoomType.REQUIRES.get(t, "")
		var ok := colony.purpose_unlocked(t)
		var nm := "Пустая" if t == RoomType.NONE else RoomType.purpose_name(t).replace("Очаг (каменные печи)", "Очаг").replace(
			"Очаг (кирпичные печи)", "Очаг кирпичный").replace("Очаг (газовые котлы)", "Очаг газовый")
		nm = {"Нефтекачалка": "Нефте-\nкачалка", "Нефтехранилище": "Нефте-\nхранилище"}.get(nm, nm)
		var pic: String = ROOM_PICS.get(t, "")
		out.append({"id": t, "name": nm, "tex": "res://assets/furniture/%s.png" % pic if not pic.is_empty() else "",
			"glyph": "rocket" if t == RoomType.LAUNCHPAD else "room", "ok": ok, "why": "%s: сначала изучите «%s» (Наука)" % [nm, Research.tech_name(need)] if not ok else ""})
	return out


func _confirm_pending() -> bool:
	var drill_lift := _pending_material == "drill_lift"
	var launchpad := _pending_kind == Project.Kind.ROOM and hud.room_purpose() == RoomType.LAUNCHPAD
	var err := colony.drill_lift_error(_pending, _dl_dir) if drill_lift \
		else colony.launchpad_place_error(_pending, _pending_material) if launchpad \
		else colony.validate(_pending_kind, _pending, _pending_material)
	if not err.is_empty():
		hud.log_event(err, "warning")
		return false
	var p := colony.create_drill_lift(_pending, _pending_workers, _dl_dir, hud.tool_material(Hud.Mode.DRILL_LIFT)) if drill_lift \
		else colony.create_launchpad(_pending, _pending_workers, _pending_material) if launchpad \
		else colony.create_project(_pending_kind, _pending, _pending_workers, _pending_material)
	if p != null and _pending_kind == Project.Kind.ROOM:
		p.plan_purpose = hud.room_purpose()
		p.support_choice = _pending_support
	_clear_preview()
	if p != null:
		hud.log_event("Заложено: %s, рабочих: %d" % [p.title(), p.workers], "info")
	return p != null


func _clear_preview() -> void:
	world_view.structures.preview = Rect2i()
	hud.hide_info()


# --- Информация -------------------------------------------------------------------

func _cell_spec(c: Vector2i) -> Dictionary:
	var gen := world.gen
	var surf := gen.surface_y(c.x)
	var depth := c.y - surf
	var rows := []
	var title := gen.zone_name(c.x, c.y)
	var sub := ("высота %s м" % Fmt.int_spaced(-c.y)) if depth < 0 else ("глубина %s м" % Fmt.int_spaced(depth))
	if depth < 0 and world.get_mat(c.x, c.y) == Mat.WATER:
		var lake := gen.lake_at(c.x)
		title = "Озеро"
		rows.append({"type": "chips", "items": [["", "ширина ~%d м" % (int(lake.get("w", 0)) * 2)],
			["", "рыбы ~%d из %d" % [int(colony.fish_in(lake)), int(Colony.fish_max(lake))]]]})
		rows.append({"type": "text", "text": "Рыбу не видно. Для рыбалки постройте мостик или пристань («Стройка» → «Мост»), с берега ловят медленнее."})
	var f := world.feature_at(c.x)
	if depth < 0 and depth >= -8 and f != WorldGen.FEATURE_NONE:
		match f:
			WorldGen.FEATURE_TREE:
				title = "Дерево"
				rows.append(_progress("Рост", world.growth(c.x)))
				rows.append({"type": "resources", "label": "Даст", "items": [["wood", colony.feature_yield(c.x)[1], -1, true]]})
			WorldGen.FEATURE_BUSH:
				title = "Куст с ягодами"
				rows.append(_progress("Ягоды", world.berries(c.x) / WorldData.BUSH_BERRIES,
					"%d из %d" % [floori(world.berries(c.x)), int(WorldData.BUSH_BERRIES)], Color(0.85, 0.3, 0.35)))
				rows.append({"type": "text", "text": "Ягоды отрастают. Голодные гаврики едят прямо с куста."})
			WorldGen.FEATURE_BOULDER:
				title = "Валун"
				rows.append({"type": "resources", "label": "Даст", "items": [["stone", colony.feature_yield(c.x)[1], -1, true]]})
	if depth >= 0:
		if not world.is_revealed(c.x, c.y):
			title = "Неизвестно"
			rows.append({"type": "text", "text": "Что здесь, узнаем, когда раскопаем соседнюю клетку."})
		elif world.is_dug(c.x, c.y):
			title = "Выработка"
			rows.append({"type": "text", "text": "Раньше здесь был(а): " + Mat.name_of(world.get_natural_mat(c.x, c.y)).to_lower()})
		else:
			var m := world.get_mat(c.x, c.y)
			title = Mat.name_of(m)
			if Mat.is_diggable(m):
				var key := Mat.resource(m)
				if not key.is_empty():
					rows.append({"type": "resources", "label": "Добыча", "items": [[key, 1, -1, true]]})
				rows.append({"type": "chips", "items": [
					["", "%s кг/м³" % Fmt.int_spaced(int(Mat.density(m)))],
					["", "прочность %s МПа" % str(Mat.strength(m))],
					["", "копать ~" + Fmt.duration(colony.dig_time(c))]]})
	rows.append({"type": "text", "text": _env_text(c)})
	return {"title": title, "subtitle": sub, "rows": rows}


func _env_text(c: Vector2i, temperature := true) -> String:
	var surf := world.gen.surface_y(c.x)
	var t := "%d кПа · кислород %d%%" % [roundi(Env.pressure(c.y, surf)),
		roundi(world.gen.oxygen_ratio(c.y, surf) * 100.0)]
	if temperature:
		t = "%d °C · " % roundi(colony.elements.temperature(c)) + t
	var g := colony.elements.gas_at(c)
	if g >= Elements.GAS_MIN:
		t += " · метан %d%%%s" % [roundi(g * 100.0), " — взрывоопасно!" if g >= Elements.GAS_EXPLOSIVE else ""]
	return t


func _update_science_badge() -> void:
	hud.set_science_available(colony.research.can_choose_next() and not colony.rooms_of(RoomType.LAB).is_empty())


func _update_status() -> void:
	var boost_world := universe.reward_boost_world()
	var bonus := ""
	if not boost_world.is_empty():
		var boost := (boost_world["colony"] as Colony).reward_boost
		bonus = "%s ×2 · %s" % [RewardBoost.TITLES[boost.kind], boost.time_text(boost.remaining)]
		if boost_world["planet"] != _planet:
			bonus += " · " + Planet.planet_name(boost_world["planet"])
	hud.set_status(bonus)
	hud.set_rewards_available(_can_offer_rewards() and colony.projects.any(func(p: Project) -> bool:
		return not p.paused and colony.reward_kind(p) != RewardBoost.Kind.NONE))
	hud.set_ad_privacy_visible(_rewarded_ads.privacy_required)
	_update_science_badge()
	var hungry := colony.starving_count()
	hud.set_resources(colony.inventory, colony.units.size(), hungry, colony.power_made, colony.power_used,
		colony.research.has("electricity"))
	hud.set_room_materials(colony.available_materials())
	hud.set_tool_materials({Hud.Mode.TUNNEL: colony.materials_for(Project.Kind.TUNNEL), Hud.Mode.MINE: colony.materials_for(Project.Kind.MINE),
		Hud.Mode.LIFT: colony.materials_for(Project.Kind.LIFT), Hud.Mode.CARGO_LIFT: colony.materials_for(Project.Kind.LIFT),
		Hud.Mode.DRILL: colony.materials_for(Project.Kind.DRILL), Hud.Mode.DRILL_LIFT: colony.materials_for(Project.Kind.DRILL), Hud.Mode.PROBE: colony.materials_for(Project.Kind.PROBE)})
	var space := universe.worlds.size() > 1 or not universe.flights.is_empty()
	for e in universe.worlds:
		space = space or (e["colony"] as Colony).research.has("rocketry")
	hud.set_worlds_visible(space)
	if _planet != "earth":
		var s := world.gen.surface_y(colony.home.x)
		hud.set_date("%s · %s · %+d °C снаружи" % [Planet.planet_name(_planet), colony.date_text().split(" · ")[0],
			roundi(world.gen.temperature(s - 1, s))], "")
	else:
		hud.set_date("%s · %+d °C" % [colony.date_text(), roundi(Env.SURFACE_TEMP + colony.season_delta())], _weather_icon())


## Камера не уходит дальше разведанного: по бокам — куда доходили гаврики,
## вниз — до самых глубоких работ или открытой породы, вверх — чуть выше самых высоких построек.
func _clamp_camera() -> void:
	var o := Vector2(world_view.origin)
	var t := ChunkView.TILE
	var min_x := (colony.explored_min - 4 - o.x) * t
	var max_x := (colony.explored_max + 5 - o.x) * t
	var min_y := (mini(colony.highest_y, colony.home.y) - 40 - o.y) * t
	# Вниз — и до самого глубокого открытого (зонд геоскважины, обзор бура, пещеры).
	var max_y := (maxi(maxi(colony.deepest_y, world.deepest_seen), colony.home.y) + 14 - o.y) * t
	camera.position = Vector2(clampf(camera.position.x, min_x, max_x), clampf(camera.position.y, min_y, max_y))


## Значок у даты. Погоды в игре пока нет — значок по времени суток и сезону
## (зимой идёт снег, как в SeasonFx); дождь, гроза и туман — на будущее.
func _weather_icon() -> String:
	if colony.daylight() < 0.3:
		return "moon"
	match colony.season():
		Colony.Season.WINTER:
			return "snow"
		Colony.Season.AUTUMN:
			return "cloud"
		Colony.Season.SPRING:
			return "sun_cloud"
	return "sun"


func _update_sky(delta := 0.0) -> void:
	var half_h := get_viewport_rect().size.y * 0.5 / camera.zoom.y
	var top_y := world_view.origin.y + (camera.position.y - half_h) / ChunkView.TILE
	var bottom_y := world_view.origin.y + (camera.position.y + half_h) / ChunkView.TILE
	var m := _sky.material as ShaderMaterial
	m.set_shader_parameter("alt_top", -top_y)
	m.set_shader_parameter("alt_bottom", -bottom_y)
	var light := colony.daylight()
	m.set_shader_parameter("daylight", light)
	var month := colony.calendar_month()
	if _planet == "earth":
		_update_season_sky(month)
	m.set_shader_parameter("cam_x", world_view.origin.x + camera.position.x / ChunkView.TILE)
	m.set_shader_parameter("view_w", get_viewport_rect().size.x / camera.zoom.x / ChunkView.TILE)
	# Фон стоит на самой низкой земле в кадре (с запасом по краям), иначе там, где
	# поверхность ниже базы, под холмами пусто. Сдвиг плавный, чтобы фон не прыгал.
	var view_w: float = get_viewport_rect().size.x / camera.zoom.x / ChunkView.TILE
	var cx: float = world_view.origin.x + camera.position.x / ChunkView.TILE
	var low := world.gen.land_y(int(cx))
	var x := int(cx - view_w * 0.6)
	while x <= int(cx + view_w * 0.6):
		low = maxi(low, world.gen.land_y(x))
		x += 3
	# Фон подстраивается, только пока камера движется (быстро, но без рывка): остановились —
	# фон стоит, а не доезжает ещё секунду-две.
	var cam_now := Vector3(camera.position.x, camera.position.y, camera.zoom.x)
	var moving := cam_now != _sky_cam
	_sky_cam = cam_now
	if is_nan(_sky_ground) or delta <= 0.0:
		_sky_ground = low
	elif moving:
		_sky_ground = lerpf(_sky_ground, low, 1.0 - exp(-delta * 8.0))
	m.set_shader_parameter("ground_alt", -_sky_ground)
	world_view.set_season(colony.is_winter(), month)
	# Ночью мир чуть темнее.
	_night.color = Color(0.62, 0.66, 0.85).lerp(Color.WHITE, light)
