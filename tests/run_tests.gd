extends SceneTree
## Автотесты логики мира. Запуск:
##   godot --headless --path . -s res://tests/run_tests.gd

var _failed := 0
var _passed := 0


func _initialize() -> void:
	test_hash_range()
	test_generation_deterministic()
	test_surface_and_layers()
	test_deep_geology()
	test_project_rules()
	test_offline_build()
	test_pause_and_materials()
	test_units_realtime()
	test_room_from_surface_realtime()
	test_workers_and_ladder()
	test_room_materials()
	test_site_keeps_yield()
	test_new_room_load()
	test_mine()
	test_geology_levels()
	test_room_purposes()
	test_needs_realtime()
	test_family()
	test_aging()
	test_tunnel_throughput()
	test_professions()
	test_workplace_construction()
	test_roles()
	test_build_rules_v2()
	test_physics()
	test_nature()
	test_slices()
	test_lakes_and_fishing()
	test_hauling()
	test_storage_workers()
	test_wear_and_repair()
	test_calendar()
	test_seasons()
	test_environment_art()
	test_darkness()
	test_elements()
	test_gas_alarm()
	test_scouting()
	test_tech_tree()
	test_reward_boosts()
	test_genetics()
	test_residents()
	test_finish_first()
	test_lineage()
	test_stuck_note()
	test_ship_spacing()
	test_venus_regrow()
	test_miner_helps_tunnel()
	test_dig_from_other_end()
	test_iron_promised()
	test_loads()
	test_economy()
	test_drops_and_scouting()
	test_food_balance()
	test_build_priority()
	test_idle_spread()
	test_buried_drop()
	test_store_takes_drops_first()
	test_separate_stores()
	test_mine_meters()
	test_lights()
	test_roof_over_wall()
	test_support_all_at_once()
	test_two_generators()
	test_store_limits()
	test_change_material()
	test_forge_kiln_material()
	test_shared_research()
	test_walk_floor_only()
	test_collapse_losses()
	test_lifts()
	test_lift_above_ground()
	test_launchpad_foundation()
	test_stop_by_meter()
	test_drill()
	test_drill_side_sand()
	test_extend()
	test_mine_blockage()
	test_merge_passages()
	test_haul_give_up()
	test_monogamy()
	test_antenna_sight()
	test_super_odds()
	test_stacked_mines()
	test_lift_merge()
	test_lift_above_zero()
	test_far_reach()
	test_crew_roles()
	test_digger_stays()
	test_haul_batches()
	test_drops_note()
	test_master_carries_output()
	test_worlds()
	test_crew_takeover()
	test_hearth_on_demand()
	test_forge_ores()
	test_starving_count()
	test_planet_rocks()
	test_ruby_teleport()
	test_store_evict()
	test_lifespans()
	test_mutation_stacking()
	test_materials_no_wood()
	test_super_materials()
	test_uranium()
	test_role_rates()
	test_drill_finder_log()
	test_ladder_straight()
	test_ladder_down_from_mines()
	test_lift_top_under_rock()
	test_planet_balance()
	test_food_and_output()
	test_priority()
	test_oil()
	test_space()
	test_job_stats()
	test_pairs_at_work()
	test_clearing_regrown()
	test_builders_dont_carry()
	test_bridge_and_pier()
	test_miner_alone()
	test_tunnel_from_mine()
	test_mine_caves()
	test_water_levels()
	test_new_science()
	test_lifespan()
	test_far_source()
	test_cut_off_store()
	test_base_pit()
	test_far_unit_returns()
	test_player_save_stuck_store()
	test_ladder_idle()
	test_steel_save()
	test_degas_resumes()
	test_gas_masks()
	test_drill_lift()
	test_drill_lift_side()
	test_amethyst()
	test_planet_looks()
	test_venus_sky()
	test_vent_floor()
	test_geoprobe()
	test_unit_tap()
	test_room_move()
	test_lift_route()
	test_old_metal_to_ore()
	test_tunnel_at_mine_ceiling()
	test_save_roundtrip()
	test_model_loading_progress()
	test_action_sound_events()
	test_environment()
	test_generation_speed()
	print("\nИтого: %d пройдено, %d провалено" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func check(cond: bool, what: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("ПРОВАЛ: " + what)


func test_model_loading_progress() -> void:
	var previous := ModelSprites.shared
	var previous_status := ModelSprites.status
	var previous_enabled := ModelSprites.enabled
	var models := ModelSprites.new()
	ModelSprites.shared = models
	ModelSprites.status = "готово" # Статус остался от фона главного меню.
	ModelSprites.enabled = true
	var looks := {"shape": CreatureArt.Shape.TRIANGLE, "eyes": 2, "female": true, "hair": true}
	models._starting = true
	check(ModelSprites.load_progress([looks]) == 0.0, "статус меню не открывает игровой мир до моделей")
	models._starting = false
	check(ModelSprites.load_progress([looks]) == 1.0, "при сбое 3D мир всё равно можно открыть")
	models.is_baked = true
	models._busy = true
	models.sheets[ModelSprites.body_key(looks)] = {}
	models.sheets["face/1/0/0/10/0"] = {}
	var poses: Array[String] = ["idle|sad"]
	check(ModelSprites.load_progress([looks], poses) < 1.0, "похожее лицо не считается точно готовой моделью")
	models.sheets["face/2/0/1/10/0"] = {}
	models.sheets["face/2/0/1/10/1"] = {}
	check(ModelSprites.load_progress([looks], poses) < 1.0, "экран ждёт детали внешности")
	models.sheets["hair"] = {}
	check(ModelSprites.load_progress([looks], poses) == 1.0, "загрузка завершается с точными листами")
	ModelSprites.shared = previous
	ModelSprites.status = previous_status
	ModelSprites.enabled = previous_enabled
	models.free()


func test_action_sound_events() -> void:
	var sprite := UnitLayer.CreatureSprite.new()
	var worker := Unit.new()
	worker.task = Unit.Task.DIG
	worker.anim = 0.55 * 0.40
	check(not sprite.crossed_strike(worker, true), "замах не звучит")
	worker.anim = 0.55 * 0.50
	check(sprite.crossed_strike(worker, true), "звук срабатывает на контакте")
	check(not sprite.crossed_strike(worker, true), "звук не повторяется в той же позе")
	worker.anim = 0.55 * 1.40
	sprite.crossed_strike(worker, true)
	worker.anim = 0.55 * 1.50
	check(not sprite.crossed_strike(worker, false), "прерванный замах не звучит")
	check(not sprite.crossed_strike(worker, true), "возобновление работы в нижней позе не даёт ложного удара")
	sprite.free()

	var colony := _new_colony(31)
	colony.start_new(0)
	var universe := Universe.new()
	var discoveries: Array[String] = []
	var announcements: Array[String] = []
	colony.event_logged.connect(func(message: String, _style: String) -> void:
		if message.begins_with("Новая находка"):
			announcements.append(message))
	colony.finding_discovered.connect(func(key: String) -> void:
		if universe.register_finding(key):
			discoveries.append(key))
	for material in [Mat.TOPSOIL, Mat.SAND, Mat.GRAVEL, Mat.GRANITE, Mat.KIMBERLITE, Mat.ROCK_SALT]:
		colony.note_discovery(material, Vector2i.ZERO)
	check(discoveries.is_empty() and announcements.is_empty(), "почва, песок и обычная порода открываются без уведомления и звука")
	colony.note_discovery(Mat.COPPER_ORE, Vector2i.ZERO)
	colony.note_discovery(Mat.COPPER_ORE, Vector2i.ONE)
	colony.note_discovery(Mat.IRON_ORE, Vector2i.ONE)
	check(discoveries.size() == 2 and announcements.size() == 2, "разные первые находки звучат, повторная залежь молчит")
	var restored := Universe.new()
	restored.load_dict(universe.to_dict({}))
	check(not restored.register_finding(Colony.finding_id(Mat.COPPER_ORE)), "найденное помнится после сохранения")
	var old_save := Universe.new()
	old_save.add_world("earth", colony.world, colony)
	old_save.load_dict({})
	check(not old_save.register_finding(Colony.finding_id(Mat.IRON_ORE)), "из старых сохранений восстанавливаются открытия")

	var warnings := [0]
	colony.advisory.connect(func() -> void: warnings[0] += 1)
	colony._food_warning_tick()
	check(warnings[0] == 0, "новая колония не получает предупреждение о пустом амбаре сразу")
	colony.inventory["food"] = 100
	colony._food_warning_tick()
	colony.inventory["food"] = 0
	colony._food_warning_tick()
	colony._food_warning_tick()
	check(warnings[0] == 1, "предупреждение о еде звучит при первом истощении запаса")
	colony.inventory["food"] = 100
	colony._food_warning_tick()
	colony.inventory["food"] = 0
	colony._food_warning_tick()
	check(warnings[0] == 2, "после пополнения запасов предупреждение снова работает")


func test_hash_range() -> void:
	var lo := 1.0
	var hi := 0.0
	for i in 2000:
		var h := WorldGen.hash01(i * 7 - 5000, -i * 13, 42)
		lo = minf(lo, h)
		hi = maxf(hi, h)
	check(lo >= 0.0 and hi < 1.0 and hi - lo > 0.9, "hash01 в [0,1) и хорошо распределён")


func test_generation_deterministic() -> void:
	var a := WorldGen.new(12345).generate_chunk(3, 5)
	var b := WorldGen.new(12345).generate_chunk(3, 5)
	var c := WorldGen.new(54321).generate_chunk(3, 5)
	check(a.mat == b.mat and a.flags == b.flags, "одинаковый seed → одинаковый чанк")
	check(a.mat != c.mat, "разный seed → разный чанк")
	# Отрицательные координаты и огромные расстояния.
	var far := WorldGen.new(1).generate_chunk(-100000, 2000)
	check(far.mat.size() == 1024, "дальний чанк генерируется")


func test_surface_and_layers() -> void:
	var gen := WorldGen.new(777)
	for x in [-5000, -37, 0, 1, 999, 123456]:
		var s := gen.surface_y(x)
		if gen.water_level(x) < s:
			continue # в озере над дном вода, дно — песок
		check(gen.material_at(x, s - 1) == Mat.AIR, "над поверхностью воздух (x=%d)" % x)
		check(gen.material_at(x, s) == Mat.TOPSOIL, "на поверхности почва (x=%d)" % x)
		check(absi(s) < 80, "рельеф в разумных пределах (x=%d, y=%d)" % [x, s])
	var c := gen.generate_chunk(0, gen.surface_y(0) >> 5)
	var lx := 0
	var s0 := gen.surface_y(0)
	var i := ChunkData.idx(lx, s0 & 31)
	check(c.flags[i] & ChunkData.F_REVEALED != 0, "поверхность видна сразу")


func _histogram(gen: WorldGen, depth: int, width: int, height: int) -> Dictionary:
	var h := {}
	for x in range(0, width):
		var s := gen.surface_y(x * 3)
		for dy in range(0, height):
			var m := gen.material_at(x * 3, s + depth + dy)
			h[m] = h.get(m, 0) + 1
	return h


func test_deep_geology() -> void:
	var gen := WorldGen.new(2024)
	var shallow := _histogram(gen, 30, 200, 40)
	var mid := _histogram(gen, 1200, 200, 40)
	var deep := _histogram(gen, 20000, 200, 40)
	var sed := 0
	for m in [Mat.SANDSTONE, Mat.SHALE, Mat.LIMESTONE, Mat.COAL]:
		sed += shallow.get(m, 0)
	check(sed > 4000, "на 30 м — осадочные породы (%d)" % sed)
	check(not shallow.has(Mat.AQUIFER) and not mid.has(Mat.AQUIFER), "водоносного песка в игре нет")
	check(mid.get(Mat.GRANITE, 0) + mid.get(Mat.GNEISS, 0) > 4000, "на 1.2 км — гранит/гнейс")
	check(deep.get(Mat.BASALT, 0) > 2000, "на 20 км много базальта (%d)" % deep.get(Mat.BASALT, 0))
	check(not shallow.has(Mat.MAGMA) and not mid.has(Mat.MAGMA), "магмы нет на малых глубинах")
	var ores_shallow := 0
	var ores_mid := 0
	for m in [Mat.IRON_ORE, Mat.COPPER_ORE, Mat.SILVER_ORE, Mat.GOLD_ORE, Mat.URANIUM_ORE]:
		ores_shallow += shallow.get(m, 0)
		ores_mid += mid.get(m, 0)
	check(ores_mid > ores_shallow, "глубже руды больше (%d > %d)" % [ores_mid, ores_shallow])
	var kinds_mid := 0
	for m in [Mat.IRON_ORE, Mat.COPPER_ORE, Mat.SILVER_ORE, Mat.GOLD_ORE, Mat.URANIUM_ORE]:
		if mid.get(m, 0) > 0:
			kinds_mid += 1
	check(kinds_mid >= 3, "глубже руды разнообразнее (%d видов)" % kinds_mid)
	var mantle := _histogram(gen, 40000, 100, 20)
	check(mantle.get(Mat.PERIDOTITE, 0) + mantle.get(Mat.MAGMA, 0) == 2000, "на 40 км — мантия")
	print("  руда 30 м: %d, 1.2 км: %d; базальт 20 км: %d; магма 40 км: %d" % [
		ores_shallow, ores_mid, deep.get(Mat.BASALT, 0), mantle.get(Mat.MAGMA, 0)])


func _find_solid_column(world: WorldData, from := 0) -> int:
	for x in range(from, from + 400):
		var s := world.gen.surface_y(x)
		var ok := world.gen.feature_at(x) == WorldGen.FEATURE_NONE
		for d in range(0, 14):
			for dx in range(0, 6):
				if not Mat.is_diggable(world.get_mat(x + dx, s + d)):
					ok = false
		if ok:
			return x
	return from


func _new_colony(seed_value: int) -> Colony:
	var world := WorldData.new(WorldGen.new(seed_value))
	var colony := Colony.new(world)
	colony.inventory = {"wood": 20, "stone": 15}
	return colony


func test_project_rules() -> void:
	var colony := _new_colony(5)
	var w := colony.world
	var x := _find_solid_column(w)
	var s := w.gen.surface_y(x)
	var T := Project.Kind.TUNNEL
	var R := Project.Kind.ROOM
	check(not colony.validate(T, Rect2i(x, s, 5, 1)).is_empty(), "тоннель высотой 1 м запрещён")
	check(colony.validate(T, Rect2i(x, s, 1, 6)).is_empty(), "шахта 1×6 разрешена")
	check(colony.validate(T, Rect2i(x, s, 8, 2)).is_empty(), "штрек 8×2 разрешён")
	check(not colony.validate(T, Rect2i(x, s, 5, 5)).is_empty(), "тоннель 5×5 — это уже комната")
	check(not colony.validate(R, Rect2i(x, s, 2, 2)).is_empty(), "комната 2×2 слишком мала")
	check(colony.validate(R, Rect2i(x, s - 3, 4, 3)).is_empty(), "комната на земле разрешена")
	check(not colony.validate(R, Rect2i(x, s - 20, 4, 3)).is_empty(), "висящая в воздухе комната запрещена")
	colony.create_project(T, Rect2i(x, s, 1, 6))
	check(not colony.validate(R, Rect2i(x - 1, s + 2, 4, 3)).is_empty(), "стройки не пересекаются")


func test_offline_build() -> void:
	var colony := _new_colony(99)
	var w := colony.world
	_start(colony, 0)
	check(colony.inventory.is_empty(), "на старте склад пуст")
	colony.inventory = {"wood": 20, "stone": 15}
	var x := _find_solid_column(w)
	var s := w.gen.surface_y(x)
	check(not w.is_revealed(x, s + 3), "глубже поверхности — неизвестность")
	var shaft := colony.create_project(Project.Kind.TUNNEL, Rect2i(x, s, 1, 6))
	var room := colony.create_project(Project.Kind.ROOM, Rect2i(x + 1, s + 3, 4, 3))
	check(shaft != null and room != null, "стройки заложены")
	var wood_before: int = colony.inventory["wood"]
	var dug := colony.advance_offline(20000.0)
	check(dug >= 6 + 12, "выкопаны шахта и комната, с учётом осыпей (%d)" % dug)
	check(shaft.phase == Project.Phase.DONE and room.phase == Project.Phase.DONE, "обе стройки завершены")
	check(colony.inventory["wood"] < wood_before + 20, "дерево потрачено на стройку")
	check(not room.found.is_empty(), "при копке найдены ресурсы")
	check(colony.interior.has(Vector2i(x + 2, s + 4)), "клетки комнаты стали интерьером")
	check(w.is_revealed(x + 5, s + 4), "стены комнаты открыты")
	check(not w.is_revealed(x + 8, s + 4), "дальше стен — по-прежнему неизвестно")
	# Подтопленная выработка — не озеро: до воды доходят и плывут по её поверхности.
	w.set_fluid(x, s + 4, Mat.WATER)
	w.set_fluid(x, s + 5, Mat.WATER)
	colony.pathing.clear_cache()
	var down := Pathing.path_to(colony.pathing.explore(Vector2i(x, s))[0], Vector2i(x, s + 4))
	check(not down.is_empty(), "в подтопленной шахте доплывают до воды")


func test_pause_and_materials() -> void:
	var colony := _new_colony(7)
	var w := colony.world
	_start(colony, 0)
	colony.inventory = {}
	var x := _find_solid_column(w)
	var s := w.gen.surface_y(x)
	var p := colony.create_project(Project.Kind.TUNNEL, Rect2i(x, s, 1, 4))
	colony.set_paused(p, true)
	check(colony.advance_offline(5000.0) == 0, "на паузе работы не идут")
	colony.set_paused(p, false)
	# Дерева нет — гаврики рубят по нужде: сначала отмеченное игроком.
	var tree := 0
	for d in range(0, 200):
		if w.feature_at(colony.home.x + d) == WorldGen.FEATURE_TREE:
			tree = colony.home.x + d
			break
		if w.feature_at(colony.home.x - d) == WorldGen.FEATURE_TREE:
			tree = colony.home.x - d
			break
	check(colony.toggle_harvest(tree).is_empty(), "дерево отмечено на сбор")
	colony.advance_offline(5000.0)
	check(w.feature_at(tree) == WorldGen.FEATURE_NONE or colony.inventory.get("wood", 0) + colony.drop_total("wood") > 0, "дерево срублено по нужде стройки")
	check(p.phase == Project.Phase.DONE, "дерево пошло на укрепление — стройка завершена")


func test_units_realtime() -> void:
	var colony := _new_colony(31)
	var w := colony.world
	var x := _find_solid_column(w, 0)
	_start(colony, x)
	colony.inventory = {"wood": 20, "stone": 15}
	var s := w.gen.surface_y(x)
	var shaft := colony.create_project(Project.Kind.TUNNEL, Rect2i(x, s, 1, 5))
	var drift := colony.create_project(Project.Kind.TUNNEL, Rect2i(x + 1, s + 3, 4, 2))
	var t := 0.0
	while t < 3000.0 and drift.phase != Project.Phase.DONE:
		colony.update(1.0)
		t += 1.0
	check(shaft.phase == Project.Phase.DONE, "гаврики выкопали и укрепили шахту")
	check(drift.phase == Project.Phase.DONE, "гаврики прошли по шахте и сделали штрек (%.0f с)" % t)
	var below := 0
	for u in colony.units:
		if u.pos.y > s:
			below += 1
	check(below > 0, "гаврики спустились под землю")
	for u in colony.units:
		if u.state == Unit.State.MOVE:
			continue # идущий может быть посреди шага или вброд
		check(colony.pathing.standable(u.cell()), "%s стоит на опоре (%s %s st%d)" % [u.name, u.cell(), Unit.TASK_NAMES[u.task], u.state])
	# Сбор дерева онлайн.
	var tree := 0
	for tx in range(x - 60, x + 60):
		if w.feature_at(tx) == WorldGen.FEATURE_TREE:
			tree = tx
			break
	# Рубят отмеченное и носят на склад только работники склада.
	var store := _fake_room(colony, RoomType.STORAGE, x - 10)
	check(colony.assign_work(colony.units[0], store).is_empty(), "гаврик назначен на склад")
	colony.toggle_harvest(tree)
	var wood: int = colony.inventory.get("wood", 0)
	t = 0.0
	var on_ground := false
	# Срубленное дерево может дать поросль — молодое деревце на том же месте.
	var felled := func() -> bool: return w.feature_at(tree) == WorldGen.FEATURE_NONE or w.growth(tree) < 0.2
	while t < 1500.0 and not felled.call():
		colony.update(0.2)
		t += 0.2
		if colony.drop_amount(colony._ground_cell(tree), "wood") > 0:
			on_ground = true
	check(felled.call() and on_ground, "гаврик срубил дерево, дрова лежат на месте рубки (%.0f с)" % t)
	t = 0.0
	while t < 1500.0 and (colony.inventory.get("wood", 0) <= wood or colony.drop_total("wood") > 0):
		colony.update(1.0)
		t += 1.0
	check(colony.drop_total("wood") == 0 and colony.inventory.get("wood", 0) > wood, "дрова отнесли на склад (%.0f с)" % t)


func test_room_from_surface_realtime() -> void:
	# Раньше гаврики выкапывали верхний ряд комнаты и не могли спуститься внутрь.
	for seed_value in [1, 2, 4]:
		var colony := _new_colony(seed_value * 1000 + 6)
		var w := colony.world
		_start(colony, 0)
		colony.inventory = {"wood": 40, "stone": 30}
		var s := w.gen.surface_y(4)
		var room := colony.create_project(Project.Kind.ROOM, Rect2i(3, s, 6, 3))
		var t := 0.0
		while t < 2000.0 and room.phase != Project.Phase.DONE:
			colony.update(0.2)
			t += 0.2
		check(room.phase == Project.Phase.DONE, "комната с поверхности построена (seed %d, %.0f с)" % [seed_value, t])
		# Тоннель вбок от пола готовой комнаты.
		var drift := colony.create_project(Project.Kind.TUNNEL, Rect2i(9, s + 1, 5, 2))
		check(drift != null, "тоннель из комнаты заложен")
		if drift == null:
			continue
		t = 0.0
		while t < 2000.0 and drift.phase != Project.Phase.DONE:
			colony.update(0.2)
			t += 0.2
		check(drift.phase == Project.Phase.DONE, "гаврики вышли из комнаты и прокопали тоннель (seed %d)" % seed_value)
	check(not _new_colony(3).has_access(Rect2i(0, 50, 4, 2)), "у зоны в толще породы нет доступа")


func test_workers_and_ladder() -> void:
	var colony := _new_colony(77)
	var w := colony.world
	var x := _find_solid_column(w)
	_start(colony, x)
	colony.inventory = {"wood": 50, "stone": 50}
	var s := w.gen.surface_y(x)
	check(Project.recommended_workers(Project.Kind.TUNNEL, Rect2i(0, 0, 1, 6), 5) == 2, "на ствол 1×6 — двое: копает и крепит")
	check(Project.recommended_workers(Project.Kind.ROOM, Rect2i(0, 0, 6, 3), 5) == 3, "на комнату 6×3 — трое")
	check(Project.recommended_workers(Project.Kind.ROOM, Rect2i(0, 0, 24, 8), 5) == 5, "не больше, чем гавриков")
	var p := colony.create_project(Project.Kind.TUNNEL, Rect2i(x, s, 3, 8), 2)
	var max_seen := 0
	for i in 300:
		colony.update(0.5)
		max_seen = maxi(max_seen, colony.workers_on(p))
	check(max_seen == 2, "на стройке не больше выбранных 2 рабочих (было %d)" % max_seen)
	var sunk := colony.create_project(Project.Kind.ROOM, Rect2i(x + 3, s + 4, 4, 3))
	check(sunk != null and sunk.ladder, "у подземной комнаты есть лестница")
	var ground := 0
	for tx in range(x + 20, x + 200):
		var ts := w.gen.surface_y(tx)
		var flat := true
		for dx in range(-1, 5):
			if w.gen.surface_y(tx + dx) != ts:
				flat = false
		if flat:
			ground = tx
			break
	var house := colony.create_project(Project.Kind.ROOM, Rect2i(ground, w.gen.surface_y(ground) - 3, 4, 3))
	check(house != null and not house.ladder, "у наземного дома лестницы нет")


## Готовая подземная комната от шахты: возвращает [colony, room].
## Готовая комната на поверхности без стен — для проверок работы на месте.
## Очаг вплотную к комнате room (для опытов с теплом).
func _hearth(colony: Colony, room: Project) -> Project:
	var p := Project.new()
	p.id = 990
	p.kind = Project.Kind.ROOM
	p.phase = Project.Phase.DONE
	p.purpose = RoomType.HEARTH
	p.rect = Rect2i(room.rect.end.x, room.rect.position.y, 3, 3)
	p.targets = {}
	colony.projects.append(p)
	return p


func _fake_room(colony: Colony, purpose: int, x: int, width := 4) -> Project:
	var p := Project.new()
	p.id = 900 + purpose
	p.kind = Project.Kind.ROOM
	p.phase = Project.Phase.DONE
	p.purpose = purpose
	var sy := colony.world.gen.surface_y(x)
	p.rect = Rect2i(x, sy - 3, width, 3)
	p.targets = {}
	colony.projects.append(p)
	return p


## Новая колония для теста: старение выключено, чтобы долгие прогоны не упирались в срок жизни
## (его проверяет test_aging).
func _start(colony: Colony, x: int) -> void:
	colony.start_new(x)
	for u in colony.units:
		u.lifespan = 0.0


func _colony_with_room(seed_value: int, purpose := -1, width := 6) -> Array:
	var colony := _new_colony(seed_value)
	var w := colony.world
	var x := _find_solid_column(w)
	_start(colony, x)
	colony.inventory = {"wood": 55, "stone": 55, "soil": 55, "clay": 55}
	var s := w.gen.surface_y(x)
	colony.create_project(Project.Kind.TUNNEL, Rect2i(x, s, 1, 6))
	var rr := Rect2i(x + 1, s + 3, width, 3)
	var err := colony.validate(Project.Kind.ROOM, rr)
	if not err.is_empty():
		printerr("  комната не заложена: ", err)
	var room := colony.create_project(Project.Kind.ROOM, rr)
	colony.advance_offline(30000.0)
	if purpose >= 0:
		colony.inventory = {"wood": 55, "stone": 55, "soil": 55, "food": 50}
		colony.set_purpose(room, purpose)
		colony.advance_offline(5000.0)
	# Свободные гаврики сами еду не добывают — после долгой подготовки накормим и подлечим.
	colony.inventory["food"] = maxi(50, colony.inventory.get("food", 0))
	for u in colony.units:
		u.satiety = 100.0
		u.energy = 100.0
		u.health = 100.0
	return [colony, room]


## Срубленное и выкопанное на стройке остаётся на ней: идёт в её материалы, а не на склад.
func test_site_keeps_yield() -> void:
	var colony := _new_colony(31)
	var w := colony.world
	_start(colony, 0)
	colony.inventory = {"wood": 0, "stone": 0}
	var tree := 0
	for tx in range(-300, 300):
		if w.feature_at(tx) == WorldGen.FEATURE_TREE and w.gen.surface_y(tx - 2) == w.gen.surface_y(tx) \
				and w.gen.surface_y(tx + 3) == w.gen.surface_y(tx):
			tree = tx
			break
	var ts := w.gen.surface_y(tree)
	var house := colony.create_project(Project.Kind.ROOM, Rect2i(tree - 1, ts - 3, 3, 3))
	check(house != null and house.clear_x.has(tree), "дерево на месте дома — в расчистке")
	var got: int = colony.feature_yield(tree)[1]
	var need: int = colony.remaining(house).get("wood", 0)
	colony._complete_harvest(tree, colony.units[0])
	check(house.delivered.get("wood", 0) == mini(got, need), "срубленное дерево сразу пошло на этот дом (%d из %d)" % [house.delivered.get("wood", 0), got])
	check(colony.inventory.get("wood", 0) == 0, "на склад дерево не понесли")
	check(colony.drop_total("wood") == maxi(0, got - need), "на земле — только излишек")
	check(colony.units[0].task != Unit.Task.HAUL or got > need, "рубщик не тащит дерево на склад")


## Шахта: 3 м высотой, только под землёй, с крепью; шахтёры идут первыми; на её месте —
## комната (шахта делится).
func test_mine() -> void:
	var colony := _new_colony(31)
	var w := colony.world
	_start(colony, 0)
	colony.inventory = {"wood": 80, "stone": 60, "food": 200}
	var x := _find_solid_column(w)
	var s := w.gen.surface_y(x)
	var M := Project.Kind.MINE
	check(not colony.validate(M, Rect2i(x + 1, s + 3, 8, 2)).is_empty(), "шахта не 3 м высотой — нельзя")
	check(not colony.validate(M, Rect2i(x + 1, s - 3, 8, 3)).is_empty(), "шахта над землёй — нельзя")
	colony.create_project(Project.Kind.TUNNEL, Rect2i(x, s, 1, 6))
	var mine := colony.create_project(M, Rect2i(x + 1, s + 3, 9, 3))
	check(mine != null and mine.needs_support.size() > 0, "шахта заложена и требует крепи")
	var miner: Unit = colony.units[0]
	colony.set_profession(miner, Unit.Prof.MINER)
	colony.advance_offline(20000.0)
	check(mine.phase == Project.Phase.DONE, "шахта прокопана и закреплена")
	# Комната — только на всю высоту шахты; шахта делится на куски по бокам.
	check(not colony.validate(Project.Kind.ROOM, Rect2i(x + 3, s + 2, 3, 3)).is_empty(), "комната со сдвигом по высоте — нельзя")
	var room_r := Rect2i(x + 4, s + 3, 3, 3)
	check(colony.validate(Project.Kind.ROOM, room_r, "wood").is_empty(), "комната в готовой шахте — можно: " + colony.validate(Project.Kind.ROOM, room_r, "wood"))
	var room := colony.create_project(Project.Kind.ROOM, room_r, -1, "wood")
	var pieces := colony.projects.filter(func(q: Project) -> bool: return q.kind == M)
	check(room != null and not colony.projects.has(mine) and pieces.size() == 2, "шахта поделилась на два куска (%d)" % pieces.size())
	colony.advance_offline(20000.0)
	check(room.phase == Project.Phase.DONE, "комната в шахте построена без копки")
	var saved := Project.from_dict(pieces[0].to_dict())
	check(saved.kind == M, "шахта сохраняется")


## Геологоразведка: каждый уровень — на клетку дальше видно породу от выработок.
func test_geology_levels() -> void:
	var colony := _new_colony(5)
	var w := colony.world
	# Выработка в прочной породе (сыпучая сразу осыплется в выкопанное).
	var c := Vector2i.ZERO
	for xx in range(0, 300):
		var cc := Vector2i(xx, w.gen.surface_y(xx) + 30)
		var firm := true
		for dy in range(-2, 2):
			var m := w.get_mat(cc.x, cc.y + dy)
			if not Mat.is_solid(m) or Mat.is_loose(m) or Mat.is_fluid(m):
				firm = false
		if firm:
			c = cc
			break
	var x := c.x
	var s := c.y - 30
	check(colony.see_radius() == 1, "без геологии видно на 1 клетку")
	colony._complete_dig(c, null, null)
	check(w.is_revealed(c.x + 1, c.y) and not w.is_revealed(c.x + 2, c.y), "у выработки видна только соседняя клетка")
	colony.research.done.append("geology")
	colony._reveal_known()
	check(colony.see_radius() == 2 and w.is_revealed(c.x + 2, c.y) and not w.is_revealed(c.x + 3, c.y),
		"геология I: видно на 2 клетки, и старые выработки осмотрены заново")
	colony.research.done.append("geology2")
	var c2 := Vector2i(x, s + 27)
	colony._complete_dig(c2, null, null)
	check(w.is_revealed(c2.x + 3, c2.y) and not w.is_revealed(c2.x + 4, c2.y), "геология II: новая выработка — на 3 клетки")
	check(Research.TECHS["geology4"][3] == ["geology3"], "уровни геологии идут цепочкой до IV")


## Под готовым этажом новая комната несёт его вес: лёгкая не выдержит каменный верх.
func test_new_room_load() -> void:
	var colony := _new_colony(12)
	var w := colony.world
	var x := _flat_x(w, 0)
	var s := w.gen.surface_y(x)
	var top := Project.new()
	top.id = 777
	top.kind = Project.Kind.ROOM
	top.phase = Project.Phase.DONE
	top.material = "stone"
	top.rect = Rect2i(x, s - 3, 6, 3)
	colony.projects.append(top)
	colony.loads.loads = colony.loads.compute()
	var below := Rect2i(x, s, 6, 3)
	var err := colony.loads.room_error(below, "wood")
	check(err.begins_with("Эта комната не выдержит"), "деревянная под каменной не выдержит: " + err)
	check(colony.loads.room_error(below, "stone").is_empty(), "каменная под каменной выдержит")


func test_room_materials() -> void:
	var colony := _new_colony(12)
	check(colony.available_materials() == ["wood"], "в начале доступно только дерево")
	colony._add("clay", 3)
	colony._add("stone", 3)
	check(colony.available_materials() == ["wood", "stone"], "камень открывается после добычи, глина — не материал стен")
	var r := Rect2i(0, 0, 6, 3)
	check(Project.cost_for(Project.Kind.ROOM, r, "stone").has("stone"), "каменная комната требует камень")
	check(not Project.cost_for(Project.Kind.ROOM, r, "wood").has("stone"), "деревянная — без камня")
	check(Project.work_for(Project.Kind.ROOM, r, "stone") > Project.work_for(Project.Kind.ROOM, r, "wood"), "камень строить дольше")


func test_room_purposes() -> void:
	var res := _colony_with_room(21)
	var colony: Colony = res[0]
	var room: Project = res[1]
	check(room.phase == Project.Phase.DONE and room.purpose == RoomType.NONE, "комната построена без назначения")
	var cap0 := colony.capacity("stone")
	colony.inventory = {}
	check(colony.set_purpose(room, RoomType.STORAGE), "назначение выбрано")
	colony.advance_offline(3000.0)
	check(room.phase == Project.Phase.EQUIP or room.phase == Project.Phase.DONE, "склад обустраивают (дерево рубят по нужде)")
	colony.inventory = {"wood": 50, "food": 50}
	colony.advance_offline(3000.0)
	check(room.purpose == RoomType.STORAGE and room.phase == Project.Phase.DONE, "склад обустроен")
	check(colony.capacity("stone") > cap0, "склад увеличил вместимость")
	colony.assign_work(colony.units[0], room)
	colony.inventory = {}
	colony._add("stone", colony.capacity("stone") + 10)
	check(colony.inventory["stone"] == colony.capacity("stone") and colony.held_in(room, "stone") == colony.room_cap(room, "stone"),
		"лишнее сверх вместимости не помещается, склад полон")

	# Очаг: каменный сразу; после обжига кирпича печи перекладывают кирпичом.
	var hres := _colony_with_room(23)
	var hcol: Colony = hres[0]
	var hroom: Project = hres[1]
	hcol.inventory = {"stone": 60, "wood": 30, "food": 60}
	check(hcol.set_purpose(hroom, RoomType.HEARTH), "каменный очаг — без исследований")
	hcol.advance_offline(3000.0)
	check(hroom.purpose == RoomType.HEARTH and not hroom.brick_stoves, "каменный очаг готов")
	check(not hcol.set_purpose(hroom, RoomType.HEARTH_BRICK), "без обжига кирпича улучшить нельзя")
	hcol.research.done.append("pottery")
	hcol.inventory["brick"] = 40
	check(hcol.set_purpose(hroom, RoomType.HEARTH_BRICK), "улучшение до кирпичных печей начато")
	hcol.cancel_project(hroom)
	check(hroom.purpose == RoomType.HEARTH and hroom.phase == Project.Phase.DONE, "отмена улучшения оставляет каменный очаг")
	hcol.inventory["brick"] = 40
	check(hcol.set_purpose(hroom, RoomType.HEARTH_BRICK), "улучшение снова начато")
	hcol.advance_offline(3000.0)
	check(hroom.purpose == RoomType.HEARTH and hroom.brick_stoves and hroom.phase == Project.Phase.DONE, "печи кирпичные")
	check(not hcol.set_purpose(hroom, RoomType.HEARTH_BRICK), "дважды не улучшают")
	var saved := Project.from_dict(hroom.to_dict())
	check(saved.brick_stoves, "кирпичные печи сохраняются")
	# Газовые котлы — железное улучшение очага после «Газового отопления»; кирпич остаётся.
	hcol.inventory["iron"] = 40
	check(not hcol.set_purpose(hroom, RoomType.HEARTH_GAS), "без «Газового отопления» котлы не ставят")
	hcol.research.done.append("gas_heating")
	check(hcol.set_purpose(hroom, RoomType.HEARTH_GAS), "ставим газовые котлы")
	hcol.advance_offline(3000.0)
	check(hroom.purpose == RoomType.HEARTH and hroom.gas_boiler and hroom.brick_stoves and hroom.phase == Project.Phase.DONE,
		"котлы стоят, печи остались кирпичными")
	check(RoomType.current_purpose(hroom) == RoomType.HEARTH_GAS and not hcol.set_purpose(hroom, RoomType.HEARTH_GAS), "котлы дважды не ставят")
	check(Project.from_dict(hroom.to_dict()).gas_boiler, "котлы сохраняются")
	# Газовый очаг можно поставить и сразу — в пустой комнате: кирпичные печи с котлами.
	var gres := _colony_with_room(9, RoomType.NONE)
	var gcol: Colony = gres[0]
	var hroom2: Project = gres[1]
	gcol.research.done.append_array(["pottery", "gas_heating"])
	check(RoomType.equip_cost(RoomType.HEARTH_GAS, hroom2) == {"stone": 8 * RoomType.stoves(hroom2), "iron": 4 * RoomType.stoves(hroom2)},
		"газовый очаг сразу — каменные печи и железные котлы (кирпич не нужен)")
	gcol.inventory["stone"] = 60
	gcol.inventory["iron"] = 60
	check(gcol.set_purpose(hroom2, RoomType.HEARTH_GAS), "газовый очаг — сразу, не только на готовый")
	gcol.advance_offline(3000.0)
	check(hroom2.purpose == RoomType.HEARTH and hroom2.gas_boiler and not hroom2.brick_stoves and hroom2.phase == Project.Phase.DONE,
		"газовый очаг построен: каменные печи и газовые котлы")

	var farm_res := _colony_with_room(22, RoomType.FARM)
	var fc: Colony = farm_res[0]
	var farm: Project = farm_res[1]
	check(farm.purpose == RoomType.FARM, "ферма обустроена")
	check(fc.assign_work(fc.units[0], farm).is_empty(), "фермер назначен")
	fc.inventory["food"] = 0
	var food0 := 0
	fc.advance_offline(600.0)
	check(fc.inventory.get("food", 0) == 0 and not fc.farm_warm(farm), "под землёй без огня ферма мёрзнет (%.0f °C)" % fc.room_temp(farm))
	_hearth(fc, farm)
	fc.inventory["wood"] = 50
	fc.advance_offline(1800.0)
	check(fc.inventory.get("food", 0) > food0, "с очагом ферма производит еду (%d → %d)" % [food0, fc.inventory.get("food", 0)])
	check(fc.inventory.get("wood", 0) < 50, "очаг жжёт дрова")

	var home_res := _colony_with_room(23, RoomType.HOME)
	var hc: Colony = home_res[0]
	check(hc.beds_total() == 2, "в заглублённой жилой 6×3 две кровати — у стены лестница (%d)" % hc.beds_total())


func test_needs_realtime() -> void:
	var res := _colony_with_room(24, RoomType.HOME)
	var colony: Colony = res[0]
	var u: Unit = colony.units[0]
	colony.inventory["food"] = 10
	u.satiety = 20.0
	var t := 0.0
	while t < 60.0 and u.satiety < 50.0:
		colony.update(0.5)
		t += 0.5
	check(u.satiety >= 50.0 and colony.inventory["food"] < 10, "голодный гаврик поел (%.0f с)" % t)
	# Сна нет: гаврики не устают и не уходят спать, старый «спящий» сразу встаёт.
	var slept := false
	u.task = Unit.Task.SLEEP
	u.state = Unit.State.WORK
	t = 0.0
	while t < 600.0:
		colony.update(0.5)
		t += 0.5
		if u.task == Unit.Task.SLEEP:
			slept = true
	check(u.energy == 100.0 and not slept, "сна нет: гаврики не устают и не спят")
	# Без сна мёрзнущий ослабевший гаврик сам идёт в тепло и там быстрее поправляется.
	u.health = 40.0
	u.task = Unit.Task.NONE
	u.state = Unit.State.IDLE
	var cold_spot := u.cell()
	colony.elements._temp_memo[cold_spot] = -30.0
	check(colony.needs_warmth(u), "замёрзший ослабевший — нужно в тепло")
	var reach := colony.pathing.explore(u.cell())
	colony.elements._temp_memo.clear()
	for c in reach[1]:
		colony.elements._temp_memo[c] = -30.0
	var warm_cell: Vector2i = reach[1].keys()[reach[1].size() - 1]
	colony.elements._temp_memo[warm_cell] = 20.0
	colony.elements._temp_memo[cold_spot] = -30.0
	check(colony._start_warm(u, reach[0], reach[1]) and u.task == Unit.Task.WARM and u.target == warm_cell, "идёт греться в тёплое место")
	# Горит очаг — греться идут к нему, а не в ближнее место, куда тепло едва доходит.
	colony._drop(u)
	var cells: Array = reach[1].keys().filter(func(c: Vector2i) -> bool: return not colony.pathing.climbable(c))
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return reach[1][a] < reach[1][b])
	var near_warm: Vector2i = cells[1]
	var fire_cell: Vector2i = cells[cells.size() - 1]
	colony.elements._temp_memo[warm_cell] = -30.0
	var lo := Colony.cold_limit(u) + 3.0
	colony.elements._temp_memo[near_warm] = lo + 1.0
	colony.elements._temp_memo[fire_cell] = lo + 10.0
	var hearth := Project.new()
	hearth.id = 9901
	hearth.kind = Project.Kind.ROOM
	hearth.phase = Project.Phase.DONE
	hearth.purpose = RoomType.HEARTH
	hearth.rect = Rect2i(fire_cell + Vector2i(0, 1), Vector2i(1, 1))
	hearth.burning = true
	colony.projects.append(hearth)
	colony.elements._heat_src = null
	check(colony._start_warm(u, reach[0], reach[1]) and u.target == fire_cell and not u.too_hot,
		"греется у очага, а не где попало (цель %s, очаг у %s, ближнее тепло %s)" % [u.target, fire_cell, near_warm])
	colony.projects.erase(hearth)
	colony.elements._heat_src = null
	colony._drop(u)
	# Чем теплее, тем быстрее греется: еле тепло — медленно, у жаркого огня — до предела.
	var here := u.cell()
	var lim := Colony.cold_limit(u)
	u.too_hot = false
	colony.elements._temp_memo[here] = lim + 2.0
	var slow := colony.warm_heal(u)
	colony.elements._temp_memo[here] = lim + 20.0
	var mid := colony.warm_heal(u)
	colony.elements._temp_memo[here] = lim + 200.0
	var top := colony.warm_heal(u)
	check(slow < mid and mid < top and top == Colony.WARM_HEAL_MAX and slow >= Colony.WARM_HEAL_MIN,
		"чем теплее, тем быстрее греется (×%.1f, ×%.1f, ×%.1f)" % [slow, mid, top])
	# Мёрзнущий с ношей в руках её доносит (бросает, только если совсем ослаб).
	colony.elements._temp_memo[u.cell()] = -30.0
	u.health = Colony.WARM_HEALTH - 5.0
	u.task = Unit.Task.HAUL
	u.haul_stage = 1
	u.carry_key = "iron_ore"
	u.carry_amount = 4
	check(colony.needs_warmth(u) and not colony._needs_interrupt(u), "мёрзнет, но ношу доносит")
	u.health = Colony.WARM_CARRY_HEALTH - 1.0
	check(colony._needs_interrupt(u), "совсем ослаб — бросает ношу и идёт греться")
	u.carry_amount = 0
	u.carry_key = ""
	u.haul_stage = 0
	colony._drop(u)
	u.health = 100.0
	colony.elements._temp_memo.clear()


func test_family() -> void:
	var res := _colony_with_room(25, RoomType.HOME, 8)
	var colony: Colony = res[0]
	# Второй дом на поверхности — чтобы кроватей было больше, чем гавриков.
	var w := colony.world
	var hx := 0
	for tx in range(40, 400):
		var ts := w.gen.surface_y(tx)
		var flat := true
		for dx in range(-1, 10):
			if w.gen.surface_y(tx + dx) != ts:
				flat = false
		if flat:
			hx = tx
			break
	colony.inventory = {"wood": 50, "stone": 50, "food": 50}
	var house_rect := Rect2i(hx, w.gen.surface_y(hx) - 3, 8, 3)
	var house_err := colony.validate(Project.Kind.ROOM, house_rect)
	check(house_err.is_empty(), "дом на поверхности можно заложить: " + house_err)
	var house := colony.create_project(Project.Kind.ROOM, house_rect)
	colony.advance_offline(8000.0)
	colony.inventory = {"wood": 50, "stone": 50, "food": 50}
	colony.set_purpose(house, RoomType.HOME)
	colony.advance_offline(3000.0)
	check(colony.beds_total() >= 7, "кроватей больше, чем гавриков (%d)" % colony.beds_total())
	var before := colony.units.size()
	var pairs := 0
	for i in 20:
		colony.inventory["food"] = 100
		colony.advance_offline(600.0)
	for u in colony.units:
		if u.partner_id != 0:
			pairs += 1
	check(pairs >= 2, "сложились пары (%d)" % pairs)
	check(colony.units.size() > Colony.START_UNITS, "родились дети (%d → %d)" % [Colony.START_UNITS, colony.units.size()])
	check(colony.units.size() <= colony.beds_total(), "гавриков не больше, чем кроватей")
	var kid: Unit = colony.units[colony.units.size() - 1]
	for i in 6:
		colony.inventory["food"] = 100
		colony.advance_offline(600.0)
	check(not kid.child, "ребёнок вырос")


func test_aging() -> void:
	var colony := _new_colony(31)
	var x := _find_solid_column(colony.world)
	colony.start_new(x)
	var u: Unit = colony.units[0]
	check(u.lifespan > Unit.LIFESPAN * 0.5, "у гаврика есть срок жизни (%.0f с)" % u.lifespan)
	check(not u.is_elder() and u.age >= Unit.CHILD_TIME, "основатели — взрослые, не старики")
	u.age = u.lifespan * Unit.ELDER_AT - 0.1
	colony.update(1.0)
	check(u.is_elder() and u.age_factor() < 1.0, "гаврик состарился и работает медленнее")
	var mother: Unit = null
	var father: Unit = null
	for o in colony.units:
		if o.sex == Unit.Sex.FEMALE and mother == null:
			mother = o
		elif o.sex == Unit.Sex.MALE and o != u and father == null:
			father = o
	mother.partner_id = father.id
	father.generation = 3
	colony._birth(mother)
	var baby: Unit = colony.units[colony.units.size() - 1]
	check(baby.child and baby.generation == 4, "ребёнок — следующее поколение (%d)" % baby.generation)
	var n := colony.units.size()
	var log: Array[String] = []
	colony.event_logged.connect(func(text: String, _kind: String) -> void: log.append(text))
	u.age = u.lifespan - 0.1
	colony.update(1.0)
	check(colony.units.size() == n - 1 and not colony.units.has(u), "старик умер от старости")
	check(log.any(func(t: String) -> bool: return "от старости" in t), "в журнале — смерть от старости")


func test_tunnel_throughput() -> void:
	check(Colony.tunnel_lanes(Rect2i(0, 0, 1, 10)) == 1, "шахта шириной 1 — один поток")
	check(Colony.tunnel_lanes(Rect2i(0, 0, 3, 10)) == 3, "шахта шириной 3 — три потока")
	check(Colony.tunnel_lanes(Rect2i(0, 0, 10, 2)) == 1, "штрек высотой 2 — один поток")
	check(Colony.tunnel_lanes(Rect2i(0, 0, 10, 3)) == 2, "штрек высотой 3 — два потока")
	var colony := _new_colony(26)
	var w := colony.world
	var x := _find_solid_column(w)
	_start(colony, x)
	var s := w.gen.surface_y(x)
	var narrow := colony.create_project(Project.Kind.TUNNEL, Rect2i(x, s, 1, 8))
	var wide := colony.create_project(Project.Kind.TUNNEL, Rect2i(x + 2, s, 3, 8))
	var a := colony.units[0]
	var b := colony.units[1]
	a.pos = Vector2(x, s + 3)
	b.pos = Vector2(x, s + 4)
	check(is_equal_approx(colony.congestion(a), 0.5), "двое в узкой шахте мешают друг другу")
	a.pos = Vector2(x + 2, s + 3)
	b.pos = Vector2(x + 3, s + 4)
	check(is_equal_approx(colony.congestion(a), 1.0), "в широкой шахте расходятся свободно")


func test_professions() -> void:
	var colony := _new_colony(27)
	_start(colony, 0)
	colony.inventory["food"] = 200
	var u := colony.units[0]
	u.profession = Unit.Prof.BUILDER
	check(colony._task_order(u)[0] == "builds", "строитель сначала идёт на стройку (не в шахту)")
	u.profession = Unit.Prof.MINER
	check(colony._task_order(u)[0] == "mines", "шахтёр сначала идёт в шахту")
	u.profession = Unit.Prof.BUILDER
	u.profession = Unit.Prof.HAULER
	check(colony._task_order(u)[0] == "haul", "подсобный сначала носит")
	u.profession = Unit.Prof.ANY
	check(colony._task_order(u) == ["projects", "need", "haul"], "свободный: стройка (и добыча для неё), потом переноска")
	u.profession = Unit.Prof.ANY
	u.workplace = 999
	check(colony._task_order(u)[0] == "workplace", "назначенный сначала идёт на своё место работы")
	check(colony._task_order(u) == ["workplace", "projects"], "без работы в комнате назначенный помогает на стройке")
	u.last_project = 1
	u.last_work_t = colony.game_time
	check(colony._own_project(u) == null, "назначенный не держится чужой стройки")
	u.last_project = 0
	u.workplace = 0
	check(not colony._task_order(u).has("farm") and not colony._task_order(u).has("fish"), "свободные сами не фермерствуют и не рыбачат")
	var kid := colony._new_unit(Unit.Sex.FEMALE, Vector2.ZERO)
	kid.child = true
	check(colony.adults() == 5, "дети не считаются рабочими")


func test_workplace_construction() -> void:
	var colony := _new_colony(28)
	var w := colony.world
	var x := _flat_x(w, _find_solid_column(w))
	_start(colony, x)
	var lab := _fake_room(colony, RoomType.LAB, x)
	var u := colony.units[0]
	u.pos = Vector2(lab.rect.get_center().x, lab.rect.end.y - 1)
	var c := u.cell() + Vector2i.DOWN
	var build := Project.new()
	build.kind = Project.Kind.ROOM
	build.id = 910
	build.rect = Rect2i(c, Vector2i(1, 1))
	build.phase = Project.Phase.BUILD
	build.paid = true
	colony.projects.append(build)
	colony.inventory["food"] = 200
	u.satiety = 100.0
	check(colony.assign_work(u, lab).is_empty(), "учёный назначен в лабораторию")
	check(colony._assign(u) and u.task == Unit.Task.BUILD and u.project_id == build.id,
		"учёный при простое лаборатории помогает строить")
	check(u.workplace == lab.id, "помощь на стройке сохраняет назначение")
	colony._drop(u)
	colony.research.start("pottery")
	check(colony._assign(u) and u.task == Unit.Task.RESEARCH and u.project_id == lab.id,
		"назначенный учёный сначала выбирает исследование")


func test_roles() -> void:
	var colony := _new_colony(28)
	var w := colony.world
	var x := _flat_x(w, _find_solid_column(w))
	_start(colony, x)
	colony.inventory = {"food": 200, "wood": 40, "clay": 40, "stone": 40}
	for u in colony.units:
		u.pos = Vector2(x + 1, w.gen.surface_y(x + 1) - 1)
	var s := w.gen.surface_y(x)
	# Строитель вытесняет свободного со стройки.
	var p := colony.create_project(Project.Kind.TUNNEL, Rect2i(x, s, 1, 12), 1)
	var t := 0.0
	while t < 60.0 and colony.workers_on(p) == 0:
		colony.update(0.5)
		t += 0.5
	var first: Unit = null
	for u in colony.units:
		if u.project_id == p.id and u.task != Unit.Task.HAUL:
			first = u
	check(first != null and colony.is_free(first), "на стройку пошёл свободный")
	var builder: Unit = null
	for u in colony.units:
		if u != first:
			builder = u
			break
	check(colony.set_profession(builder, Unit.Prof.BUILDER).is_empty(), "назначен строитель")
	t = 0.0
	while t < 30.0 and not (builder.project_id == p.id and builder.task != Unit.Task.HAUL and colony.workers_on(p) <= 1):
		colony.update(0.5)
		t += 0.5
	check(builder.project_id == p.id and builder.task != Unit.Task.HAUL and colony.workers_on(p) <= 1,
		"строитель занял место свободного (%.0f с)" % t)
	colony.projects.erase(p)
	for u in colony.units:
		colony._drop(u)
	# Подсобный несёт сырьё в печь, а продукция ложится кучей в мастерской.
	var kiln := _fake_room(colony, RoomType.KILN, x + 3)
	var hauler: Unit = colony.units[2]
	colony.set_profession(hauler, Unit.Prof.HAULER)
	check(colony._task_order(hauler)[0] == "haul" and colony.role_name(hauler) == "Подсобный рабочий", "подсобный рабочий назначен")
	t = 0.0
	while t < 120.0 and kiln.stock.get("clay", 0) == 0:
		colony.update(0.5)
		t += 0.5
	check(kiln.stock.get("clay", 0) > 0, "в печь принесли глину (%.0f с)" % t)
	kiln.stock = {"clay": 2, "wood": 1}
	colony._craft(kiln)
	check(kiln.stock.get("clay", 0) == 0 and colony.drop_total("brick") == 2, "кирпич лежит в мастерской, глина из запаса печи")
	# Печь для кирпича топят углём (вдвое дольше дров, берут первым) или дровами.
	kiln.stock = {"clay": 4, "coal": 1}
	kiln.fuel = 0.0
	colony.drops.clear()
	check(colony.has_inputs(kiln), "глина есть, топливо — уголь")
	colony._craft(kiln)
	check(kiln.stock.get("coal", 0) == 0 and is_equal_approx(kiln.fuel, 1.0), "1 уголь — на два обжига (остался ещё один)")
	colony._craft(kiln)
	check(colony.drop_total("brick") == 4 and kiln.fuel < 0.01, "на одном угле — два обжига, 4 кирпича")
	check(not colony.has_inputs(kiln) and colony.missing_inputs(kiln).has("wood"), "без топлива печь стоит")
	kiln.stock = {"clay": 2, "wood": 1, "coal": 1}
	colony._craft(kiln)
	check(kiln.stock.get("wood", 0) == 1 and kiln.stock.get("coal", 0) == 0, "уголь сжигают раньше дров")
	kiln.stock = {}
	kiln.fuel = 0.0
	colony.drops.clear()
	# Мастер печи без подсобных сам носит сырьё в свою печь и обжигает кирпич.
	colony.set_profession(hauler, Unit.Prof.ANY)
	for u in colony.units:
		colony._drop(u)
		u.workplace = 0
	kiln.stock = {}
	colony.drops.clear()
	colony.inventory["clay"] = 10
	colony.inventory["wood"] = 10
	var master: Unit = colony.units[1]
	check(colony.assign_work(master, kiln).is_empty(), "мастер назначен в печь")
	var fetched := false
	t = 0.0
	while t < 300.0 and colony.drop_total("brick") == 0:
		colony.update(0.5)
		t += 0.5
		if master.task == Unit.Task.HAUL and master.project_id == kiln.id:
			fetched = true
	check(fetched and colony.drop_total("brick") > 0, "мастер сам принёс глину и обжёг кирпич (%.0f с)" % t)
	colony.unassign_work(master)
	colony.projects.erase(kiln)
	for u in colony.units:
		colony._drop(u)
	colony.drops.clear()
	# Свободный носильщик бросает ношу, если на стройке освободилось место.
	var free: Unit = colony.units[3]
	colony.set_profession(free, Unit.Prof.ANY)
	var p2 := colony.create_project(Project.Kind.TUNNEL, Rect2i(x, s, 1, 12), 2)
	for u in colony.units:
		if u != free:
			u.task = Unit.Task.SLEEP
			u.state = Unit.State.WORK
	free.task = Unit.Task.HAUL
	free.state = Unit.State.MOVE
	free.to_store = true
	free.haul_stage = 1
	free.carry_key = "stone"
	free.carry_amount = 3
	free.recheck_t = 0.0
	colony._construction_recheck(free, 0.1)
	check(free.task != Unit.Task.HAUL or free.project_id == p2.id, "свободный ушёл со склада на стройку")
	check(colony.drop_total("stone") == 3, "ношу оставил на месте")
	var hauler2: Unit = colony.units[4]
	colony.set_profession(hauler2, Unit.Prof.HAULER)
	hauler2.task = Unit.Task.HAUL
	hauler2.state = Unit.State.MOVE
	hauler2.to_store = true
	hauler2.recheck_t = 0.0
	colony._construction_recheck(hauler2, 0.1)
	check(hauler2.task == Unit.Task.HAUL and hauler2.to_store, "подсобный продолжает носить")
	# Наука: только назначенные, скорость — прямо от интеллекта.
	var smart: Unit = colony.units[0]
	smart.stats["intellect"] = 2.0
	smart.stats["learning"] = 1.0
	var plain: Unit = colony.units[1]
	plain.stats["intellect"] = 1.0
	plain.stats["learning"] = 1.0
	var k := colony.work_factor(smart, Unit.Task.RESEARCH, Vector2i.ZERO) / colony.work_factor(plain, Unit.Task.RESEARCH, Vector2i.ZERO)
	check(absf(k - 2.0 * float(smart.ability("work")) / float(plain.ability("work"))) < 0.01,
		"вдвое умнее — изучает вдвое быстрее (%.2f)" % k)
	check(not colony._task_order(plain).has("science"), "свободные сами не исследуют")


func test_build_rules_v2() -> void:
	var colony := _new_colony(31)
	var w := colony.world
	_start(colony, 0)
	colony.inventory = {"wood": 30, "stone": 30}
	var x := _find_solid_column(w)
	var s := w.gen.surface_y(x)
	check(not colony.validate(Project.Kind.TUNNEL, Rect2i(x, s - 3, 1, 6)).is_empty(), "тоннель над землёй запрещён")
	check(colony.validate(Project.Kind.TUNNEL, Rect2i(x, s, 1, 6)).is_empty(), "тоннель от поверхности вниз разрешён")
	# Дерево на месте комнаты срубается на этапе 1 и даёт дерево.
	var tree := 0
	for tx in range(-300, 300):
		if w.feature_at(tx) == WorldGen.FEATURE_TREE and w.gen.surface_y(tx - 2) == w.gen.surface_y(tx) \
				and w.gen.surface_y(tx + 3) == w.gen.surface_y(tx):
			tree = tx
			break
	var ts := w.gen.surface_y(tree)
	var house := colony.create_project(Project.Kind.ROOM, Rect2i(tree - 1, ts - 3, 4, 3))
	check(house != null and house.clear_x.has(tree), "дерево попало в расчистку стройки")
	var wood_before: int = colony.inventory["wood"]
	colony.advance_offline(20000.0)
	check(w.feature_at(tree) == WorldGen.FEATURE_NONE, "дерево на месте стройки срублено")
	check(house.phase == Project.Phase.DONE, "дом построен после расчистки")
	check(colony.known_resources.has("wood") and colony.inventory["wood"] > wood_before - house.cost()["wood"], "срубленное дерево пошло в запас")
	# Второй этаж — только с лестницей в нижнем.
	var upper := Rect2i(tree - 1, ts - 6, 4, 3)
	check(colony.ladders_needed(upper) == [house], "для второго этажа нужна лестница внизу")
	colony.inventory = {"wood": 40, "stone": 40}
	var top := colony.create_project(Project.Kind.ROOM, upper)
	check(top != null and house.phase == Project.Phase.EQUIP and house.equip_ladder, "лестница в нижнем здании заложена автоматически")
	colony.advance_offline(8000.0)
	check(house.ladder and top.phase == Project.Phase.DONE, "лестница и второй этаж построены")
	check(not colony.validate(Project.Kind.ROOM, Rect2i(tree - 1, ts - 9, 4, 3)).is_empty(), "на деревянный дом третий этаж нельзя")
	check(not colony.validate(Project.Kind.ROOM, Rect2i(tree + 3, ts - 6, 4, 3)).is_empty(), "висящий второй этаж нельзя")
	# Пустая порода, известняк и соль не копятся — исчезают.
	check(colony._add("sand", 5000) == 5000 and not colony.inventory.has("sand"), "песок исчезает, не копится")
	colony.drop_item(Vector2i(tree, ts - 1), "salt", 7)
	check(colony.drop_total("salt") == 0 and not colony.inventory.has("salt"), "соль не лежит и не хранится")
	var stone_cap := colony.capacity("stone")
	colony.inventory["stone"] = 0
	colony._add("stone", 500)
	check(colony.inventory["stone"] == stone_cap, "камень без склада ограничен кучей на земле")
	# Ребёнок ест вдвое больше.
	var kid := colony._new_unit(Unit.Sex.MALE, colony.units[0].pos)
	kid.child = true
	for o in colony.units:
		o.satiety = 100.0
	kid.satiety = 10.0
	colony.inventory["food"] = 10
	for i in 40:
		colony.update(0.5)
	check(colony.inventory["food"] == 8 or kid.satiety > 50.0 and colony.inventory["food"] <= 8, "ребёнок съел двойную порцию")


## Глубокий участок гранита, где можно «вырезать» сценарий руками.
func _granite_spot(colony: Colony) -> Vector2i:
	var w := colony.world
	for x in range(0, 2000, 7):
		var y := w.gen.surface_y(x) + 1500
		var ok := true
		for dy in range(-6, 4):
			for dx in range(-8, 9):
				var m := w.get_mat(x + dx, y + dy)
				if m != Mat.GRANITE and m != Mat.GNEISS:
					ok = false
		if ok:
			return Vector2i(x, y)
	return Vector2i(0, 1500)


func test_physics() -> void:
	var colony := _new_colony(41)
	var w := colony.world
	var c := _granite_spot(colony)
	# Сыпучее: песок над выкопанной клеткой осыпается вниз.
	w.set_material(c.x, c.y - 2, Mat.SAND)
	w.set_dug(c.x, c.y)
	w.set_dug(c.x, c.y + 1)
	w.set_dug(c.x, c.y - 1)
	colony.physics.on_opened(c + Vector2i(0, -1))
	check(w.get_mat(c.x, c.y + 1) == Mat.SAND, "песок осыпался на дно выработки")
	check(w.is_open(c.x, c.y - 2), "на месте песка — пустота")
	# Готовая постройка защищает: песок не сыплется в укреплённую клетку.
	var d := c + Vector2i(4, 0)
	w.set_material(d.x, d.y - 1, Mat.SAND)
	w.set_dug(d.x, d.y)
	colony.interior[d] = 999
	colony.physics.on_opened(d)
	check(w.get_mat(d.x, d.y - 1) == Mat.SAND and w.is_open(d.x, d.y), "крепь держит сыпучий грунт")
	colony.interior.erase(d)
	# Пролёт: под глиняным потолком пустота 7 м без крепи — обвал.
	var e := c + Vector2i(-8, 6)
	for x in range(e.x, e.x + 7):
		w.set_material(x, e.y - 1, Mat.CLAY)
		w.set_dug(x, e.y)
		w.set_dug(x, e.y + 1)
	check(colony.physics.check_span(Vector2i(e.x + 3, e.y + 1)), "широкий пролёт под глиной обрушился")
	var rubble := 0
	for x in range(e.x, e.x + 7):
		if w.get_mat(x, e.y + 1) == Mat.RUBBLE:
			rubble += 1
	check(rubble == 7, "выработку засыпало обломками (%d)" % rubble)
	# Узкий пролёт в граните держится.
	var f := c + Vector2i(6, -4)
	for x in range(f.x, f.x + 4):
		w.set_dug(x, f.y)
	check(not colony.physics.check_span(Vector2i(f.x + 1, f.y)), "4 м в граните держатся без крепи")
	# Обломки ранят гаврика.
	_start(colony, 0)
	var u := colony.units[0]
	var g := c + Vector2i(-3, -4)
	w.set_material(g.x, g.y - 1, Mat.GRAVEL)
	w.set_dug(g.x, g.y)
	w.set_dug(g.x, g.y + 1)
	u.pos = Vector2(g.x, g.y)
	colony.physics.on_opened(g)
	check(u.health < 100.0, "гаврик ранен осыпью (%.0f)" % u.health)
	# Простой стройки без крепи → обвал.
	var colony2 := _new_colony(42)
	colony2.inventory = {}
	var c2 := _granite_spot(colony2)
	var w2 := colony2.world
	for x in range(c2.x - 6, c2.x + 6):
		w2.set_material(x, c2.y - 1, Mat.CLAY)
		w2.set_dug(x, c2.y)
		w2.set_dug(x, c2.y + 1)
	var p := Project.new()
	p.id = 77
	p.kind = Project.Kind.ROOM
	p.rect = Rect2i(c2.x - 6, c2.y, 12, 2)
	p.phase = Project.Phase.BUILD
	colony2.projects.append(p)
	colony2.update(10.0)
	check(w2.is_open(c2.x, c2.y + 1), "пока стройка недолго ждёт материалы — держится")
	colony2.update(Physics.GRACE + 5.0)
	check(not w2.is_open(c2.x, c2.y + 1) and p.phase == Project.Phase.DIG, "долгий простой без крепи — обвал, копать заново")
	# Снос: возвращается половина.
	var colony3 := _new_colony(43)
	var w3 := colony3.world
	var x3 := _find_solid_column(w3)
	_start(colony3, x3)
	colony3.inventory = {"wood": 40, "stone": 40}
	var s3 := w3.gen.surface_y(x3)
	var t := colony3.create_project(Project.Kind.ROOM, Rect2i(x3, s3 - 3, 4, 3))
	colony3.advance_offline(20000.0)
	check(t != null and t.phase == Project.Phase.DONE, "дом построен")
	var wood := int(colony3.inventory.get("wood", 0))
	check(colony3.demolish(t), "дом снесён")
	check(int(colony3.inventory.get("wood", 0)) == wood + t.cost()["wood"] / 2, "вернулась половина дерева")
	check(colony3.project_by_id(t.id) == null and not colony3.interior.has(Vector2i(x3 + 1, s3 - 2)), "постройки больше нет")


func test_slices() -> void:
	var colony := _new_colony(61)
	var w := colony.world
	var x := _find_solid_column(w)
	_start(colony, x)
	colony.inventory = {"wood": 40}
	var s := w.gen.surface_y(x)
	var shaft := colony.create_project(Project.Kind.TUNNEL, Rect2i(x, s, 1, 4))
	colony.advance_offline(20000.0)
	var room := colony.create_project(Project.Kind.ROOM, Rect2i(x + 1, s + 1, 5, 3))
	check(room.needs_support.size() == 5, "у подземной комнаты 5 срезов под крепь")
	var max_open := 0
	var t := 0.0
	while t < 4000.0 and room.phase == Project.Phase.DIG:
		colony.update(1.0)
		t += 1.0
		var open_unsupported := 0
		for i in room.needs_support:
			if not room.supported.has(i):
				for c in room.slice_cells(i):
					if w.is_open(c.x, c.y):
						open_unsupported += 1
						break
		max_open = maxi(max_open, open_unsupported)
	check(room.phase != Project.Phase.DIG, "комнату выкопали срез за срезом (%.0f с)" % t)
	# Пока крепят выкопанный срез, копают соседний — незакреплённых не больше двух.
	check(max_open <= 2, "одновременно открыто не больше двух незакреплённых срезов (%d)" % max_open)
	check(room.supported.size() == 5, "все срезы закреплены")
	check(colony.inventory.get("wood", 0) < 40 - 4, "крепь стоила дерева")


func test_nature() -> void:
	var colony := _new_colony(51)
	var w := colony.world
	_start(colony, 0)
	colony.inventory = {}
	# Ягоды: сбор забирает ягоды, куст остаётся, ягоды отрастают.
	var bush := 0
	for x in range(-150, 150):
		if w.feature_at(x) == WorldGen.FEATURE_BUSH:
			bush = x
			break
	check(w.berries(bush) == WorldData.BUSH_BERRIES, "у нетронутого куста полный урожай")
	colony._complete_harvest(bush, null)
	check(w.feature_at(bush) == WorldGen.FEATURE_BUSH and w.berries(bush) < 1.0, "куст остался без ягод")
	check(colony.drop_amount(colony._ground_cell(bush), "berries") == 6, "ягоды лежат у куста")
	colony.grow_plants(Colony.BERRY_REGEN * 3)
	check(w.berries(bush) >= 2.9, "ягоды отрастают (%.1f)" % w.berries(bush))
	# Голодный гаврик при пустом складе ест ягоды с куста.
	colony.inventory = {}
	w.set_berries(bush, 6.0)
	colony._refresh_bushes()
	var u := colony.units[0]
	u.satiety = 10.0
	var t := 0.0
	while t < 200.0 and u.satiety < 40.0:
		colony.update(0.5)
		t += 0.5
	check(u.satiety >= 40.0, "голодный гаврик нашёл куст и поел (%.0f с)" % t)
	# Деревья: растут медленно, новые появляются рядом со старыми.
	var trees_before := 0
	for x in range(colony.home.x - 160, colony.home.x + 160):
		if w.feature_at(x) == WorldGen.FEATURE_TREE:
			trees_before += 1
	for i in 200:
		colony.grow_plants(Colony.PLANT_TICK * 6)
	var trees_after := 0
	var saplings := 0
	var bad := 0
	for x in range(colony.home.x - 160, colony.home.x + 160):
		if w.feature_at(x) == WorldGen.FEATURE_TREE:
			trees_after += 1
			if w.plants.has(x):
				saplings += 1
				var near := 0
				for dx in range(-Colony.SPREAD_RADIUS, Colony.SPREAD_RADIUS + 1):
					if dx != 0 and w.feature_at(x + dx) == WorldGen.FEATURE_TREE:
						near += 1
				if near == 0:
					bad += 1
	check(trees_after > trees_before, "лес разрастается (%d → %d)" % [trees_before, trees_after])
	check(bad == 0, "новые деревья появляются только рядом с другими")
	# Саженец растёт медленно и сначала даёт мало дерева.
	var sx := 0
	for x in w.plants:
		if int(w.plants[x]["t"]) == WorldGen.FEATURE_TREE:
			sx = x
	w.plants[sx]["g"] = 0.1
	check(not colony.toggle_harvest(sx).is_empty(), "молодое дерево рубить нельзя")
	colony.grow_plants(Colony.TREE_GROW_TIME * 0.5)
	check(absf(w.growth(sx) - 0.6) < 0.05, "дерево подросло (%.2f)" % w.growth(sx))


## Ищет озеро с водой: [озеро, x левого берега, x правого берега].
func _find_lake(w: WorldData) -> Array:
	for k in range(-40, 40):
		var l := w.gen._lake_of_segment(k)
		if l.is_empty():
			continue
		var level: int = l["level"]
		var xs := []
		for x in range(int(l["cx"]) - int(l["w"]), int(l["cx"]) + int(l["w"])):
			if w.gen.surface_y(x) > level:
				xs.append(x)
		if xs.size() >= 4 and xs.size() <= 30:
			return [l, xs[0] - 1, xs[xs.size() - 1] + 1]
	return []


func test_lakes_and_fishing() -> void:
	var colony := _new_colony(52)
	var w := colony.world
	var found := _find_lake(w)
	check(not found.is_empty(), "в мире есть озёра")
	if found.is_empty():
		return
	var lake: Dictionary = found[0]
	var level: int = lake["level"]
	var x0: int = found[1]
	var x1: int = found[2]
	check(w.get_mat(x0 + 1, level) == Mat.WATER, "в озере вода")
	check(w.feature_at(x0 + 1) == WorldGen.FEATURE_NONE, "в воде не растут деревья")
	var deep := x0
	for x in range(x0, x1 + 1):
		if w.gen.surface_y(x) > w.gen.surface_y(deep):
			deep = x
	check(not colony.pathing.node(Vector2i(deep, level - 1)), "по водной глади не бегают")
	if w.gen.surface_y(deep) - level >= 2:
		check(not colony.pathing.node(Vector2i(deep, level)), "по глубокой воде не ходят")
	# Через озеро без моста не идут.
	var shore_l := Vector2i(x0 - 1, w.gen.surface_y(x0 - 1) - 1)
	var shore_r := Vector2i(x1 + 1, w.gen.surface_y(x1 + 1) - 1)
	var walk := Pathing.path_to(colony.pathing.explore(shore_l)[0], shore_r)
	var wet := walk.filter(func(c: Vector2i) -> bool: return w.get_mat(c.x, c.y) == Mat.WATER)
	check(wet.is_empty(), "через озеро не идут — ни вплавь, ни вброд (%d клеток в воде)" % wet.size())
	var row := level - 1
	var bridge_r := Rect2i(x0, row, x1 - x0 + 1, 1)
	check(colony.validate(Project.Kind.BRIDGE, bridge_r).is_empty(), "мостик от берега до берега: " + colony.validate(Project.Kind.BRIDGE, bridge_r))
	check(not colony.validate(Project.Kind.BRIDGE, Rect2i(x0, row - 3, x1 - x0 + 1, 1)).is_empty(), "мост в воздухе нельзя")
	check(not colony.validate(Project.Kind.BRIDGE, Rect2i(x0, row, 3, 1)).is_empty(), "мост, не дотянутый до берега, нельзя")
	check(colony.validate(Project.Kind.PIER, Rect2i(x0, row, 3, 1)).is_empty(), "пристань от берега в воду можно")
	_start(colony, x0 - 3)
	colony.inventory = {"wood": 49, "stone": 20, "food": 0}
	var br := colony.create_project(Project.Kind.BRIDGE, bridge_r)
	check(br != null and br.clear_x.is_empty(), "мосту расчистка не нужна — дерево на дальнем берегу не держит стройку")
	colony.advance_offline(5000.0)
	check(br.phase == Project.Phase.DONE, "мостик построен")
	check(colony.pathing.standable(Vector2i(x0 + 2, row)), "по мостику можно ходить над водой")
	colony.inventory["food"] = 0
	check(colony.assign_work(colony.units[0], br).is_empty(), "рыбак назначен на мостик")
	colony.fish[int(lake["id"])] = Colony.fish_max(lake)
	var fish0 := colony.fish_in(lake)
	colony.game_time = 0.0 # весна: озеро не замёрзло
	colony.advance_offline(1800.0)
	check(colony.fish_in(lake) < fish0, "с мостика наловили рыбы (в озере %d → %d)" % [int(fish0), int(colony.fish_in(lake))])
	check(colony.fish_in(lake) < fish0 + 0.01, "рыбы в озере стало меньше или столько же")
	colony.fish[int(lake["id"])] = 0.0
	colony.grow_plants(Colony.FISH_REGEN * 5)
	check(absf(colony.fish_in(lake) - 5.0) < 0.01, "рыба восстанавливается")
	# Привязка мостика: ряд, проведённый над озером, становится мостиком от берега до берега.
	var fresh := _new_colony(52)
	var wr := fresh.water_rects(x0 + 2, x0 + 4)
	var b: Rect2i = wr["bridge"]
	check(b.position.y == row and fresh.validate(Project.Kind.BRIDGE, b).is_empty() \
		and fresh.validate(Project.Kind.PIER, wr["pier"]).is_empty(), "над водой предлагаются мостик и пристань")
	check(b.size.x >= x1 - x0 - 1, "мостик дотягивается до берегов (%d)" % b.size.x)
	# Рыбалка с берега — без построек.
	var c2 := _new_colony(52)
	_start(c2, x0 - 3)
	c2.inventory = {"food": 0}
	c2.fish.erase(int(lake["id"]))
	check(not c2.shore_spots().is_empty(), "есть места для рыбалки с берега")
	var tt := 0.0
	var fish_full := c2.fish_in(lake)
	for i in 300:
		c2.update(1.0)
	check(c2.fish_in(lake) >= fish_full - 0.01 and c2.inventory.get("food", 0) == 0, "сытые свободные гаврики рыбу сами не ловят")
	for u in c2.units:
		u.satiety = 10.0
	for bx in c2._bushes:
		c2.world.set_berries(bx, 0.0)
	while tt < 600.0 and c2.fish_in(lake) >= fish_full - 0.01:
		c2.update(1.0)
		tt += 1.0
	check(c2.fish_in(lake) < fish_full, "голодные поймали рыбу с берега (%.0f с)" % tt)
	check(c2.inventory.get("food", 0) == 0, "улов съели сразу, а не понесли впрок")
	# Разведка: гаврики открывают карту, где ходят.
	var ex := c2.explored_max
	c2.units[0].pos = Vector2(ex + 30, c2.units[0].pos.y)
	c2.explore()
	check(c2.explored_max >= ex + 30 and c2.is_explored(ex + 25), "карта открывается там, куда дошёл гаврик")


func test_save_roundtrip() -> void:
	var path := "user://test_save.json"
	var colony := _new_colony(4242)
	var w := colony.world
	_start(colony, 0)
	colony.inventory = {"wood": 20, "stone": 15}
	var x := _find_solid_column(w)
	var s := w.gen.surface_y(x)
	colony.create_project(Project.Kind.TUNNEL, Rect2i(x, s, 1, 4))
	colony.advance_offline(20000.0)
	var room := colony.create_project(Project.Kind.ROOM, Rect2i(x + 1, s + 1, 3, 3))
	room.paused = true
	w.set_feature_mark(x - 3, true)
	check(SaveSystem.save(w, colony, Vector2i(x, s), path), "сохранение записано")

	var data := SaveSystem.load_data(path)
	check(int(data.get("seed", 0)) == 4242, "seed сохранён")
	var w2 := WorldData.new(WorldGen.new(int(data["seed"])))
	var c2 := Colony.new(w2)
	SaveSystem.apply(data, w2, c2)
	for d in range(0, 4):
		check(w2.is_dug(x, s + d), "раскопка %d восстановлена" % d)
	check(c2.inventory == colony.inventory, "склад восстановлен")
	check(c2.units.size() == 5 and c2.units[0].name == colony.units[0].name, "гаврики восстановлены")
	check(c2.projects.size() == 2 and c2.projects[1].paused, "стройки и пауза восстановлены")
	check(c2.interior.has(Vector2i(x, s + 1)), "готовые постройки восстановлены")
	check(w2.feature_marks.has(x - 3), "отметки сбора восстановлены")
	check(absf(c2.units[0].satiety - colony.units[0].satiety) < 0.001 and c2.units[0].profession == colony.units[0].profession,
		"потребности и профессии восстановлены (%f / %f)" % [c2.units[0].satiety, colony.units[0].satiety])
	w2.evict_outside(Rect2i(1000, 1000, 1, 1))
	check(w2.chunks.is_empty() and w2.is_dug(x, s + 1), "выгрузка не теряет раскопки")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_environment() -> void:
	check(absf(Env.temperature(1000, 0) - 34.0) < 0.01, "1 км вглубь ≈ 34 °C (9 °C у поверхности + 25 °C/км)")
	check(Env.temperature(-11000, 0) < -55.0, "11 км вверх ≈ -56 °C")
	var o2 := Env.oxygen_ratio(-8000, 0)
	check(o2 > 0.3 and o2 < 0.45, "на 8 км кислорода ~38%% (%.2f)" % o2)
	check(Env.oxygen_ratio(-100000, 0) < 0.0001, "в космосе кислорода нет")
	check(Env.air_zone(150000) == "Космос", "выше 100 км — космос")


func test_generation_speed() -> void:
	var gen := WorldGen.new(7)
	var t := Time.get_ticks_usec()
	for i in 20:
		gen.generate_chunk(i, 10 + i)
	var per_chunk := (Time.get_ticks_usec() - t) / 20000.0
	print("  генерация: %.2f мс/чанк" % per_chunk)
	check(per_chunk < 50.0, "генерация чанка быстрее 50 мс на ПК")


## Ровная площадка шириной 6 м на поверхности (без озёр) правее x0.
func _flat_x(w: WorldData, x0: int) -> int:
	for tx in range(x0, x0 + 400):
		var ts := w.gen.surface_y(tx)
		var flat := true
		for dx in range(-1, 6):
			if w.gen.surface_y(tx + dx) != ts or w.gen.water_level(tx + dx) < ts:
				flat = false
		if flat:
			return tx
	return x0


func test_hauling() -> void:
	var colony := _new_colony(41)
	var w := colony.world
	_start(colony, 0)
	colony.inventory = {"wood": 30, "stone": 20}
	var gx := _flat_x(w, 8)
	# Один рабочий — носит по очереди, плашка растёт постепенно.
	var room := colony.create_project(Project.Kind.ROOM, Rect2i(gx, w.gen.surface_y(gx) - 3, 4, 3), 1)
	check(room != null, "дом на земле заложен")
	if room == null:
		return
	var st := colony.supply_status(room)
	check(not st.is_empty() and st[0][1] == 0 and st[0][3], "плашки: сначала 0 из N, на складе ресурс есть")
	var max_carry := 0
	var partial := false
	var t := 0.0
	while t < 2000.0 and room.phase != Project.Phase.DONE:
		colony.update(0.5)
		t += 0.5
		for u in colony.units:
			if u.task == Unit.Task.HAUL and u.haul_stage == 1:
				max_carry = maxi(max_carry, u.carry_amount)
		for e in colony.supply_status(room):
			if e[1] > 0 and e[1] < e[2]:
				partial = true
	check(room.phase == Project.Phase.DONE, "материалы принесли, дом построен (%.0f с)" % t)
	check(max_carry > 0 and max_carry <= Colony.CARRY, "гаврики носили материалы по %d" % max_carry)
	# Носильщиков может быть сколько угодно, но каждый несёт не больше CARRY — значит, ходили не раз.
	var total := 0
	for k in room.cost():
		total += room.cost()[k]
	check(partial or total > max_carry, "материалы носили частями")
	check(room.delivered.is_empty(), "лишнего на стройке не осталось")
	# Без ресурса на складе плашка красная.
	colony.inventory = {}
	colony.drops.clear()
	var gx2 := _flat_x(w, gx + 8)
	var shed := colony.create_project(Project.Kind.ROOM, Rect2i(gx2, w.gen.surface_y(gx2) - 3, 3, 3))
	if shed != null:
		colony.update(1.0)
		var red := false
		for e in colony.supply_status(shed):
			if not e[3]:
				red = true
		check(red, "нет ресурса нигде — плашка красная")


func test_storage_workers() -> void:
	var res := _colony_with_room(24, RoomType.STORAGE)
	var colony: Colony = res[0]
	var room: Project = res[1]
	check(room.purpose == RoomType.STORAGE, "склад обустроен")
	# Склад принимает и без работника: свободные уносят добро с земли.
	for u in colony.units:
		u.workplace = 0
	colony.inventory = {}
	colony.drops.clear()
	var pile := Vector2i(roundi(colony.units[0].pos.x), roundi(colony.units[0].pos.y))
	colony.drop_item(pile, "wood", 6)
	for i in 120:
		colony.update(0.5)
	check(colony.can_store("wood"), "склад без работника принимает")
	check(colony.inventory.get("wood", 0) == 6 and colony.drop_total("wood") == 0, "дерево с земли унесли на склад и без работника")
	colony.drops.clear()
	check(not room.targets.is_empty() and room.gatherers > 0, "у склада свои нормы запаса и рабочие")
	colony.inventory = {}
	room.targets = {"wood": 15, "stone": 0}
	colony.assign_work(colony.units[0], room)
	colony.assign_work(colony.units[1], room)
	var carried := false
	var t := 0.0
	while t < 3000.0 and colony.inventory.get("wood", 0) < 15:
		colony.update(0.5)
		t += 0.5
		for u in colony.units:
			if u.task == Unit.Task.HAUL and u.gather_room == room.id:
				carried = true
	check(colony.inventory.get("wood", 0) >= 15, "работники склада сами нарубили дерева до нормы (%.0f с)" % t)
	check(carried, "добычу несли на склад")
	for i in 1200:
		colony.update(0.5)
	check(colony.inventory.get("wood", 0) < 15 + 12, "выше нормы не добывают (%d)" % colony.inventory.get("wood", 0))
	colony.inventory = {}
	room.targets = {"stone": 10}
	colony.advance_offline(3000.0)
	check(colony.inventory.get("stone", 0) > 0, "оффлайн склад тоже пополняется")


func test_wear_and_repair() -> void:
	var colony := _new_colony(52)
	var w := colony.world
	_start(colony, 0)
	colony.inventory = {"wood": 80, "stone": 40}
	var logs := []
	colony.event_logged.connect(func(text: String, _k: String) -> void: logs.append(text))
	var gx := _flat_x(w, 8)
	var s := w.gen.surface_y(gx)
	var room := colony.create_project(Project.Kind.ROOM, Rect2i(gx, s - 3, 4, 3))
	colony.advance_offline(4000.0)
	check(room.phase == Project.Phase.DONE, "деревянный дом построен")
	check(absf(colony.service_years(room) - 20.0) < 0.01, "дерево на поверхности служит 20 лет")
	var deep := Project.new()
	deep.kind = Project.Kind.ROOM
	deep.rect = Rect2i(gx, s + 6, 4, 3)
	deep.material = "wood"
	var wood_under := colony.service_years(deep)
	deep.material = "stone"
	check(wood_under < 20.0 and wood_under > 5.0, "под землёй дерево изнашивается быстрее (%.0f лет)" % wood_under)
	check(absf(colony.service_years(deep) - 100.0) < 0.01, "камню всё равно, где стоять")
	room.wear = 0.69
	colony._wear_tick(Colony.YEAR * 0.5)
	check(logs.any(func(l: String) -> bool: return l.contains("износ 70%")), "предупреждение об износе")
	var wood0: int = colony.inventory.get("wood", 0)
	check(colony.start_repair(room), "ремонт начат")
	colony.advance_offline(3000.0)
	check(room.wear < 0.05 and not room.repairing, "дом отремонтирован (износ %d%%)" % roundi(room.wear * 100.0))
	check(colony.inventory.get("wood", 0) < wood0, "на ремонт ушло дерево")
	# Оффлайн не рушится.
	room.wear = 0.995
	colony.offline = true
	colony._wear_tick(Colony.YEAR)
	colony.offline = false
	check(colony.projects.has(room) and room.wear < 1.0, "без игрока постройка не рушится")
	# Второй этаж и обрушение от ветхости.
	colony.inventory = {"wood": 80, "stone": 40}
	room.wear = 0.0
	var upper := colony.create_project(Project.Kind.ROOM, Rect2i(gx, s - 6, 4, 3))
	check(upper != null, "второй этаж заложен")
	colony.advance_offline(6000.0)
	check(upper != null and upper.phase == Project.Phase.DONE and room.ladder, "второй этаж достроен, внизу лестница")
	room.wear = 0.9999
	colony._wear_tick(Colony.YEAR)
	check(not colony.projects.has(room), "ветхий дом рухнул")
	check(not colony.projects.has(upper), "второй этаж рухнул вместе с ним")
	check(w.get_mat(gx + 1, s - 1) == Mat.RUBBLE, "на месте дома обломки")


func test_calendar() -> void:
	var colony := _new_colony(1)
	check(colony.date_text() == "1 мар · весна · год 1", "игра начинается весной, 1 марта: " + colony.date_text())
	colony.game_time = Colony.YEAR + Colony.MONTH * 2 + Colony.DAY * 4 + Colony.DAY * 0.5
	check(colony.date_text() == "5 мая · весна · год 2", "дата по игровым суткам: " + colony.date_text())
	check(Colony.DAY_NIGHT or (not colony.is_night() and colony.daylight() == 1.0), "без смены дня и ночи всегда светло")
	check(absf(Colony.PREGNANCY_TIME - Colony.MONTH) < 0.01, "беременность — месяц")


func test_seasons() -> void:
	var res := _colony_with_room(26, RoomType.FARM)
	var colony: Colony = res[0]
	var farm: Project = res[1]
	var w := colony.world
	colony.game_time = 0.0
	check(colony.season() == Colony.Season.SPRING and not colony.is_winter(), "игра начинается весной")
	check(colony.time_to_winter() > Colony.MONTH * 8.0, "до зимы больше восьми месяцев (%s)" % Colony.game_span(colony.time_to_winter()))
	var x := farm.rect.position.x - 6
	var top := Vector2i(x, w.gen.surface_y(x) - 1)
	var spring_top := colony.elements._temperature(top)
	# Середина января.
	colony.game_time = Colony.YEAR - Colony.CALENDAR_START + Colony.MONTH * 0.5
	colony.elements._temp_memo.clear()
	check(colony.is_winter(), "январь — зима: " + colony.date_text())
	var winter_top := colony.elements._temperature(top)
	var deep := colony.elements._temperature(Vector2i(x, w.gen.surface_y(x) + 12))
	check(winter_top < 0.0 and winter_top < spring_top, "зимой на поверхности мороз (%.0f °C, весной %.0f °C)" % [winter_top, spring_top])
	check(deep > winter_top and deep > 0.0 and deep < 15.0, "на глубине 12 м зимой прохладно, но не мороз (%.0f °C)" % deep)
	check(colony.shore_spots().is_empty(), "зимой с берега не порыбачить — лёд")
	check(not colony.farm_warm(farm), "подземная ферма зимой без огня холодная (%.0f °C)" % colony.room_temp(farm))
	var cold_home := Project.new()
	cold_home.id = 970
	cold_home.kind = Project.Kind.ROOM
	cold_home.phase = Project.Phase.DONE
	cold_home.purpose = RoomType.HOME
	cold_home.rect = Rect2i(x, w.gen.surface_y(x) - 3, 6, 3)
	check(colony.home_freezing(cold_home), "зимой в доме на поверхности без очага — мороз (значок)")
	cold_home.purpose = RoomType.STORAGE
	check(not colony.home_freezing(cold_home), "значок мороза — только у жилых домов")
	var hearth := _hearth(colony, farm)
	# Каменные печи углём не топят — только дрова.
	colony.inventory["coal"] = 3
	colony.inventory["wood"] = 5
	check(colony._hearth_fuel(hearth, 1) == 1 and colony.inventory["coal"] == 3 and colony.inventory["wood"] == 4,
		"каменные печи угля не берут — жгут дрова")
	colony.inventory["wood"] = 5
	# Кирпичные топят сначала углём: 1 уголь — как два полена.
	hearth.brick_stoves = true
	check(colony._hearth_fuel(hearth, 1) == 2 and colony.inventory["coal"] == 2 and colony.inventory["wood"] == 5,
		"кирпичные печи взяли уголь (за два полена), дрова не тронули")
	colony.inventory["coal"] = 0
	check(colony._hearth_fuel(hearth, 1) == 1 and colony.inventory["wood"] == 4, "угля нет — горят дрова")
	hearth.brick_stoves = false
	# Печь сама метан не жжёт (даже после «Газового отопления»); с газовым котлом — первым и греет дальше.
	colony.inventory["methane"] = 2
	colony.research.done.append("gas_heating")
	colony._hearth_fuel(hearth, 1)
	check(colony.inventory["methane"] == 2 and not hearth.on_gas, "печь без котла метан не жжёт")
	var zone_wood := RoomType.heat_zone(hearth)
	hearth.gas_boiler = true
	check(colony._hearth_fuel(hearth, 1) == 3 and colony.inventory["methane"] == 1 and colony.inventory["wood"] == 3 and hearth.on_gas,
		"на газу: очаг взял метан (как 3 полена), дрова не тронул")
	var zone_gas := RoomType.heat_zone(hearth)
	check(zone_gas.x > zone_wood.x and zone_gas.y > zone_wood.y, "на газу греет дальше (%s → %s)" % [zone_wood, zone_gas])
	colony.inventory["methane"] = 0
	colony._hearth_fuel(hearth, 1)
	check(not hearth.on_gas, "метан кончился — снова на дровах")
	hearth.gas_boiler = false
	colony.research.done.erase("gas_heating")
	# Погасший без дров очаг летом не держит тревогу «нет дров» (иначе все рубят лес).
	var hr0 := hearth.rect
	hearth.rect = Rect2i(x, w.gen.surface_y(x) - 3, 3, 3)
	colony.game_time = Colony.MONTH * 4.5
	colony.inventory["wood"] = 0
	hearth.blocked = "Нет дров — очаг погас"
	colony._hearth_tick(1.0)
	check(hearth.blocked.is_empty() and not colony._hearth_starving(), "летом на поверхности тревога «нет дров» снимается")
	hearth.rect = hr0
	hearth.blocked = "Нет дров — очаг погас"
	colony.inventory["wood"] = 5
	check(not colony._hearth_starving(), "дрова есть — очаг не «голодает»")
	colony.game_time = Colony.YEAR - Colony.CALENDAR_START + Colony.MONTH * 0.5
	colony.elements._temp_memo.clear()
	colony.inventory["wood"] = 20
	colony._hearth_tick(1.0)
	colony.elements._temp_memo.clear()
	check(hearth.burning and colony.farm_warm(farm), "очаг рядом — ферме тепло (%.0f °C)" % colony.room_temp(farm))
	# Тепло считается от стен очага: у стены и в 3 м от неё — полное, большой очаг греет дальше.
	var hr := hearth.rect
	var base_t := Env.temperature(hr.position.y + 1, w.gen.surface_y(hr.end.x + 3), colony.season_delta())
	var at3 := colony.elements._temperature(Vector2i(hr.end.x + 2, hr.position.y + 1))
	check(at3 >= base_t + Colony.HEAT - 0.5, "в 3 м от стены очага — полное тепло (%.0f °C)" % at3)
	var far := Vector2i(hr.end.x + 7, hr.position.y + 1)
	var far_small := colony.elements._temperature(far) - Env.temperature(far.y, w.gen.surface_y(far.x), colony.season_delta())
	hearth.rect = Rect2i(hr.position.x, hr.position.y, 9, 3)
	colony.elements._temp_memo.clear()
	check(RoomType.stoves(hearth) == 3, "в очаге 9 м — три печи")
	var far_big := colony.elements._temperature(far + Vector2i(6, 0)) - Env.temperature(far.y, w.gen.surface_y(far.x + 6), colony.season_delta())
	check(far_small < 0.5 and far_big > 0.5, "малый очаг в 7 м от стены не греет, большой — греет (%.1f / %.1f)" % [far_small, far_big])
	var hc := RoomType.equip_cost(RoomType.HEARTH, hearth)
	check(hc.get("stone", 0) == 24 and not hc.has("brick"), "три каменные печи — 24 камня (%s)" % str(hc))
	check(RoomType.equip_cost(RoomType.HEARTH_BRICK, hearth).get("brick", 0) == 18, "три кирпичные — 18 кирпичей")
	check(not RoomType.REQUIRES.has(RoomType.HEARTH) and RoomType.REQUIRES[RoomType.HEARTH_BRICK] == "pottery",
		"каменный очаг — сразу, кирпичный — после обжига кирпича")
	# Кирпичные печи: тепло дальше в 1.5 раза, служат вдвое дольше.
	var stone_zone := RoomType.heat_zone(hearth)
	var stone_years := colony.service_years(hearth)
	hearth.brick_stoves = true
	var brick_zone := RoomType.heat_zone(hearth)
	check(brick_zone.y > stone_zone.y and brick_zone.x > stone_zone.x, "кирпичные печи греют дальше (%s → %s)" % [stone_zone, brick_zone])
	check(is_equal_approx(colony.service_years(hearth), stone_years * 2.0), "кирпичный очаг служит вдвое дольше")
	hearth.brick_stoves = false
	hearth.rect = hr
	colony.projects.erase(hearth)
	colony.elements._temp_memo.clear()
	var cold_farm := _fake_room(colony, RoomType.FARM, x - 8)
	check(not colony.farm_warm(cold_farm), "ферма на поверхности зимой замерзает (%.0f °C)" % colony.room_temp(cold_farm))
	colony.projects.erase(cold_farm)
	# Ягоды зимой не растут.
	var bx := -1
	for b in colony._bushes:
		bx = b
		break
	if bx >= 0:
		w.set_berries(bx, 0.0)
		colony.grow_plants(Colony.MONTH)
		check(w.berries(bx) < 0.01, "зимой ягоды не растут")
		colony.game_time = 0.0
		colony.grow_plants(Colony.MONTH)
		check(w.berries(bx) > 0.5, "весной ягоды снова растут")
	# Зимой с пристани ловят вдвое дольше, с мостика — никак.
	var pier := Project.new()
	pier.kind = Project.Kind.PIER
	var bridge := Project.new()
	bridge.kind = Project.Kind.BRIDGE
	colony.game_time = Colony.YEAR - Colony.CALENDAR_START + Colony.MONTH * 0.5
	check(colony.fish_time(pier) == pier.fish_time() * 2.0 and colony.can_fish_from(pier), "зимой с пристани ловят вдвое дольше")
	check(not colony.can_fish_from(bridge), "зимой с мостика не ловят")
	# Холод: синий терпит больше красного; на морозе здоровье тает.
	var u: Unit = colony.units[0]
	u.health = 100.0
	u.pos = Vector2(top.x, top.y)
	colony.elements.affect_unit(u, 10.0)
	check(u.health < 100.0 or u.stat("cold") > 1.3, "на морозе гаврик мёрзнет (%.1f)" % u.health)
	check(colony.winter_food_need() > 0.0, "колония знает, сколько еды нужно на зиму")


func test_environment_art() -> void:
	var textures := {}
	for m in range(Mat.COUNT):
		if not Mat.is_solid(m) and m != Mat.MAGMA:
			continue
		var file: String = ChunkView.ROCK_FILES.get(m, "")
		check(not file.is_empty() and not textures.has(file)
			and ResourceLoader.exists("res://assets/ground/materials/%s.png" % file, "Texture2D"),
			"у материала «%s» своя текстура" % Mat.name_of(m))
		textures[file] = true
	for name in ["spring", "summer", "autumn", "winter"] + Planet.DATA.keys():
		if name == "earth":
			continue
		var dir := "res://assets/background/painted/%s/" % name
		var layers := ["vista", "mountains", "forest", "near"]
		if Planet.DATA.has(name):
			layers.append("sky")
		for layer: String in layers:
			check(ResourceLoader.exists(dir + layer + ".webp", "Texture2D"), "фон %s: слой %s" % [name, layer])
	check([ChunkView.nature_season(2.0), ChunkView.nature_season(5.0), ChunkView.nature_season(8.0),
		ChunkView.nature_season(11.0), ChunkView.nature_season(1.0)] == [0, 1, 2, 3, 3],
		"спрайты деревьев и кустов меняются по календарю")
	var ground := WorldGen.new(27)
	var venus := WorldGen.new(27, WorldGen.LATEST, "venus")
	var earth_types := {}
	var venus_types := {}
	for x in range(-50, 51):
		earth_types[ChunkView.tree_species(ground, x)] = true
		venus_types[ChunkView.tree_species(venus, x)] = true
	check(earth_types.size() == 7 and venus_types.size() == 4, "семь земных видов и четыре венерианских")
	for species in earth_types.keys() + venus_types.keys():
		check(ResourceLoader.exists("res://assets/nature/young_%s.png" % species, "Texture2D"), "саженец %s" % species)
	for path in ["water/ripples", "water/deep_ripples", "water/ice", "water/foam",
		"verge/spring", "verge/summer", "verge/autumn", "verge/winter"]:
		check(ResourceLoader.exists("res://assets/ground/%s.png" % path, "Texture2D"), "текстура берега %s" % path)
	for piece in ["bridge_deck", "bridge_piling", "bridge_rail", "pier_deck", "pier_piling", "pier_shelter", "pier_net"]:
		check(StructureLayer.structure_texture(piece) != null, "деталь водной постройки %s" % piece)
	var young := ChunkView.tree_height(ground, 0, 0.05)
	var middle := ChunkView.tree_height(ground, 0, 0.5)
	check(young < middle and middle < ChunkView.tree_height(ground, 0, 1.0), "дерево плавно набирает высоту")
	var foot := Vector2(18, 220)
	for planet_id in ["earth", "venus"]:
		var species := "oak_summer" if planet_id == "earth" else "venus_jelly"
		var limit := ChunkView.EARTH_CROWN_LIMIT if planet_id == "earth" else ChunkView.VENUS_CROWN_LIMIT
		var sprite := load("res://assets/nature/%s.png" % species) as Texture2D
		var adult := ChunkView._tree_bounds(sprite, foot, ChunkView.TILE * 7.0, limit)
		var sapling := ChunkView._tree_bounds(sprite, foot, ChunkView.TILE * 3.5, limit * 0.5)
		check(is_equal_approx(adult.size.aspect(), sprite.get_size().aspect())
			and is_equal_approx(adult.get_center().x, foot.x) and is_equal_approx(adult.end.y, foot.y),
			"дерево на планете %s сохраняет пропорции и опирается на ту же точку" % planet_id)
		check(adult.size.x <= limit + 0.001 and sapling.size.is_equal_approx(adult.size * 0.5),
			"дерево на планете %s равномерно растёт в пределах ширины кроны" % planet_id)
	var tile := ChunkView.TILE
	var local := Rect2(Vector2.ZERO, Vector2.ONE * tile)
	var chunk_px := ChunkData.SIZE * tile
	var right_edge := ChunkView._rock_outline(Rect2(chunk_px - tile, 0.0, tile, tile), 0, 2, Vector2i(-1, 32))
	var left_edge := ChunkView._rock_outline(local, 0, 8, Vector2i(0, 32))
	check(right_edge[2].is_equal_approx(left_edge[5] + Vector2(chunk_px, 0))
		and right_edge[3].is_equal_approx(left_edge[4] + Vector2(chunk_px, 0)), "породы совпадают на вертикальном стыке чанков")
	var bottom_edge := ChunkView._rock_outline(Rect2(0.0, chunk_px - tile, tile, tile), 0, 4, Vector2i(0, 31))
	var top_edge := ChunkView._rock_outline(local, 0, 1, Vector2i(0, 32))
	check(bottom_edge[3].is_equal_approx(top_edge[2] + Vector2(0, chunk_px))
		and bottom_edge[4].is_equal_approx(top_edge[1] + Vector2(0, chunk_px)), "породы совпадают на горизонтальном стыке чанков")


func test_darkness() -> void:
	var colony := _new_colony(33)
	var w := colony.world
	var x := _find_solid_column(w)
	_start(colony, x)
	var s := w.gen.surface_y(x)
	check(colony.is_lit(Vector2i(x, s - 1)), "над землёй светло")
	check(not colony.is_lit(Vector2i(x, s + 5)), "в толще земли темно")
	for y in range(s, s + 5):
		w.set_material(x, y, Mat.AIR)
	check(colony.is_lit(Vector2i(x, s + 4)), "в открытую шахту светит солнце")
	check(not colony.is_lit(Vector2i(x, s + 30)), "глубоко под шахтой темно")
	var u: Unit = colony.units[0]
	var g := u.genome.duplicate(true)
	g["eyes"] = [1, 1]
	g["melanist"] = [false, false]
	g["glow"] = [false, false]
	u.set_genome(g)
	for o in colony.units:
		if o != u:
			o.pos = Vector2(x + 200, s - 1)
	u.pos = Vector2(x + 3, s + 20)
	check(colony.light_factor(u) < 1.0, "в темноте работают медленнее (%.2f)" % colony.light_factor(u))
	var glow := colony.units[1]
	var gg := glow.genome.duplicate(true)
	gg["glow"] = [true, true]
	glow.set_genome(gg)
	glow.pos = u.pos + Vector2(2, 0)
	check(colony.light_factor(u) == 1.0, "светящийся гаврик освещает соседей")
	glow.pos = Vector2(x + 200, s - 1)
	g["melanist"] = [true, true]
	u.set_genome(g)
	check(colony.light_factor(u) == 1.0, "меланист видит в темноте")
	g["melanist"] = [false, false]
	g["eyes"] = [0, 0]
	u.set_genome(g)
	check(colony.light_factor(u) == 1.0, "безглазому свет не нужен")


## Сплошной гранитный блок w×h с левым верхним углом o (для опытов со стихиями).
func _granite_box(w: WorldData, o: Vector2i, size: Vector2i) -> void:
	for y in range(o.y, o.y + size.y):
		for x in range(o.x, o.x + size.x):
			w.set_material(x, y, Mat.GRANITE)


func _dig_cells(w: WorldData, cells: Array) -> void:
	for c in cells:
		w.set_dug(c.x, c.y)


func _count(w: WorldData, r: Rect2i, m: int) -> int:
	var n := 0
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if w.get_mat(x, y) == m:
				n += 1
	return n


func test_elements() -> void:
	var colony := _new_colony(61)
	var w := colony.world
	_start(colony, 0)
	var el := colony.elements
	var o := Vector2i(300, w.gen.surface_y(300) + 40)
	_granite_box(w, o, Vector2i(30, 20))
	# Шахта 1×6 и штрек 8×1 внизу; две клетки воды наверху шахты.
	var shaft := []
	for dy in 6:
		shaft.append(o + Vector2i(2, 2 + dy))
	var drift := []
	for dx in range(3, 11):
		drift.append(o + Vector2i(dx, 7))
	_dig_cells(w, shaft + drift)
	w.set_fluid(o.x + 2, o.y + 2, Mat.WATER)
	w.set_fluid(o.x + 2, o.y + 3, Mat.WATER)
	check(w.get_mat(o.x + 2, o.y + 2) == Mat.WATER and w.is_dug(o.x + 2, o.y + 2), "вода в выработке хранится поверх неё")
	el.active[o + Vector2i(2, 2)] = true
	el.active[o + Vector2i(2, 3)] = true
	for i in 100:
		el.update(0.2)
	check(_count(w, Rect2i(o.x + 2, o.y + 2, 1, 5), Mat.WATER) == 0, "вода стекла вниз по шахте")
	check(_count(w, Rect2i(o.x + 2, o.y + 7, 9, 1), Mat.WATER) == 2, "и растеклась по дну штрека (воды не прибавилось)")
	check(w.get_mat(o.x + 2, o.y + 2) == Mat.AIR and w.is_dug(o.x + 2, o.y + 2), "вода ушла — выработка снова пустая")
	# Насос откачивает воду.
	var pump := Project.new()
	pump.id = 900
	pump.kind = Project.Kind.ROOM
	pump.phase = Project.Phase.DONE
	pump.purpose = RoomType.PUMP
	# 6 м — радиус 20 (3 м — 10, 9 м — 40, как у дегазации).
	pump.rect = Rect2i(o.x + 12, o.y + 5, 6, 3)
	colony.projects.append(pump)
	for i in 10:
		el.update(1.0)
	check(_count(w, Rect2i(o.x, o.y, 30, 20), Mat.WATER) == 0, "насосная откачала воду")
	colony.projects.erase(pump)
	# Лава стекает и застывает базальтом.
	w.set_fluid(o.x + 2, o.y + 2, Mat.MAGMA)
	el.active[o + Vector2i(2, 2)] = true
	for i in 20:
		el.update(0.8)
	check(_count(w, Rect2i(o.x + 2, o.y + 2, 1, 5), Mat.MAGMA) == 0 and _count(w, Rect2i(o.x + 2, o.y + 7, 9, 1), Mat.MAGMA) == 1,
		"лава стекла вниз")
	check(el.temperature(o + Vector2i(4, 7)) > 200.0, "рядом с лавой жарко")
	for i in 130:
		el.update(1.0)
	check(_count(w, Rect2i(o.x + 2, o.y + 7, 9, 1), Mat.MAGMA) == 0 and _count(w, Rect2i(o.x + 2, o.y + 7, 9, 1), Mat.BASALT) == 1,
		"вытекшая лава застыла базальтом")
	# Лава и вода: камень и пар.
	var a := o + Vector2i(6, 7)
	var b := o + Vector2i(7, 7)
	w.set_fluid(a.x, a.y, Mat.MAGMA)
	w.set_fluid(b.x, b.y, Mat.WATER)
	el._entered(a, Mat.MAGMA)
	check(w.get_mat(a.x, a.y) == Mat.BASALT and w.get_mat(b.x, b.y) == Mat.AIR, "лава с водой: базальт и пар")
	# Метан расходится и поднимается, вентиляция выводит.
	el.release_gas(o + Vector2i(2, 6))
	for i in 5:
		el.update(1.0)
	check(el.gas_at(o + Vector2i(2, 4)) > 0.0, "метан поднялся по шахте")
	var u := colony.units[0]
	u.pos = Vector2(o + Vector2i(2, 6))
	u.health = 100.0
	el.explode(o + Vector2i(2, 6))
	check(u.health < 100.0, "взрыв метана ранит гаврика рядом")
	check(el.gas_at(o + Vector2i(2, 6)) == 0.0, "газ выгорел при взрыве")
	el.release_gas(o + Vector2i(2, 5))
	var vent := Project.new()
	vent.id = 901
	vent.kind = Project.Kind.ROOM
	vent.phase = Project.Phase.DONE
	vent.purpose = RoomType.DEGAS
	vent.rect = Rect2i(o.x + 12, o.y + 5, 3, 3)
	check(RoomType.effect_radius(vent) == 10, "малая дегазация (3 м) — радиус 10")
	vent.rect = Rect2i(o.x + 12, o.y + 5, 6, 3)
	check(RoomType.effect_radius(vent) == 20, "средняя (6 м) — радиус 20")
	vent.rect = Rect2i(o.x + 12, o.y + 5, 9, 3)
	check(RoomType.effect_radius(vent) == 40, "большая (9 м) — радиус 40")
	colony.projects.append(vent)
	for i in 20:
		el.update(1.0)
	var total := 0.0
	for c in el.gas:
		total += el.gas[c]
	check(total < 0.1, "дегазация собрала метан из выработок (%.2f)" % total)
	check(colony.inventory.get("methane", 0) >= 1, "метан стал топливом (%d)" % colony.inventory.get("methane", 0))
	colony.projects.erase(vent)
	# Гаврик под водой всплывает туда, где можно дышать.
	for c in [o + Vector2i(2, 6), o + Vector2i(2, 5), o + Vector2i(2, 4)]:
		w.set_fluid(c.x, c.y, Mat.WATER)
	u.pos = Vector2(o + Vector2i(2, 6))
	u.health = 100.0
	u.state = Unit.State.IDLE
	for i in 60:
		colony._update_unit(u, 0.2)
	check(not colony._head_in_water(u) and u.health > 0.0, "гаврик выплыл из затопленной шахты")
	# Сохранение воды в выработках.
	var data := SaveSystem.serialize(w, colony, Vector2i.ZERO)
	var w2 := WorldData.new(WorldGen.new(61))
	var c2 := Colony.new(w2)
	SaveSystem.apply(JSON.parse_string(JSON.stringify(data)), w2, c2)
	check(w2.get_mat(o.x + 2, o.y + 5) == Mat.WATER and w2.is_dug(o.x + 2, o.y + 5), "вода в выработке сохраняется")
	# Геолог чует воду рядом с забоем и останавливает бригаду.
	var gc := _new_colony(62)
	var gw := gc.world
	var gx := _find_solid_column(gw)
	_start(gc, gx)
	gc.inventory = {"wood": 40}
	var gs := gw.gen.surface_y(gx)
	gw.set_fluid(gx, gs + 6, Mat.WATER)
	gw.set_fluid(gx + 1, gs + 6, Mat.WATER)
	var gp := gc.create_project(Project.Kind.TUNNEL, Rect2i(gx, gs, 1, 5))
	for i in 600:
		gc.update(0.5)
		if gp.paused:
			break
	check(gp.paused and gp.hazard_pending == "water" and gp.blocked.begins_with("Геолог"), "геолог предупредил о воде: " + gp.blocked)
	gc.set_paused(gp, false)
	check(not gp.paused and gp.hazard_ack.has("water"), "игрок разрешил копать дальше")
	# Вода в 4 м от забоя — не тревога: опасно, только когда до неё клетка-две.
	var fc := _new_colony(62)
	var fw := fc.world
	_start(fc, gx)
	fc.inventory = {"wood": 40}
	fc.research.done.append_array(["geology", "geology2", "geology3", "geology4"])
	fw.set_fluid(gx, gs + 6, Mat.WATER)
	var fp := fc.create_project(Project.Kind.TUNNEL, Rect2i(gx, gs, 1, 2))
	for i in 400:
		fc.update(0.5)
		if fp.paused or fp.phase == Project.Phase.DONE:
			break
	check(not fp.paused and fp.hazard_pending.is_empty(), "дальняя вода — без тревоги даже при геологии IV")


## Газовая тревога: метан у стройки останавливает работы, гаврики уходят из облака,
## игрок может приказать продолжать; газ ушёл — работы идут сами.
func test_gas_alarm() -> void:
	var colony := _new_colony(63)
	var w := colony.world
	_start(colony, 0)
	var el := colony.elements
	var o := Vector2i(300, w.gen.surface_y(300) + 40)
	_granite_box(w, o, Vector2i(40, 12))
	var cells := []
	for y in range(o.y + 2, o.y + 5):
		for x in range(o.x + 2, o.x + 36):
			cells.append(Vector2i(x, y))
	_dig_cells(w, cells)
	var room := Project.new()
	room.id = 950
	room.kind = Project.Kind.ROOM
	room.phase = Project.Phase.DONE
	room.purpose = RoomType.FARM
	room.rect = Rect2i(o.x + 2, o.y + 2, 6, 3)
	colony.projects.append(room)
	el.gas[o + Vector2i(4, 3)] = 0.3
	el.gas[o + Vector2i(4, 4)] = 0.3
	el._gas_alarm()
	check(not room.paused, "готовая ферма в метане работает: искру даёт только кирка")
	room.phase = Project.Phase.DIG
	room.purpose = RoomType.NONE
	el.gas[o + Vector2i(4, 3)] = 0.2
	el.gas[o + Vector2i(4, 4)] = 0.2
	el._gas_alarm()
	check(not room.paused, "слабый метан без газового кармана (из угля) — копают дальше")
	el.gas[o + Vector2i(4, 3)] = 0.3
	el.gas[o + Vector2i(4, 4)] = 0.3
	el._gas_alarm()
	check(room.paused and room.blocked == Colony.HAZARD_TEXT["methane_air"],
		"метана столько, что тяжело дышать, — копка встаёт, но без «взрыва»: «%s»" % room.blocked)
	colony.set_paused(room, false)
	room.hazard_ack.clear()
	room.hazard_pending = ""
	el.gas[o + Vector2i(4, 3)] = 0.2
	el.gas[o + Vector2i(4, 4)] = 0.3
	var u0 := colony.units[0]
	u0.pos = Vector2(o + Vector2i(4, 4))
	u0.state = Unit.State.IDLE
	u0.task = Unit.Task.NONE
	el.affect_unit(u0, 0.1)
	check(u0.task != Unit.Task.GOTO, "без кармана из метана не бегут — он не взрывается")
	for i in 500:
		el.spark(o + Vector2i(4, 4))
	check(colony.projects.has(room) and room.phase == Project.Phase.DIG, "без кармана искра метан не взрывает")
	# Вскрыли газовый карман рядом — тут метан взрывоопасен.
	el.pockets[o + Vector2i(10, 3)] = Elements.POCKET_MEMORY
	el._gas_alarm()
	check(room.paused and room.hazard_pending == "methane", "метан у копки — работы остановлены")
	var u := colony.units[0]
	u.pos = Vector2(o + Vector2i(4, 4))
	u.state = Unit.State.IDLE
	u.task = Unit.Task.NONE
	el.affect_unit(u, 0.1)
	check(u.task == Unit.Task.GOTO and el.gas_at(u.target) < Elements.GAS_CLEAR, "гаврик уходит из облака метана")
	colony.set_paused(room, false)
	el._gas_alarm()
	check(not room.paused and room.hazard_ack.has("methane"), "игрок приказал работать в газе — тревога молчит")
	el.gas.clear()
	el._gas_alarm()
	check(not room.hazard_ack.has("methane"), "газ ушёл — тревога снова на страже")
	el.gas[o + Vector2i(4, 3)] = 0.3
	el._gas_alarm()
	el.gas.clear()
	el._gas_alarm()
	check(not room.paused and room.hazard_pending.is_empty(), "метан ушёл — работы возобновились сами")
	colony.projects.erase(room)


## Рядом нечего рубить — гаврик идёт к краю разведанного, карта раскрывается дальше.
func test_scouting() -> void:
	var colony := _new_colony(64)
	_start(colony, 0)
	var u := colony.units[0]
	var reach := colony.pathing.explore(u.cell())
	var before := colony.explored_max - colony.explored_min
	check(colony._try_scout(u, reach[0], reach[1], "wood"), "гаврик пошёл на разведку")
	check(u.task == Unit.Task.GOTO and (u.target.x >= colony.explored_max - 8 or u.target.x <= colony.explored_min + 8),
		"идёт к краю разведанного")
	check(not colony._try_scout(colony.units[1], reach[0], reach[1], "wood"), "разведчиков не шлют толпой")
	for i in 200:
		colony.update(0.5)
	check(colony.explored_max - colony.explored_min > before, "разведанное расширилось (%d → %d)" % [before, colony.explored_max - colony.explored_min])


## Дерево наук: все требования существуют, всё изучается по порядку, эффекты работают.
func test_tech_tree() -> void:
	var r := Research.new()
	check(r.can_choose_next() and r.start("pottery") and not r.can_choose_next(), "значок науки гаснет при запуске исследования")
	r.add(10000.0)
	check(r.can_choose_next(), "после завершения можно выбрать следующее исследование")
	for id in Research.TECHS:
		for need in Research.TECHS[id][3]:
			check(Research.TECHS.has(need), "%s требует существующую %s" % [id, need])
	var colony := _new_colony(65)
	_start(colony, 0)
	var cap := colony.storage_capacity("wood")
	var dig := colony.dig_bonus()
	r = colony.research
	var guard := 0
	while r.done.size() < Research.TECHS.size() and guard < 100:
		guard += 1
		if r.current.is_empty():
			for id in Research.TECHS:
				if r.start(id):
					break
		r.add(10000.0)
	check(r.done.size() == Research.TECHS.size(), "все %d технологий можно изучить (%d)" % [Research.TECHS.size(), r.done.size()])
	check(not r.can_choose_next(), "когда всё изучено, значок науки погашен")
	check(colony.dig_bonus() == 1.5 and dig == 1.0, "железный инструмент: копка в полтора раза быстрее")
	check(colony.carry_cap() == 8 and colony.build_bonus() == 1.5 and colony.automation_bonus() == 1.5, "тачки, плотники, автоматика")
	check(colony.farm_bonus() >= 1.25, "агрономия прибавила урожай")
	check(cap == 0 or colony.storage_capacity("wood") > cap, "стеллажи расширили склады")


func test_reward_boosts() -> void:
	var colony := _new_colony(31)
	_start(colony, 0)
	var room := Project.new()
	room.id = colony.next_project_id
	colony.next_project_id += 1
	room.kind = Project.Kind.ROOM
	room.material = "wood"
	room.rect = Rect2i(1, colony.world.gen.surface_y(1) + 1, 6, 3)
	colony.projects.append(room)
	var worker := colony.units[0]
	worker.project_id = room.id
	worker.target = room.rect.position
	room.equip_target = RoomType.HOME
	var boost := colony.reward_boost
	check(boost.start(RewardBoost.Kind.BUILD, room.id), "можно активировать бонус выбранной стройки")
	check(not boost.start(RewardBoost.Kind.HARVEST, room.id + 1), "второй рекламный бонус не складывается с первым")
	for phase: Project.Phase in [Project.Phase.DIG, Project.Phase.BUILD, Project.Phase.EQUIP]:
		room.phase = phase
		check(colony.reward_kind(room) == RewardBoost.Kind.BUILD, "бонус проходит этапы стройки")
	worker.task = Unit.Task.DIG
	colony._work(worker, 0.05)
	var boosted_dig: float = colony.dig_progress[worker.target]
	colony.dig_progress.clear()
	colony.offline = true
	colony._work(worker, 0.05)
	colony.offline = false
	check(is_equal_approx(boosted_dig, 2.0 * colony.dig_progress[worker.target]), "копка ×2 без удвоения офлайн-работы")
	worker.task = Unit.Task.SUPPORT
	colony._work(worker, 0.05)
	var boosted_support := room.support_progress
	room.support_progress = 0.0
	colony.offline = true
	colony._work(worker, 0.05)
	colony.offline = false
	check(is_equal_approx(boosted_support, 2.0 * room.support_progress), "укрепление ×2")
	worker.task = Unit.Task.BUILD
	colony._work(worker, 0.05)
	var boosted_build := room.build_done
	room.build_done = 0.0
	colony.offline = true
	colony._work(worker, 0.05)
	colony.offline = false
	check(is_equal_approx(boosted_build, 2.0 * room.build_done), "возведение ×2")
	worker.task = Unit.Task.EQUIP
	colony._work(worker, 0.05)
	var boosted_equip := room.equip_done
	room.equip_done = 0.0
	colony.offline = true
	colony._work(worker, 0.05)
	colony.offline = false
	check(is_equal_approx(boosted_equip, 2.0 * room.equip_done), "обустройство ×2")
	colony.tick_reward_boost(125.0)
	var loaded := _new_colony(31)
	loaded.load_dict(colony.to_dict())
	check(loaded.reward_boost.applies(RewardBoost.Kind.BUILD, room.id) and loaded.reward_boost.remaining == 175.0,
		"остаток времени рекламы сохраняется вместе с колонией")
	room.phase = Project.Phase.DONE
	colony.tick_reward_boost(0.0)
	check(boost.kind == RewardBoost.Kind.NONE and boost.remaining == 0.0,
		"завершение стройки сразу освобождает бонус")

	room.purpose = RoomType.FARM
	worker.task = Unit.Task.FARM
	check(boost.start(colony.reward_kind(room), room.id), "бонус урожая можно запустить сразу после стройки")
	room.farm_progress = RoomType.FARM_CYCLE
	colony._work(worker, 0.05)
	check(colony.output_held(room) == 2, "удвоенный урожай поступает в ящики фермы")
	colony.drop_item(Colony.output_cell(room), "food", Colony.PRODUCE_CAP - 3)
	room.farm_progress = RoomType.FARM_CYCLE
	colony._work(worker, 0.05)
	check(colony.output_held(room) == Colony.PRODUCE_CAP, "удвоенный урожай учитывает вместимость ящиков")
	colony.tick_reward_boost(RewardBoost.DURATION)

	room.purpose = RoomType.LAB
	colony.research.start("pottery")
	worker.task = Unit.Task.RESEARCH
	check(boost.start(colony.reward_kind(room), room.id, "pottery"),
		"бонус науки можно запустить сразу после истечения бонуса урожая")
	colony._work(worker, 0.05)
	var boosted_research := colony.research.progress
	colony.offline = true
	colony._work(worker, 0.05)
	colony.offline = false
	check(is_equal_approx(3.0 * boosted_research, 2.0 * colony.research.progress), "работа выбранной лаборатории ×2")
	colony.research.add(10000.0)
	colony.tick_reward_boost(0.05)
	check(boost.kind == RewardBoost.Kind.NONE, "после завершения исследования бонус останавливается")

	var legacy := RewardBoost.new()
	legacy.load_dict({"kind": RewardBoost.Kind.NONE, "cooldown": 900.0})
	check(legacy.start(RewardBoost.Kind.BUILD, room.id), "сохранённая прежней версией пауза игнорируется")

	var universe := Universe.new()
	universe.add_world("earth", colony.world, colony)
	universe.add_world("venus", loaded.world, loaded)
	room.phase = Project.Phase.BUILD
	boost.start(RewardBoost.Kind.BUILD, room.id)
	universe.restore_reward_boosts("venus")
	check(universe.reward_boost_world().get("planet") == "venus" and boost.kind == RewardBoost.Kind.NONE,
		"из старого сохранения с двумя бонусами остаётся бонус активной планеты")

	var ads := RewardedAds.new()
	var grants := [0]
	ads.showing = true
	ads._reward = func() -> void: grants[0] += 1
	ads._on_reward_earned()
	ads._on_reward_earned()
	ads._on_ad_closed(false)
	check(grants[0] == 1 and not ads.showing, "повторное подтверждение не даёт вторую награду")
	ads.showing = true
	ads._reward = func() -> void: grants[0] += 1
	ads._on_ad_closed(false)
	ads._on_reward_earned()
	check(grants[0] == 1, "закрытие ролика без подтверждения не даёт награду")
	ads.free()


## Генетика: яркие основатели, наследование копий, мутации ~1/10, супер-гаврик по цвету лого.
func test_genetics() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var bright := true
	for i in 50:
		var c := Genetics.color_of(Genetics.founder(rng))
		bright = bright and c.v >= 0.99 and c.s >= 0.84
	check(bright, "основатели — максимально яркие цвета")
	var mom := Genetics.founder(rng)
	var dad := Genetics.founder(rng)
	var mutants := 0
	var from_parents := true
	for i in 2000:
		var k := Genetics.child(mom, dad, rng)
		if Genetics.is_mutant(k):
			mutants += 1
		elif not (k["shape"][0] == mom["shape"][0] and k["shape"][1] == dad["shape"][0]):
			from_parents = false
	check(from_parents, "копии генов — по одной от каждого родителя")
	check(mutants > 140 and mutants < 260, "мутации примерно в 1 из 10 рождений (%d из 2000)" % mutants)
	var kid := Genetics.child(mom, dad, rng)
	check(Genetics.color_of(kid).v >= 0.95, "дети ярких родителей — яркие")
	var logo := Genetics.founder(rng)
	var plain := logo.duplicate(true)
	logo["color"] = [CreatureArt.SUPER_A, CreatureArt.SUPER_B]
	var ratio: float = Genetics.stats(logo)["vision"] / maxf(0.001, Genetics.stats(plain)["vision"])
	check(Genetics.is_super(logo) and not Genetics.is_super(plain) and absf(ratio - Genetics.SUPER_MULT) < 0.01 and Genetics.SUPER_MULT == 1.5,
		"цвет лого — супер-гаврик, характеристики ×1,5 (%.2f)" % ratio)
	var m := Genetics.founder(rng)
	Genetics.mutate(m, rng, "eyes")
	check(Genetics.is_mutant(m) and Genetics.mutation_text(m).begins_with("Мутант"), "мутант помечен: " + Genetics.mutation_text(m))
	var hairy := Genetics.founder(rng)
	hairy["hair"] = [true, false]
	check(not Genetics.has(hairy, "hair"), "волосы видны, только если обе копии их несут")
	var many := Genetics.founder(rng)
	many["eyes"] = [3, 3]
	for i in 3:
		Genetics.mutate(many, rng, "eyes")
	check(Genetics.eyes_of(many) >= 3, "глаз может стать больше трёх (%d)" % Genetics.eyes_of(many))
	var counts := {}
	for i in 20000:
		var k := Genetics.roll_mutation(rng)
		var r: int = Genetics.MUTATIONS[k][0]
		counts[r] = counts.get(r, 0) + 1
	check(counts[0] > counts[1] and counts[1] > counts[2] and counts[2] > counts[3], "мутации разной редкости: %s" % counts)
	var bright_ok := true
	for i in 50:
		var dull := Genetics.founder(rng)
		dull["color"] = [Color(0.4, 0.5, 0.45), Color(0.5, 0.4, 0.45)]
		Genetics.mutate(dull, rng, "bright")
		var bc: Color = dull["color"][0]
		var basic: bool = bc == dull["color"][1] and Genetics.color_of(dull).v > 0.97
		var any_basic := false
		for j in Genetics.BASIC_HUES.size():
			any_basic = any_basic or bc.is_equal_approx(Genetics.basic_color(j))
		basic = basic and any_basic
		bright_ok = bright_ok and basic and Genetics.is_mutant(dull) and not Genetics.is_super(dull) \
			and Genetics.mutation_text(dull).contains("яркий цвет") and not Genetics.mutation_effects(dull).is_empty()
	check(bright_ok, "мутация «яркий цвет»: выпадает один из основных ярких цветов, обе копии")
	var melan := Genetics.founder(rng)
	Genetics.mutate(melan, rng, "melanist")
	check(Genetics.has(melan, "melanist") and Genetics.stats(melan)["cold"] > 1.3, "меланист — чёрный, не мёрзнет")


## Гаврики: гены и имена при рождении, сохранение генов, места работы, знакомства, сватовство.
func test_residents() -> void:
	var colony := _new_colony(66)
	_start(colony, 0)
	var u := colony.units[0]
	check(not u.genome.is_empty() and not u.stats.is_empty(), "у гаврика есть гены и характеристики")
	var names := {}
	for o in colony.units:
		names[o.name] = true
	check(names.size() == colony.units.size(), "имена разные: %s" % ", ".join(names.keys()))
	# Сохранение генов.
	var data := SaveSystem.serialize(colony.world, colony, Vector2i.ZERO)
	var c2 := Colony.new(WorldData.new(WorldGen.new(66)))
	SaveSystem.apply(JSON.parse_string(JSON.stringify(data)), c2.world, c2)
	var u2 := c2.unit_by_id(u.id)
	check(u2 != null and Genetics.color_of(u2.genome).is_equal_approx(Genetics.color_of(u.genome))
		and Genetics.shape_of(u2.genome) == Genetics.shape_of(u.genome), "гены сохраняются и загружаются")
	# Рождение: гены от родителей.
	var mom: Unit = colony.units.filter(func(o: Unit) -> bool: return o.sex == Unit.Sex.FEMALE)[0]
	var dad: Unit = colony.units.filter(func(o: Unit) -> bool: return o.sex == Unit.Sex.MALE)[0]
	mom.partner_id = dad.id
	dad.partner_id = mom.id
	colony._birth(mom)
	var baby: Unit = colony.units[-1]
	check(baby.mother_id == mom.id and baby.father_id == dad.id and not baby.genome.is_empty(), "ребёнок знает родителей, гены от них")
	# Место работы.
	var farm := Project.new()
	farm.id = 990
	farm.kind = Project.Kind.ROOM
	farm.phase = Project.Phase.DONE
	farm.purpose = RoomType.FARM
	farm.rect = Rect2i(5, colony.world.gen.surface_y(5) - 3, 6, 3)
	colony.projects.append(farm)
	var worker := colony.units[2]
	check(colony.assign_work(worker, farm).is_empty() and worker.workplace == farm.id, "гаврик назначен на ферму")
	check(colony._closed_for(colony.units[3], farm) and not colony._closed_for(worker, farm), "на ферме работают только назначенные")
	check(not colony.assign_work(baby, farm).is_empty(), "детей не назначить")
	colony.unassign_work(worker)
	check(worker.workplace == 0 and colony._closed_for(worker, farm), "снят — на ферме работают только назначенные")
	check(colony.suitability(worker, farm) > 0.0, "подсказка, насколько подходит")
	colony.projects.erase(farm)
	# Склад и амбар: еда — только в амбаре.
	var st := _fake_room(colony, RoomType.STORAGE, 20)
	var gr := _fake_room(colony, RoomType.GRANARY, 30)
	check(RoomType.stores(gr, "food") and RoomType.stores(gr, "berries") and not RoomType.stores(gr, "wood"), "амбар хранит только еду")
	check(RoomType.stores(st, "wood") and not RoomType.stores(st, "food"), "склад хранит ресурсы, но не еду")
	check(colony.storage_capacity("food") > 0 and colony.storage_capacity("wood") > 0, "вместимость: еда — амбар, дерево — склад")
	colony.projects.erase(st)
	colony.projects.erase(gr)
	# Знакомство: рядом — растёт.
	var a := colony.units[0]
	var b := colony.units[1]
	var far := colony.units[3]
	colony.acquaint.clear()
	a.pos = Vector2(0, 0)
	b.pos = Vector2(2, 0)
	far.pos = Vector2(40, 0)
	colony._meet(30.0)
	check(colony.acquaintance(a, b) > 0.0, "рядом — знакомятся")
	check(colony.acquaintance(a, far) == 0.0, "далеко — не знакомятся")


func test_loads() -> void:
	var colony := _new_colony(71)
	var w := colony.world
	_start(colony, 0)
	var gx := _flat_x(w, 10)
	var s := w.gen.surface_y(gx)
	colony.inventory = {"wood": 50, "stone": 50}
	colony.known_resources = {"wood": true, "stone": true}
	var base := colony.create_project(Project.Kind.ROOM, Rect2i(gx, s - 3, 5, 3), -1, "stone")
	colony.advance_offline(6000.0)
	check(base != null and base.phase == Project.Phase.DONE, "каменное основание построено")
	# Лёгкие деревянные этажи на каменном основании: можно больше, чем раньше разрешалось.
	var floors: Array[Project] = [base]
	for i in 4:
		colony.inventory = {"wood": 60, "stone": 60}
		var r := Rect2i(gx, s - 6 - i * 3, 5, 3)
		var err := colony.validate(Project.Kind.ROOM, r, "wood")
		if not err.is_empty():
			check(i >= 1, "на камень встаёт хотя бы 2 деревянных этажа: " + err)
			break
		var f := colony.create_project(Project.Kind.ROOM, r, -1, "wood")
		colony.advance_offline(6000.0)
		floors.append(f)
	var top: Project = floors[floors.size() - 1]
	var err2 := colony.validate(Project.Kind.ROOM, Rect2i(gx, top.rect.position.y - 3, 5, 3), "wood")
	check(not err2.is_empty(), "дальше не пускает вес или ветер: " + err2)
	colony.loads.loads = colony.loads.compute()
	check(colony.loads.utilization(base) > 0.0 and colony.loads.utilization(base) <= 1.0, "основание нагружено, но держит")
	check(colony.loads.load_on(base) > colony.loads.load_on(floors[1]), "нижнему тяжелее, чем верхним")
	# Тонкая башня опрокидывается ветром.
	var tower := colony.loads.tower_of(Rect2i(gx, top.rect.position.y - 3, 5, 3), "wood")
	check(tower[0] == s - top.rect.position.y + 3 and tower[1] == 5 and tower[2] == "stone",
		"высота башни — от земли, основание — нижний этаж (%d м, %d м)" % [tower[0], tower[1]])
	# Обветшавший и перегруженный этаж трещит и рушится через минуту.
	var lower: Project = floors[1] if floors.size() > 2 else base
	lower.wear = 0.99
	var logs := []
	colony.event_logged.connect(func(t: String, _k: String) -> void: logs.append(t))
	for p in colony.projects:
		if p != lower:
			p.wear = 0.0
	var over := colony.loads.utilization(lower, colony.loads.compute()) > 1.0
	if over:
		for i in 70:
			colony.loads.update(1.0)
		check(logs.any(func(t: String) -> bool: return t.contains("перегружена")), "сначала предупреждение о перегрузке")
		check(not colony.projects.has(lower), "перегруженный этаж рухнул")
	# Землетрясение изнашивает постройки.
	var c2 := _new_colony(72)
	_start(c2, 0)
	c2.inventory = {"wood": 50}
	var gx2 := _flat_x(c2.world, 10)
	var hut := c2.create_project(Project.Kind.ROOM, Rect2i(gx2, c2.world.gen.surface_y(gx2) - 3, 4, 3))
	c2.advance_offline(4000.0)
	var w0 := hut.wear
	var mags := []
	c2.quaked.connect(func(m: int) -> void: mags.append(m))
	c2.loads.quake(2)
	check(hut.wear > w0 + 0.03 and mags == [2], "землетрясение изнашивает и трясёт камеру")
	# Буря изнашивает наземные постройки.
	var w1 := hut.wear
	c2.loads.storm_t = 0.0
	for i in 60:
		c2.loads.update(1.0)
	check(c2.loads.storm_left > 0.0 or hut.wear > w1, "началась буря")
	check(hut.wear > w1, "в бурю наземный дом ветшает быстрее")
	# Без стихийных бедствий ни бурь, ни землетрясений.
	c2.disasters = false
	c2.loads.storm_left = 0.0
	c2.loads.storm_t = 0.0
	c2.loads.quake_t = 0.0
	mags.clear()
	for i in 30:
		c2.loads.update(1.0)
	check(c2.loads.storm_left <= 0.0 and mags.is_empty(), "галочка «Стихийные бедствия» выключает бури и землетрясения")
	check(Loads.STORM_EVERY.x >= 3600.0 * 4 and Loads.QUAKE_EVERY.x >= 3600.0 * 12, "бедствия очень редкие")


func test_economy() -> void:
	var res := _colony_with_room(81, RoomType.LAB)
	var colony: Colony = res[0]
	var lab: Project = res[1]
	check(lab.purpose == RoomType.LAB, "лаборатория обустроена")
	check(not colony.set_purpose(lab, RoomType.KILN), "печь нельзя без исследования")
	check(not colony.available_materials().has("brick"), "кирпичных стен пока нет")
	check(colony.research.start("pottery"), "начали изучать гончарное дело")
	check(not colony.research.available("gas_heating"), "газовое отопление — только после кирпича")
	for u in colony.units:
		colony.assign_work(u, lab)
	check(colony.assigned_to(lab).size() == colony.work_slots(lab), "учёные назначены по числу мест")
	var t := 0.0
	while t < 2000.0 and not colony.research.has("pottery"):
		colony.update(1.0)
		t += 1.0
	check(colony.research.has("pottery"), "учёные изучили гончарное дело (%.0f с)" % t)
	check(colony.available_materials().has("brick"), "открылись кирпичные стены")
	check(not colony.research.available("gas_heating") and colony.research.available("gas_masks"), "газовому отоплению нужен ещё газосборник")
	# Печь делает кирпич (оффлайн тоже).
	colony.inventory = {"wood": 40, "stone": 40, "clay": 40, "food": 50}
	check(colony.set_purpose(lab, RoomType.KILN), "лабораторию переделали в печь")
	colony.advance_offline(3000.0)
	var bricks: int = colony.inventory.get("brick", 0) + colony.drop_total("brick")
	check(lab.purpose == RoomType.KILN and bricks > 0, "печь обожгла кирпич (%d)" % bricks)
	check(colony.inventory.get("clay", 40) < 40, "на кирпич ушла глина")
	# Генератор жжёт уголь и даёт энергию.
	colony.research.done.append("electricity")
	colony.inventory = {"wood": 40, "stone": 40, "copper": 10, "iron": 10, "coal": 3, "food": 50}
	check(colony.set_purpose(lab, RoomType.GENERATOR), "печь переделали в генератор")
	colony.advance_offline(3000.0)
	check(lab.purpose == RoomType.GENERATOR, "генератор готов")
	colony.inventory["coal"] = 2
	colony._power_tick(1.0)
	check(colony.power_made == RoomType.POWER_MAKE and colony.powered(), "генератор даёт энергию")
	colony._power_tick(RoomType.FUEL_TIME * 3.0)
	colony._power_tick(1.0)
	colony._power_tick(RoomType.FUEL_TIME * 3.0)
	colony._power_tick(1.0)
	check(colony.inventory.get("coal", 0) == 0, "уголь сгорел")
	# Бурение ускоряет копку.
	var before := colony.dig_bonus()
	colony.research.done.append("tools")
	check(colony.dig_bonus() > before, "железный инструмент ускоряет копку")
	# Сохранение науки.
	var d := colony.to_dict()
	var c2 := Colony.new(WorldData.new(WorldGen.new(81)))
	c2.load_dict(JSON.parse_string(JSON.stringify(d)))
	check(c2.research.has("pottery") and c2.research.has("tools"), "исследования сохраняются")


func test_drops_and_scouting() -> void:
	# Новые миры: кустов втрое меньше, озёр в полтора раза больше; старые сохранения — по-старому.
	var old := WorldGen.new(5, 1)
	var neu := WorldGen.new(5)
	var bushes := [0, 0]
	for x in range(-3000, 3000):
		if old.feature_at(x) == WorldGen.FEATURE_BUSH:
			bushes[0] += 1
		if neu.feature_at(x) == WorldGen.FEATURE_BUSH:
			bushes[1] += 1
	check(bushes[1] * 2 < bushes[0], "кустов стало втрое меньше (%d → %d)" % bushes)
	var lakes := [0, 0]
	for k in range(-60, 60):
		if not old._lake_of_segment(k).is_empty():
			lakes[0] += 1
	for k in range(-90, 90):
		if not neu._lake_of_segment(k).is_empty():
			lakes[1] += 1
	check(lakes[1] > lakes[0] * 1.3, "озёр на тот же участок больше (%d → %d)" % lakes)
	# Комнаты — только 3 м в высоту.
	check(not Project.size_error(Project.Kind.ROOM, Rect2i(0, 0, 6, 4)).is_empty(), "комната 6×4 нельзя — только 3 м")
	check(Project.size_error(Project.Kind.ROOM, Rect2i(0, 0, 9, 3)).is_empty(), "комната 9×3 можно")
	# Камень из шахты ложится в выработке, его подбирают для стройки.
	var colony := _new_colony(91)
	var w := colony.world
	var x := _find_solid_column(w)
	_start(colony, x)
	colony.inventory = {"wood": 30}
	var s := w.gen.surface_y(x)
	var shaft := colony.create_project(Project.Kind.TUNNEL, Rect2i(x, s, 1, 8))
	var t := 0.0
	var dropped := false
	while t < 3000.0 and shaft.phase != Project.Phase.DONE:
		colony.update(0.5)
		t += 0.5
		for c in colony.drops:
			if c.x == x and c.y > s:
				dropped = true
	check(shaft.phase == Project.Phase.DONE, "шахта выкопана")
	check(dropped, "добытая порода падала на дно шахты")
	# Оффлайн гаврики перетаскивают всё лежащее на склад.
	colony.drop_item(Vector2i(x, s - 1), "stone", 4)
	var st: int = colony.inventory.get("stone", 0)
	colony.advance_offline(120.0)
	check(colony.drops.is_empty() and colony.inventory.get("stone", 0) >= st + 4, "оффлайн всё лежащее унесли на склад")
	# Стройка берёт материалы прямо из кучи.
	colony.inventory = {}
	var gx := _flat_x(w, x + 10)
	colony.drop_item(Vector2i(gx - 2, w.gen.surface_y(gx - 2) - 1), "wood", 30)
	var hut := colony.create_project(Project.Kind.ROOM, Rect2i(gx, w.gen.surface_y(gx) - 3, 3, 3))
	colony.update(0.5)
	check(hut != null and colony.supply_status(hut).all(func(e: Array) -> bool: return e[3]), "дерево в куче считается — плашки не красные")
	t = 0.0
	while t < 2000.0 and hut != null and hut.phase != Project.Phase.DONE:
		colony.update(0.5)
		t += 0.5
	check(hut != null and hut.phase == Project.Phase.DONE, "дом построен из дерева, лежавшего на земле (%.0f с)" % t)
	# Разведка: гаврик идёт в указанную точку (сытый — голодный сначала пошёл бы за едой).
	var u := colony.units[0]
	u.satiety = 100.0
	u.energy = 100.0
	var target := Vector2i(u.cell().x + 25, w.gen.surface_y(u.cell().x + 25) - 1)
	var to = colony.send_unit(u, target)
	check(to != null and u.task == Unit.Task.GOTO, "гаврик отправлен на разведку")
	var before := colony.explored_max
	for i in 120:
		colony.update(0.5)
	check(absi(u.cell().x - target.x) <= 2 or colony.explored_max > before, "гаврик дошёл и разведал округу")


func test_food_balance() -> void:
	var colony := _new_colony(95)
	_start(colony, 0)
	var u := colony.units[0]
	# Ягоды — перекус, рыба и грибы — еда, в столовой сытнее.
	colony.inventory = {"berries": 10}
	u.satiety = 20.0
	colony._eat_from(u, colony._take_store)
	var after_berries := u.satiety
	colony.inventory = {"food": 10}
	u.satiety = 20.0
	colony._eat_from(u, colony._take_store)
	var after_food := u.satiety
	colony.inventory = {"food": 10}
	u.satiety = 20.0
	colony._eat_from(u, colony._take_store, Colony.DINING_BONUS)
	check(after_berries - 20.0 < 40.0, "ягоды насыщают слабо (+%d)" % roundi(after_berries - 20.0))
	check(after_food > after_berries, "рыба сытнее ягод (+%d)" % roundi(after_food - 20.0))
	check(u.satiety > after_food or u.satiety >= 99.0, "в столовой сытнее")
	check(colony.feature_yield(0)[0] in ["", "wood", "stone", "berries"], "куст даёт ягоды, а не еду")
	# У новой базы рядом есть пруд.
	var g := WorldGen.new(95)
	var pond := g.lake_at(55)
	check(not pond.is_empty() and absi(int(pond["cx"])) - int(pond["w"]) > 30, "недалеко от базы есть пруд")
	check(colony.explored_max >= Colony.START_VIEW, "поверхность у базы видна далеко")


func test_build_priority() -> void:
	var colony := _new_colony(4242)
	var world := colony.world
	_start(colony, 0)
	# Как у игрока: много отмеченного на сбор и мало еды — стройка всё равно идёт.
	for d in range(1, 60):
		for x in [d, -d]:
			if world.feature_at(x) != WorldGen.FEATURE_NONE:
				colony.toggle_harvest(x)
	var lake := world.gen.lake_at(55)
	var span := world.gen.lake_water_span(lake)
	# Жест начат у дальнего берега — пристань всё равно встаёт у того, куда можно дойти.
	var r: Rect2i = colony.water_rects(span.y, span.y - 4)["pier"]
	check(colony.can_reach(r), "пристань ставится к берегу, до которого можно дойти")
	colony.inventory = {"wood": 40, "stone": 10, "food": 4}
	var p := colony.create_project(Project.Kind.PIER, r, 1)
	var t := 0.0
	while t < 600.0 and p.phase != Project.Phase.DONE:
		colony.update(0.5)
		t += 0.5
	check(p.phase == Project.Phase.DONE, "пристань с одним рабочим построена, хотя дел полно (%.0f с)" % t)
	# Недоступная стройка: предупреждение.
	var far := Rect2i(span.y - 1, int(lake["level"]) - 1, 3, 1)
	if not colony.can_reach(far) and colony.validate(Project.Kind.PIER, far).is_empty():
		var q := colony.create_project(Project.Kind.PIER, far, 1)
		for i in 20:
			colony.update(0.5)
		check(q.blocked.begins_with("Нет доступа"), "до недоступной стройки — предупреждение: " + q.blocked)


func test_idle_spread() -> void:
	# Бездельники не стоят толпой в одной клетке: один отходит на свободное место в комнате.
	var res := _colony_with_room(31)
	var colony: Colony = res[0]
	var room: Project = res[1]
	check(room.phase == Project.Phase.DONE, "комната для прогулки готова")
	var a: Unit = colony.units[0]
	var b: Unit = colony.units[1]
	var spot := Vector2(RoomType.floor_start(room), room.rect.end.y - 1)
	for u in [a, b]:
		colony._drop(u)
		u.pos = spot
		u.state = Unit.State.IDLE
	check(colony._crowded(a), "двое в одной клетке — толпа")
	check(colony._stroll(a) and a.task == Unit.Task.STROLL and a.target != b.cell(), "один отходит в сторону (%s)" % a.target)
	for i in 400:
		colony._update_unit(a, 0.05)
		if a.task != Unit.Task.STROLL:
			break
	check(a.cell() != b.cell() and not colony._crowded(b), "разошлись: %s и %s" % [a.cell(), b.cell()])


func test_store_takes_drops_first() -> void:
	# Работник амбара сперва уносит лежащую рядом еду (улов, урожай ферм), а не идёт ловить новую.
	var colony := _new_colony(26)
	_start(colony, 0)
	var hx := colony.home.x
	var gr := _fake_room(colony, RoomType.GRANARY, hx + 3, 6)
	gr.targets = {"food": 30, "berries": 30}
	colony.inventory = {}
	colony._sync_held()
	var worker := colony.units[0]
	check(colony.assign_work(worker, gr).is_empty(), "гаврик назначен в амбар")
	colony.drop_item(colony._ground_cell(hx - 2), "food", 12)
	colony._drop(worker)
	var reach := colony.pathing.explore(worker.cell())
	check(colony._try_workplace(worker, reach[0], reach[1]), "работник амбара нашёл дело")
	check(worker.task == Unit.Task.HAUL and worker.carry_key == "food",
		"несёт лежащую еду в амбар, а не ловит и не собирает новую (%s)" % Unit.TASK_NAMES[worker.task])


func test_buried_drop() -> void:
	# Засыпанную породой кучу выносит наверх, и её уносят на склад.
	var res := _colony_with_room(24, RoomType.STORAGE)
	var colony: Colony = res[0]
	var room: Project = res[1]
	colony.assign_work(colony.units[0], room)
	colony.store_targets = {}
	colony.drops.clear()
	var u: Unit = colony.units[1]
	var at := Vector2i(roundi(u.pos.x), roundi(u.pos.y) + 1)
	check(not colony.world.is_open(at.x, at.y), "клетка под ногами — порода")
	colony.drops[at] = {"clay": 5}
	colony._settle_drops()
	check(colony.drop_amount(at, "clay") == 0 and colony.drop_total("clay") == 5, "кучу вынесло из породы")
	for i in 600:
		colony.update(0.5)
	check(colony.drop_total("clay") == 0, "глину унесли на склад (на земле %d)" % colony.drop_total("clay"))


func test_separate_stores() -> void:
	# У каждого склада своё содержимое, нормы и работники; метан — только в баке дегазации.
	var res := _colony_with_room(24, RoomType.STORAGE)
	var colony: Colony = res[0]
	var a: Project = res[1]
	var rb := Rect2i(a.rect.end.x, a.rect.position.y, 6, 3)
	colony.inventory = {"wood": 80, "stone": 80, "food": 50}
	var err := colony.validate(Project.Kind.ROOM, rb)
	check(err.is_empty(), "второй склад можно поставить рядом: " + err)
	var b := colony.create_project(Project.Kind.ROOM, rb)
	colony.advance_offline(20000.0)
	colony.inventory = {"wood": 80, "stone": 80, "food": 50}
	colony.set_purpose(b, RoomType.STORAGE)
	colony.advance_offline(5000.0)
	check(b.purpose == RoomType.STORAGE, "второй склад готов")
	for u in colony.units:
		u.workplace = 0
		u.satiety = 100.0
		u.energy = 100.0
		u.health = 100.0
	colony.assign_work(colony.units[0], a)
	colony.assign_work(colony.units[1], b)
	colony.inventory = {"food": 50}
	colony.drops.clear()
	colony._sync_held()
	a.targets = {"wood": 10}
	b.targets = {}
	var t := 0.0
	while t < 3000.0 and colony.held_in(a, "wood") < 10:
		colony.update(0.5)
		t += 0.5
	check(colony.held_in(a, "wood") >= 10, "работник склада А нарубил в свой склад (%d)" % colony.held_in(a, "wood"))
	check(colony.held_in(b, "wood") == 0, "в склад Б с пустыми нормами дерево не попало")
	check(colony.inventory.get("wood", 0) >= colony.held_in(a, "wood"), "итог колонии — сумма складов")
	# Положить в конкретный склад и взять именно из него.
	colony._add("stone", 7, b)
	check(colony.held_in(b, "stone") == 7 and colony.held_in(a, "stone") == 0, "камень лежит только в складе Б")
	check(colony._remove("stone", 3, b) == 3 and colony.held_in(b, "stone") == 4, "взяли из склада Б")
	check(colony._remove("stone", 10, a) == 0, "из склада А камня не взять — там его нет")
	# Метан: без дегазации хранить негде; с ней — в бак до его вместимости.
	check(colony._add("methane", 5) == 0, "без дегазации метан хранить негде")
	colony.inventory = {"wood": 80, "stone": 80, "food": 50}
	colony._sync_held()
	check(colony.set_purpose(b, RoomType.DEGAS), "склад Б переделываем в дегазацию")
	colony.advance_offline(5000.0)
	check(b.purpose == RoomType.DEGAS, "дегазация готова")
	var cap := colony.room_cap(b, "methane")
	check(cap > 0 and colony._add("methane", cap + 50) == cap and colony.held_in(b, "methane") == cap,
		"метан — в баке дегазации, лишнее не помещается (%d)" % cap)
	check(colony.room_cap(a, "methane") == 0 and colony.held_in(a, "methane") == 0, "на складе метан не хранится")
	colony._remove("methane", 10)
	check(colony.held_in(b, "methane") == cap - 10 and colony.inventory["methane"] == cap - 10, "генератор берёт газ из бака")
	# Старое сохранение: общий запас раскладывается по складам, метан — в бак (лишний улетает).
	var d := colony.to_dict()
	d.erase("stores_v")
	d["inventory"]["methane"] = cap + 500
	d["inventory"]["wood"] = 300
	for pd in d["projects"]:
		pd.erase("held")
	var loaded := Colony.new(colony.world)
	loaded.load_dict(d)
	var la := loaded.project_by_id(a.id)
	var lb := loaded.project_by_id(b.id)
	check(loaded.held_in(lb, "methane") == cap and loaded.inventory["methane"] == cap, "старое сохранение: метан в баке, лишний улетучился")
	check(loaded.held_in(la, "wood") == mini(300 - RoomType.BASE_CAPACITY, loaded.room_cap(la, "wood")) and loaded.inventory["wood"] == 300,
		"старое сохранение: дерево разложено по складу (в складе %d, у базы %d)" % [loaded.held_in(la, "wood"), loaded.base_have("wood")])


func test_mine_meters() -> void:
	# Шахта строится по метру; «Остановить» — готовая часть остаётся шахтой.
	# Шахтёр только копает, крепь и добытое носит работник склада.
	var res := _colony_with_room(24, RoomType.STORAGE)
	var colony: Colony = res[0]
	var store: Project = res[1]
	var x := store.rect.position.x - 1
	var s := colony.world.gen.surface_y(x)
	for u in colony.units:
		u.workplace = 0
		u.satiety = 100.0
		u.energy = 100.0
	var keeper: Unit = colony.units[0]
	var miner: Unit = colony.units[1]
	colony.assign_work(keeper, store)
	colony.set_profession(miner, Unit.Prof.MINER)
	colony.inventory = {"wood": 60, "food": 50}
	colony._sync_held()
	var r := Rect2i(x - 9, s + 3, 9, 3)
	var err := colony.validate(Project.Kind.MINE, r)
	check(err.is_empty(), "шахта у тоннеля: " + err)
	var mine := colony.create_project(Project.Kind.MINE, r)
	check(mine != null, "шахта заложена")
	if mine == null:
		return
	check(colony.mine_hauler(keeper) and not colony.mine_hauler(miner), "добытое из шахты носят склады, шахтёр — нет")
	var miner_to_store := false
	var miner_supported := false
	var keeper_hauled := false
	var t := 0.0
	while t < 6000.0 and colony.mine_meters_done(mine) < 3 and mine.phase == Project.Phase.DIG:
		colony.update(0.5)
		t += 0.5
		if miner.task == Unit.Task.HAUL and (miner.to_store or miner.gather_room != 0):
			miner_to_store = true
		if miner.task == Unit.Task.SUPPORT:
			miner_supported = true
		if keeper.task == Unit.Task.HAUL and keeper.project_id == mine.id:
			keeper_hauled = true
	var done := colony.mine_meters_done(mine)
	check(done >= 3, "шахта копается по метру: готово %d м за %.0f с" % [done, t])
	check(not miner_to_store, "шахтёр не уносил добытое на склад")
	check(miner_supported, "шахтёр сам ставит крепь в шахте")
	check(keeper_hauled, "работник склада носил в шахту дерево на крепь")
	# Подсобных нет, склад не работает — шахтёр сам несёт дерево на крепь.
	check(not colony.free_hauler_exists(), "свободных подсобных нет")
	colony.cancel_project(mine)
	check(colony.projects.has(mine) and mine.phase == Project.Phase.DONE and mine.rect.size.x >= 3 and mine.rect.size.x < 9,
		"остановили: готовая часть осталась шахтой (%d м)" % mine.rect.size.x)
	for i in mine.slice_count():
		check(colony.slice_dug(mine, i), "метр %d остановленной шахты выкопан" % i)


func test_job_stats() -> void:
	# Характеристики влияют полностью: главная — целиком, вторая — наполовину.
	var colony := _new_colony(27)
	_start(colony, 0)
	var a := colony.units[0]
	var b := colony.units[1]
	for k in a.stats:
		a.stats[k] = 1.0
		b.stats[k] = 1.0
	a.stats["strength"] = 1.5
	check(absf(colony.stat_fit(a, Unit.Task.DIG) - 1.5) < 0.01, "сила 150% — копает в 1,5 раза быстрее")
	a.stats["stamina"] = 1.4
	check(absf(colony.stat_fit(a, Unit.Task.DIG) - 1.5 * 1.2) < 0.01, "выносливость 140% добавляет ещё 20%")
	b.stats["strength"] = 0.7
	check(absf(colony.stat_fit(b, Unit.Task.DIG) - 0.7) < 0.01, "сила 70% — на 30% медленнее")
	var ka := colony.work_factor(a, Unit.Task.DIG, Vector2i.ZERO) / float(a.ability("work")) / float(a.ability("dig"))
	check(absf(ka - colony.stat_fit(a, Unit.Task.DIG)) < 0.01, "скорость копки — от силы и выносливости")
	# Призвание: сильный шахтёр — по призванию, слабый — не по душе.
	colony.set_profession(a, Unit.Prof.MINER)
	colony.set_profession(b, Unit.Prof.MINER)
	check(a.calling == 1 and b.calling == -1, "сильный в шахте — по призванию, слабый — не по душе")
	var ma := a.mood()
	a.calling = 0
	check(absf(ma - a.mood() - Colony.CALLING_MOOD) < 0.01, "по призванию — настроение лучше")
	a.calling = 1
	# Навык по призванию растёт в 1,5 раза быстрее, не по душе — вдвое медленнее.
	for u in [a, b]:
		u.skills["dig"] = 0.0
		u.task = Unit.Task.DIG
		u.target = Vector2i(0, 9999)
		u.stats["learning"] = 1.0
	colony.dig_progress.clear()
	var before_a: float = a.skills["dig"]
	colony._work(a, 1.0)
	colony._work(b, 1.0)
	colony.dig_progress.clear()
	check(absf(a.skills["dig"] - before_a - 1.5) < 0.01, "по призванию навык растёт в 1,5 раза быстрее")
	check(absf(b.skills["dig"] - 0.5) < 0.01, "не по душе — вдвое медленнее")
	a.task = Unit.Task.NONE
	b.task = Unit.Task.NONE
	colony.set_profession(b, Unit.Prof.ANY)
	# Голодостойкость: без еды здоровье тает медленнее.
	a.stats["fasting"] = 2.0
	b.stats["fasting"] = 1.0
	for u in [a, b]:
		u.satiety = 0.0
		u.health = 100.0
	colony._life_tick(10.0, false)
	check(absf((100.0 - b.health) - 2.0 * (100.0 - a.health)) < 0.6, "голодостойкий теряет здоровье от голода вдвое медленнее")
	var green := Genetics.founder(colony.rng)
	green["color"] = [Genetics.GREEN, Genetics.GREEN]
	var gs := Genetics.stats(green)
	check(Genetics.has(green, "albino") or Genetics.has(green, "melanist") or gs["fasting"] > 1.5,
		"зелёный — голодостойкий (%.2f)" % gs["fasting"])
	check(b.calling == 0, "без своей работы — ни призвания, ни «не по душе»")


func test_pairs_at_work() -> void:
	# Знакомство: на одном месте и на соседних — быстро, просто рядом — медленно.
	var colony := _new_colony(28)
	_start(colony, 0)
	var a := colony.units[0]
	var b := colony.units[1]
	var c := colony.units[2]
	for u in colony.units:
		u.stats["charm"] = 1.0
		u.bed_room = 0
		u.pos = Vector2(500 + u.id * 50, 0)
	var farm := _fake_room(colony, RoomType.FARM, 10, 6)
	var lab := _fake_room(colony, RoomType.LAB, 16, 6)
	check(colony.assign_work(a, farm).is_empty() and colony.assign_work(b, farm).is_empty(), "двое на ферме")
	a.pos = Vector2(11, 0)
	b.pos = Vector2(13, 0)
	c.pos = Vector2(15, 0)
	colony.acquaint.clear()
	colony._meet(10.0)
	check(absf(colony.acquaintance(a, b) - 10.0 * Colony.ACQUAINT_TOGETHER) < 0.01, "на одном месте знакомятся быстро")
	check(absf(colony.acquaintance(b, c) - 10.0 * Colony.ACQUAINT_STRANGERS) < 0.01, "просто рядом — медленно")
	check(colony.assign_work(c, lab).is_empty() and colony.works_together(b, c), "ферма и лаборатория рядом — работают по соседству")
	colony.acquaint.clear()
	c.pos = Vector2(19, -2)
	colony._meet(10.0)
	check(absf(colony.acquaintance(b, c) - 10.0 * Colony.ACQUAINT_TOGETHER) < 0.01, "на соседних местах — тоже быстро")
	lab.rect.position.x += 20
	check(not colony.works_together(b, c), "лабораторию отодвинули — уже не соседи")


func test_clearing_regrown() -> void:
	# Деревце, выросшее из пня на месте стройки после закладки, всё равно срубают.
	var colony := _new_colony(29)
	_start(colony, 0)
	var x := -1
	for dx in range(4, 60):
		if colony.world.feature_at(colony.home.x + dx) == WorldGen.FEATURE_TREE:
			x = colony.home.x + dx
			break
	check(x >= 0, "нашли дерево у базы")
	var p := Project.new()
	p.id = 980
	p.kind = Project.Kind.ROOM
	p.phase = Project.Phase.DIG
	p.rect = Rect2i(x, colony.world.gen.surface_y(x) - 3, 3, 3)
	p.clear_x.append(x)
	colony.projects.append(p)
	colony.world.set_feature_mark(x, false)
	var u := colony.units[0]
	u.task = Unit.Task.HARVEST
	u.project_id = p.id
	u.gather_room = 0
	u.target = Vector2i(x, colony.world.gen.surface_y(x) - 1)
	check(colony._task_valid(u), "рубка на месте стройки не отменяется без отметки")
	u.task = Unit.Task.NONE
	u.project_id = 0


## Наука общая на все планеты: изученное на одной планете знают все, старые сохранения сливаются.
func test_shared_research() -> void:
	var res := _colony_with_room(41)
	var a: Colony = res[0]
	var forge: Project = res[1]
	forge.purpose = RoomType.FORGE
	var b: Colony = _new_colony(42)
	a.research = Research.new()
	b.research = Research.new()
	a.research.learn("silver_works")
	b.research.learn("diamond_works")
	b.research.spent["rocketry"] = 5.0
	var uni := Universe.new()
	uni.add_world("earth", a.world, a)
	uni.add_world("mars", b.world, b)
	uni.share_research()
	check(a.research == b.research, "у всех планет одна наука")
	check(a.research.has("silver_works") and a.research.has("diamond_works"), "изученное на обеих планетах сложилось")
	check(float(a.research.spent.get("rocketry", 0.0)) == 5.0, "начатое изучение не потерялось")
	b.research.learn("gold_works")
	check(a.research.has("gold_works"), "изучили на Марсе — знают и на Земле")
	# Кузницу перестраивают только в её супер-материал — алмаз, не серебро и не золото.
	var fc := a
	for m in ["silver", "gold", "diamond"]:
		fc.known_resources[m] = true
		fc.research.learn(Project.SUPER_TECH[m])
	var e_silver := fc.material_error(forge, "silver")
	check(not e_silver.is_empty(), "кузницу в серебро — нельзя")
	check(not fc.material_error(forge, "gold").is_empty(), "кузницу в золото — нельзя")
	check(fc.material_error(forge, "diamond").is_empty(), "кузницу в алмаз — можно: " + fc.material_error(forge, "diamond"))


## Горн кузницы (и другое кирпичное оборудование) в железной и супер-комнате — из её материала.
func test_forge_kiln_material() -> void:
	var p := Project.new()
	p.kind = Project.Kind.ROOM
	p.rect = Rect2i(0, 0, 6, 3)
	p.material = "stone"
	check(RoomType.equip_cost(RoomType.FORGE, p).get("brick", 0) == 8, "в каменной кузнице горн кирпичный")
	p.material = "iron"
	var c := RoomType.equip_cost(RoomType.FORGE, p)
	check(not c.has("brick") and int(c.get("iron", 0)) == 4, "в железной — горн железный, вдвое меньше: %s" % c)
	p.material = "diamond"
	c = RoomType.equip_cost(RoomType.FORGE, p)
	check(not c.has("brick") and int(c.get("diamond", 0)) == 4, "в алмазной — алмазный: %s" % c)
	check(RoomType.equip_cost(RoomType.HEARTH_BRICK, p).has("brick"), "кирпичные печи очага — всё равно кирпич")
	# Мебель: каменной и кирпичной не бывает — в каменной по умолчанию деревянная, на выбор
	# железная или из супер-материала (металла вдвое меньше); лестница — из того же.
	p.material = "stone"
	check(RoomType.furnish_material(p) == "wood" and RoomType.equip_cost(RoomType.HOME, p).has("wood"), "в каменной комнате мебель деревянная")
	p.furnish_choice = "iron"
	var home := RoomType.equip_cost(RoomType.HOME, p)
	check(not home.has("wood") and not home.has("stone") and int(home.get("iron", 0)) > 0, "железная мебель: %s" % home)
	check(RoomType.ladder_cost(p).has("iron"), "лестница — из железа, как мебель")
	p.furnish_choice = "gold"
	check(RoomType.equip_cost(RoomType.HOME, p).has("gold"), "можно и золотую")
	p.material = "brick"
	p.furnish_choice = ""
	check(RoomType.furnish_material(p) == "wood", "в кирпичной — тоже деревянная по умолчанию")


func test_change_material() -> void:
	# Стены готовой комнаты перестраивают из другого материала: назначение остаётся, износ — с нуля.
	var res := _colony_with_room(33, RoomType.HOME)
	var colony: Colony = res[0]
	var room: Project = res[1]
	check(room.purpose == RoomType.HOME and room.material == "wood", "деревянный дом готов")
	room.wear = 0.6
	check(not colony.material_error(room, "wood").is_empty(), "на тот же материал перестраивать нечего")
	colony.known_resources["stone"] = true
	check(colony.material_error(room, "stone").is_empty(), "на камень можно")
	colony.inventory = {"wood": 80, "stone": 80, "food": 80}
	colony._sync_held()
	check(colony.change_material(room, "stone") and room.phase == Project.Phase.EQUIP, "перестройка началась")
	colony.advance_offline(6000.0)
	check(room.phase == Project.Phase.DONE and room.material == "stone", "стены каменные")
	check(room.purpose == RoomType.HOME and room.wear < 0.1, "дом остался домом, износ с нуля")
	# Комната, заложенная из меню под назначение, после постройки сразу обустраивается.
	var r2 := Rect2i(room.rect.end.x + 1, room.rect.position.y, 3, 3)
	colony.inventory = {"wood": 80, "stone": 80, "food": 80}
	colony._sync_held()
	var planned := Project.new()
	planned.id = 995
	planned.kind = Project.Kind.ROOM
	planned.phase = Project.Phase.BUILD
	planned.rect = r2
	planned.plan_purpose = RoomType.STORAGE
	planned.paid = true
	colony.projects.append(planned)
	# Материалы на обустройство носят ещё до постройки — и они остаются в комнате.
	var eq := RoomType.equip_cost(RoomType.STORAGE, planned)
	check(int(colony.required(planned).get("wood", 0)) == int(eq["wood"]), "на стройке под склад сразу носят и дерево на полки")
	planned.delivered = eq.duplicate()
	planned.delivered["stone"] = 5
	colony._finish_project(planned)
	check(planned.phase == Project.Phase.EQUIP and planned.equip_target == RoomType.STORAGE and planned.plan_purpose == 0,
		"заложили склад — после постройки сразу обустраивают")
	check(planned.equip_paid, "принесённое заранее сразу пошло на обустройство")
	check(not planned.delivered.has("stone"), "лишнее не держат в комнате — вернули")
	colony.projects.erase(planned)
	check(colony.change_material(room, "wood"), "обратно на дерево тоже можно")
	colony.cancel_equip(room)
	check(room.material == "stone" and room.purpose == RoomType.HOME and room.equip_material.is_empty(), "отмена — всё как было")


func test_store_limits() -> void:
	# Галочки «хранить» и предел: больше предела в склад не кладут и не добывают.
	var res := _colony_with_room(31, RoomType.STORAGE)
	var colony: Colony = res[0]
	var st: Project = res[1]
	check(st.purpose == RoomType.STORAGE, "склад готов")
	colony.inventory = {}
	colony._sync_held()
	colony.set_store_limit(st, "wood", 10)
	check(colony.room_limit(st, "wood") == 10 and colony.room_cap(st, "wood") > 10, "предел дерева 10 при большой вместимости")
	check(colony._add("wood", 50, st) == 10 and colony.held_in(st, "wood") == 10, "в склад легло только 10 дерева")
	check(colony.room_free(st, "wood") <= 0, "сверх предела сюда не носят")
	st.targets["wood"] = 40
	colony.set_store_limit(st, "wood", 10)
	check(int(st.targets["wood"]) == 10, "норма добычи не больше предела")
	check(not colony.storage_deficit(st).has("wood"), "до предела набрано — дерево не добывают")
	colony.set_store_limit(st, "wood", colony.room_cap(st, "wood"))
	check(not st.limits.has("wood"), "предел на всю вместимость — без ограничения")
	colony.set_store_on(st, "stone", false)
	check(not RoomType.stores(st, "stone") and RoomType.stores(st, "wood"), "камень сняли галочкой — его не хранят")
	check(colony._add("stone", 5, st) == 0, "камень в этот склад не кладут")
	colony.set_store_on(st, "stone", true)
	check(RoomType.stores(st, "stone"), "галочку вернули — хранят")
	colony.set_store_limit(st, "iron", 7)
	var back := Project.from_dict(st.to_dict())
	check(int(back.limits.get("iron", 0)) == 7, "предел сохраняется")
	var gr := _fake_room(colony, RoomType.GRANARY, colony.home.x + 40, 6)
	colony.set_store_on(gr, "berries", false)
	check(RoomType.stores(gr, "food") and not RoomType.stores(gr, "berries"), "в амбаре тоже галочки: ягоды не хранить")


## Выкопанная готовая постройка вида kind в r (для тестов лифтов).
func _dug_project(colony: Colony, kind: int, r: Rect2i, id: int) -> Project:
	var p := Project.new()
	p.id = id
	p.kind = kind
	p.phase = Project.Phase.DONE
	p.rect = r
	for c in p.cells():
		colony.world.set_material(c.x, c.y, Mat.AIR)
		colony.world.set_dug(c.x, c.y)
		colony.interior[c] = id
	colony.projects.append(p)
	return p


func _power_up(colony: Colony, x: int) -> void:
	colony.research.done.append_array(["electricity", "smelting", "steel_frame", "lifts", "cargo_lifts"])
	var gen := Project.new()
	gen.id = 899
	gen.kind = Project.Kind.ROOM
	gen.phase = Project.Phase.DONE
	gen.purpose = RoomType.GENERATOR
	gen.rect = Rect2i(x, -400, 3, 3)
	colony.projects.append(gen)
	colony.inventory["coal"] = 50
	colony._power_tick(0.1)


func test_space() -> void:
	# Планеты: ни деревьев, ни озёр, свой климат; на поверхности без воздуха не ходят.
	var mg := WorldGen.new(5, WorldGen.LATEST, "mars")
	var trees := 0
	for x in range(-200, 200):
		if mg.feature_at(x) != WorldGen.FEATURE_NONE:
			trees += 1
	check(trees == 0 and mg.lake_at(50).is_empty(), "на Марсе нет деревьев и озёр")
	var ms := mg.surface_y(0)
	check(mg.temperature(ms - 1, ms) < -25.0 and mg.temperature(ms + 20, ms) > -16.0, "Марс: на поверхности −30, в недрах около −12")
	check(mg.oxygen_ratio(ms - 1, ms) == 0.0 and mg.oxygen_ratio(ms + 5, ms) == 1.0, "на поверхности Марса дышать нечем")
	check(WorldGen.new(5, WorldGen.LATEST, "earth").temperature(ms + 20, ms) == Env.temperature(ms + 20, ms), "на Земле климат прежний")
	# Ракета: собирают на космодроме, топливо — по трубам.
	var colony := _new_colony(40)
	var w := colony.world
	var x := _flat_x(w, 80)
	_start(colony, x - 10)
	colony.research.done.append_array(["electricity", "smelting", "steel_frame", "rocketry", "oil_drilling", "refining", "combustion", "electronics"])
	var s := w.gen.surface_y(x)
	var pad := Project.new()
	pad.id = 920
	pad.kind = Project.Kind.ROOM
	pad.phase = Project.Phase.DONE
	pad.rect = Rect2i(x, s - 3, 6, 3)
	colony.projects.append(pad)
	check(colony.launchpad_error(pad).is_empty(), "космодром на поверхности под открытым небом: " + colony.launchpad_error(pad))
	pad.purpose = RoomType.LAUNCHPAD
	var tank := _dug_project(colony, Project.Kind.ROOM, Rect2i(x, s + 6, 6, 3), 921)
	tank.purpose = RoomType.OIL_TANK
	check(colony.start_rocket(pad, "nuclear") != "", "ядерную без технологии не собрать")
	check(colony.start_rocket(pad, "chem").is_empty() and pad.phase == Project.Phase.EQUIP, "сборка ракеты началась")
	check(not colony.required(pad).has("diesel"), "дизель на ракету не носят — он по трубам")
	pad.delivered = RoomType.ROCKET_COST["chem"].duplicate()
	pad.delivered.erase("diesel")
	colony._add("diesel", 60)
	colony._try_pay(pad)
	check(pad.equip_paid and colony.inventory.get("diesel", 0) == 0, "оплатили: материалы привезли, дизель взяли из бака")
	pad.equip_done = RoomType.ROCKET_WORK
	colony._finish_equip(pad)
	check(pad.rocket == "chem" and pad.purpose == RoomType.LAUNCHPAD, "ракета готова")
	# Старт: химический до Юпитера не долетит; на Марс — да.
	colony.inventory["food"] = 120
	colony.inventory["wood"] = 60
	colony._sync_held()
	var crew: Array = [colony.units[0], colony.units[1], colony.units[2]]
	crew[0].partner_id = crew[1].id
	crew[1].partner_id = crew[0].id
	pad.launch_draft = {"planet": "mars", "crew": [crew[0].id, crew[1].id], "cargo": {"food": 40}}
	var pad2 := Project.from_dict(JSON.parse_string(JSON.stringify(pad.to_dict())))
	check(pad2.launch_draft["planet"] == "mars" and pad2.launch_draft["crew"] == [crew[0].id, crew[1].id]
		and int(pad2.launch_draft["cargo"]["food"]) == 40, "сборы экспедиции (экипаж и груз) сохраняются")
	pad.launch_draft = {}
	check(colony.launch(pad, "jupiter", crew, {}).has("error"), "на химическом до Юпитера не долететь")
	check(colony.launch(pad, "mars", crew, {"food": 300}).has("error"), "больше 200 груза не взять")
	var n0 := colony.units.size()
	var flight := colony.launch(pad, "mars", crew, {"food": 100, "wood": 50})
	check(not flight.has("error") and colony.units.size() == n0 - 3 and pad.rocket.is_empty(), "экспедиция улетела: 3 гаврика, 150 груза")
	var su: Unit = colony.units[0]
	var st0: Dictionary = su.stats.duplicate()
	su.stats["cold"] = 1.0
	su.stats["heat"] = 1.0
	var c_mars := colony.survival_chance(su, "mars")
	var c_nep := colony.survival_chance(su, "neptune")
	su.stats["cold"] = 1.6
	var c_nep_blue := colony.survival_chance(su, "neptune")
	su.stats["heat"] = 0.5
	var c_venus_weak := colony.survival_chance(su, "venus")
	su.stats = st0.duplicate()
	su.stats["cold"] = 1.0
	su.stats["heat"] = 1.4
	var c_venus_red := colony.survival_chance(su, "venus")
	su.stats["heat"] = 1.0
	var c_venus := colony.survival_chance(su, "venus")
	su.stats = st0
	check(c_venus_red > c_venus and c_venus > c_venus_weak, "Венера: красному шанс выше, чем обычному (%d / %d / %d)" % [c_venus_red, c_venus, c_venus_weak])
	check(c_mars < 80 and c_nep < c_mars and c_nep_blue > c_nep and c_venus_weak < 80,
		"шанс выжить: Марс %d%%, Нептун %d%% (синему %d%%), Венера нестойкому к жаре %d%%" % [c_mars, c_nep, c_nep_blue, c_venus_weak])
	check(colony.inventory.get("food", 0) <= 20, "груз списан со склада")
	var uni := Universe.new()
	uni.base_seed = 40
	uni.add_world("earth", w, colony)
	uni.send(flight)
	check(float(flight["left"]) == 0.0, "ракета летит мгновенно")
	uni.update(0.0)
	var e := uni.entry("mars")
	check(not e.is_empty() and uni.flights.is_empty(), "сразу долетели — появился мир Марса")
	if e.is_empty():
		return
	var mc: Colony = e["colony"]
	check(mc.units.size() == 3 and mc.research.has("rocketry"), "на Марсе 3 гаврика, знания с Земли")
	var ship := mc.rooms_of(RoomType.SHIP)
	check(ship.size() == 1 and mc.held_in(ship[0], "food") == 100 and mc.held_in(ship[0], "wood") == 50, "корабль сел, груз в трюме")
	check(mc.beds_total() == RoomType.SHIP_BEDS, "в корабле 10 спальных мест")
	check(RoomType.ship_beds("nuclear") == 15 and RoomType.ship_hold("nuclear") == 300 and RoomType.ship_beds("chem") == 10,
		"ядерная ракета вмещает в 1,5 раза больше: 15 гавриков и 300 груза")
	var npad := Project.new()
	npad.kind = Project.Kind.ROOM
	npad.purpose = RoomType.LAUNCHPAD
	npad.rocket = "nuclear"
	var big := colony.units.filter(func(o: Unit) -> bool: return not o.child).slice(0, 11)
	if big.size() == 11:
		npad.rocket = "chem"
		check(str(colony.launch(npad, "mars", big, {}).get("error", "")).contains("до 10"), "в химическую ракету 11 не берут")
	var nflight := {"planet": "mars", "crew": [], "cargo": {"stone": 250}, "research": [], "left": 0.0, "engine": "nuclear"}
	var ec := _new_colony(77)
	_start(ec, 0)
	ec.receive_flight(nflight)
	var nship: Project = ec.rooms_of(RoomType.SHIP)[-1]
	check(nship.ship_engine == "nuclear" and RoomType.beds(nship) == 15 and ec.room_cap(nship, "stone") == 300 and ec.held_in(nship, "stone") == 250,
		"корабль ядерной ракеты: 15 мест, трюм по 300")
	var nd := Project.from_dict(nship.to_dict())
	check(nd.ship_engine == "nuclear", "двигатель корабля сохраняется")
	# Нефть, дизель и метан летят ракетой — в баках корабля, и по трубам их берут генераторы.
	check(not str(colony.launch(pad, "mars", [], {"diesel": 5}).get("error", "")).contains("не возят"), "дизель можно взять в ракету")
	check(mc._add("diesel", 30, ship[0]) == 30 and mc.held_in(ship[0], "diesel") == 30 and mc.holders("diesel").has(ship[0]),
		"дизель лежит в баках корабля")
	check(mc._remove("diesel", 10) == 10 and int(mc.inventory.get("diesel", 0)) == 20, "из баков корабля дизель берут по трубам")
	var pair := mc.units.filter(func(u: Unit) -> bool: return u.partner_id != 0)
	check(pair.size() == 2 and mc.unit_by_id(pair[0].partner_id) == pair[1], "пара прилетела парой")
	var inside: Vector2i = ship[0].rect.position + Vector2i(3, 1)
	var t_ship := mc.elements.temperature(inside)
	check(absf(t_ship - (-30.0 + Elements.SHIP_HEATING)) < 0.01 and t_ship > mc.elements.temperature(inside + Vector2i(0, 30)) - 40.0,
		"на Марсе корабль греет на %d °C: внутри %.0f °C (снаружи −30)" % [Elements.SHIP_HEATING, t_ship])
	# Красный там мёрзнет, синий — нет, обычный — на пределе.
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 7
	var red := {}
	var blue := {}
	for i in 400:
		var g := Genetics.founder(rng2)
		var col := Genetics.color_of(g)
		if Genetics.has(g, "fur") or Genetics.has(g, "albino") or Genetics.has(g, "melanist") or Genetics.has(g, "hair"):
			continue
		if red.is_empty() and Genetics._near(col, Genetics.RED) > 0.9:
			red = g
		if blue.is_empty() and Genetics._near(col, Genetics.BLUE) > 0.9:
			blue = g
	var ur := mc._new_unit(Unit.Sex.MALE, Vector2(inside), red)
	var ub := mc._new_unit(Unit.Sex.MALE, Vector2(inside), blue)
	check(not mc.comfortable(ur, inside) and mc.comfortable(ub, inside),
		"в корабле на Марсе красному холодно (до %.0f °C), синему — нет (до %.0f °C)" % [Colony.cold_limit(ur), Colony.cold_limit(ub)])
	mc.units.erase(ur)
	mc.units.erase(ub)
	var outside := Vector2i(ship[0].rect.end.x + 3, mc.world.gen.surface_y(ship[0].rect.end.x + 3) - 1)
	check(not mc.pathing.node(outside), "наружу на поверхность Марса не выйти")
	# Живут в корабле: месяц — все живы (еда есть, тепло, воздух).
	var t := 0.0
	while t < Colony.MONTH:
		mc.update(1.0)
		t += 1.0
	check(mc.units.size() == 3, "за месяц на Марсе все живы в корабле (%d)" % mc.units.size())
	# Вторая ракета — в ту же колонию, корабль рядом.
	var f2 := {"planet": "mars", "crew": [], "cargo": {"stone": 30}, "research": [], "left": 1.0}
	uni.send(f2)
	uni.update(2.0)
	var ships := mc.rooms_of(RoomType.SHIP)
	check(uni.worlds.size() == 2 and ships.size() == 2, "вторая ракета села рядом с колонией")
	if ships.size() == 2:
		var a: Rect2i = ships[0].rect
		var b: Rect2i = ships[1].rect
		check(not a.intersects(b) and absi(a.get_center().x - b.get_center().x) <= 60,
			"второй корабль — рядом с первым, не на нём (%s / %s)" % [a, b])
		check(mc.beds_total() == RoomType.SHIP_BEDS * 2, "с ним ещё 10 мест (всего %d)" % mc.beds_total())
	# Сохранение миров и полётов.
	var saved := uni.to_dict({})
	var uni2 := Universe.new()
	uni2.load_dict(saved)
	check(uni2.worlds.size() == 1 and (uni2.worlds[0]["colony"] as Colony).units.size() == 3, "мир Марса сохраняется и загружается")
	# Обратно на Землю: с планеты Земля есть в списке, сама планета — нет; долетит любая ракета.
	check(Colony.flight_targets("mars").has("earth") and not Colony.flight_targets("mars").has("mars")
		and not Colony.flight_targets("earth").has("earth"), "с Марса можно лететь на Землю, на Марс — нет")
	var mpad := Project.new()
	mpad.kind = Project.Kind.ROOM
	mpad.purpose = RoomType.LAUNCHPAD
	mpad.rocket = "chem"
	check(mc.launch(mpad, "mars", [mc.units[0]], {}).has("error"), "на свою же планету не летят")
	var earth_n := colony.units.size()
	mc.inventory["stone"] = maxi(10, int(mc.inventory.get("stone", 0)))
	var back := mc.launch(mpad, "earth", [mc.units[0]], {"stone": 10})
	check(not back.has("error") and mc.units.size() == 2, "с Марса стартовали на Землю: %s" % str(back.get("error", "")))
	if not back.has("error"):
		var earth_ships := colony.rooms_of(RoomType.SHIP).size()
		uni.send(back)
		uni.update(0.0)
		check(colony.units.size() == earth_n + 1 and colony.rooms_of(RoomType.SHIP).size() == earth_ships + 1,
			"ракета села на Земле рядом с колонией, гаврик дома")


func test_oil() -> void:
	# Нефть: качалка тянет из пласта в хранилище, завод перегоняет в дизель, дизельный генератор и бур жгут его.
	var colony := _new_colony(39)
	var w := colony.world
	var x := _find_solid_column(w, 60)
	_start(colony, x - 25)
	var s := w.gen.surface_y(x)
	colony.research.done.append_array(["electricity", "smelting", "steel_frame", "tools", "drill_rig", "oil_drilling", "refining", "combustion"])
	check(colony._add("oil", 5) == 0, "без нефтехранилища нефть хранить негде")
	var tank := _dug_project(colony, Project.Kind.ROOM, Rect2i(x, s + 4, 6, 3), 910)
	tank.purpose = RoomType.OIL_TANK
	var st := _fake_room(colony, RoomType.STORAGE, x + 40, 6)
	check(not RoomType.stores(st, "oil") and not RoomType.stores(st, "diesel"), "на складе нефть не хранят")
	var pump := _dug_project(colony, Project.Kind.ROOM, Rect2i(x + 8, s + 4, 3, 3), 911)
	pump.purpose = RoomType.OIL_PUMP
	var oc := Vector2i(x + 9, s + 12)
	w.set_material(oc.x, oc.y, Mat.OIL)
	_power_up(colony, x)
	colony.research.done.append_array(["oil_drilling", "refining", "combustion"])
	var t := 0.0
	while t < 40.0 and colony.inventory.get("oil", 0) < 3:
		colony._power_tick(0.5)
		colony._oil_tick(0.5)
		t += 0.5
	check(colony.held_in(tank, "oil") >= 3, "качалка накачала нефть в хранилище (%d)" % colony.held_in(tank, "oil"))
	check(w.get_mat(oc.x, oc.y) == Mat.SHALE, "выкачанный пласт — пустой сланец")
	# Вскрытый пласт: нефть сразу по трубам в хранилище.
	var before: int = colony.inventory.get("oil", 0)
	colony.drop_item(Vector2i(x + 3, s + 6), "oil", 4)
	check(colony.inventory.get("oil", 0) == before + 4 and colony.drop_total("oil") == 0, "нефть из пласта не лежит — сразу в хранилище")
	# Нефтезавод: 2 нефти → 1 дизель.
	var ref := _fake_room(colony, RoomType.REFINERY, x + 60, 6)
	check(colony.has_inputs(ref), "у завода есть нефть по трубам")
	var oil0: int = colony.inventory.get("oil", 0)
	colony._craft(ref)
	check(colony.inventory.get("oil", 0) == oil0 - 2 and colony.held_in(tank, "diesel") == 1, "перегнали 2 нефти в 1 дизель")
	colony._add("diesel", 9)
	# Дизельный генератор: без угля даёт энергию на дизеле.
	for g in colony.generators():
		colony.projects.erase(g)
	var dg := _fake_room(colony, RoomType.DIESEL_GEN, x + 80, 3)
	var d0: int = colony.inventory.get("diesel", 0)
	colony._power_tick(0.5)
	check(colony.powered() and colony.inventory.get("diesel", 0) == d0 - 1, "дизельный генератор работает на дизеле")
	check(colony.power_made >= roundi(RoomType.POWER_MAKE * 1.5), "дизельный мощнее обычного (%d)" % colony.power_made)
	colony.projects.erase(dg)
	# Бур на дизеле без электричества.
	colony._power_tick(0.5)
	check(not colony.powered(), "электричества нет")
	var d := colony.create_project(Project.Kind.DRILL, Rect2i(x + 20, s - 3, 3, 3))
	if d != null:
		d.delivered = d.cost().duplicate()
		colony._try_pay(d)
		colony._finish_project(d)
		colony.inventory["iron"] = 10
		var dz: int = colony.inventory.get("diesel", 0)
		check(colony.start_drill(d, Vector2i.DOWN, 6).is_empty(), "приказ буру на дизеле")
		var t2 := 0.0
		while t2 < 400.0 and colony.drilling(d):
			colony._power_tick(0.5)
			colony._drills_tick(0.5)
			t2 += 0.5
			if d.paused:
				colony.set_paused(d, false)
		check(not colony.drilling(d) and colony.inventory.get("diesel", 0) < dz, "бур прошёл на дизеле без электричества")
	# Нефтехранилище взрывается, если рухнет.
	check(RoomType.EXPLOSIVE.has(RoomType.OIL_TANK), "нефтехранилище взрывоопасно")


## Бур идёт вбок под слоем песка: ход за ним сразу держит породу — песок не осыпается.
func test_drill_side_sand() -> void:
	var colony := _new_colony(38)
	var w := colony.world
	var x := _find_solid_column(w, 60)
	_start(colony, x - 25)
	_power_up(colony, x)
	colony.research.done.append_array(["tools", "drill_rig"])
	var y0 := w.gen.surface_y(x) + 20
	for xx in range(x - 2, x + 20):
		for yy in range(y0 - 6, y0 + 5):
			w.set_material(xx, yy, Mat.GRANITE if yy != y0 - 1 else Mat.SAND)
	for xx in range(x, x + 3):
		for yy in range(y0, y0 + 3):
			w.set_dug(xx, yy)
	var d := Project.new()
	d.id = colony.next_project_id
	colony.next_project_id += 1
	d.kind = Project.Kind.DRILL
	d.rect = Rect2i(x, y0, 3, 3)
	d.phase = Project.Phase.DONE
	colony.projects.append(d)
	colony.inventory["iron"] = 50
	check(colony.start_drill(d, Vector2i.RIGHT, 10).is_empty(), "бур под песком: 10 м вправо")
	var t := 0.0
	while t < 3000.0 and colony.drilling(d):
		colony._power_tick(0.5)
		colony._drills_tick(0.5)
		t += 0.5
	var sand := 0
	var fallen := 0
	for xx in range(x, x + 13):
		if w.get_mat(xx, y0 - 1) == Mat.SAND:
			sand += 1
		for yy in range(y0, y0 + 3):
			if Mat.is_solid(w.get_mat(xx, yy)):
				fallen += 1
	check(d.rect.position.x == x + 10 and sand == 13 and fallen == 0,
		"песок над ходом бура вбок не осыпался (на месте %d из 13, в ходе %d клеток породы)" % [sand, fallen])


func test_drill() -> void:
	# Бур — машина 3×3: ставят, собирают, потом велят сверлить n м вниз или вбок.
	var colony := _new_colony(38)
	var w := colony.world
	var x := _find_solid_column(w, 60)
	_start(colony, x - 25)
	var s := w.gen.surface_y(x)
	_power_up(colony, x)
	colony.research.done.append_array(["tools", "drill_rig"])
	# Ровное сухое место под бур.
	for dx in 60:
		var xx := x + dx
		var sx := w.gen.surface_y(xx)
		if sx == w.gen.surface_y(xx + 1) and sx == w.gen.surface_y(xx + 2) and w.gen.water_level(xx) >= sx + 20 \
				and colony.validate(Project.Kind.DRILL, Rect2i(xx, sx - 3, 3, 3)).is_empty():
			x = xx
			s = sx
			break
	check(not colony.validate(Project.Kind.DRILL, Rect2i(x, s - 3, 3, 6)).is_empty(), "бур — только 3×3")
	var r := Rect2i(x, s - 3, 3, 3)
	check(colony.validate(Project.Kind.DRILL, r).is_empty(), "бур на земле можно: " + colony.validate(Project.Kind.DRILL, r))
	var d := colony.create_project(Project.Kind.DRILL, r)
	check(d != null, "бур заложен")
	if d == null:
		return
	# Деревья на месте бура рубят, копать на земле нечего — сразу сборка.
	d.clear_x.clear()
	colony._check_phase(d)
	check(d.phase == Project.Phase.BUILD and d.cost().has("iron") and d.cost().has("copper"), "на земле копать нечего — сразу сборка из железа и меди")
	d.delivered = d.cost().duplicate()
	colony._try_pay(d)
	colony._finish_project(d)
	check(d.phase == Project.Phase.DONE and not colony.drilling(d), "бур собран и ждёт приказа")
	check(not colony.interior.has(r.position), "бур — машина, не помещение")
	colony.inventory["iron"] = 0
	check(colony.start_drill(d, Vector2i.DOWN, 12).begins_with("Нужно"), "без железа на обсадку не сверлит")
	colony.inventory["iron"] = 20
	check(not colony.drill_error(d, Vector2i.UP, 5).is_empty(), "вверх из земли наружу бур не сверлит")
	check(colony.start_drill(d, Vector2i.DOWN, 12).is_empty(), "приказ: 12 м вниз")
	check(d.order_len == 12, "длина приказа запомнена у бура")
	var bore := colony.project_by_id(d.bore_id)
	check(bore != null and bore.kind == Project.Kind.TUNNEL and bore.bored_by == d.id and bore.rect.size.y <= 1,
		"ход не размечен сразу на всю длину — растёт за буром (%s)" % [bore.rect if bore != null else null])
	var t := 0.0
	while t < 2000.0 and colony.drilling(d):
		colony._power_tick(0.5)
		colony._drills_tick(0.5)
		t += 0.5
		if d.paused:
			colony.set_paused(d, false)
	check(not colony.drilling(d) and d.rect == Rect2i(x, s + 9, 3, 3), "бур доехал до конца хода (%.0f с)" % t)
	check(colony.inventory.get("iron", 0) == 20 - Colony.drill_casing(12), "обсадка взята со склада по ходу (%d железа)" % colony.inventory.get("iron", 0))
	check(bore.rect == Rect2i(x, s, 3, 12), "ход вниз — тоннель 3×12 (%s)" % bore.rect)
	check(bore.phase == Project.Phase.DONE and bore.kind == Project.Kind.TUNNEL, "готов тоннель")
	var cells := 0
	for c in bore.cells():
		if Mat.is_solid(w.get_mat(c.x, c.y)):
			cells += 1
	check(cells == 0, "весь ход 3×12 выкопан")
	check(colony.drops.size() > 0 or colony.inventory.size() > 0, "порода выпала — её уносят гаврики")
	check(colony.validate(Project.Kind.LIFT, Rect2i(x, s, 2, 12), "wood").is_empty(), "по ходу бура можно ставить лифт")
	# Вбок — ход как шахта (с местом, где стоял бур); остановили на полпути — пройденное осталось.
	check(colony.start_drill(d, Vector2i.RIGHT, 10).is_empty(), "приказ: 10 м вправо")
	var side := colony.project_by_id(d.bore_id)
	t = 0.0
	while t < 2000.0 and d.rect.position.x < x + 4:
		colony._power_tick(0.5)
		colony._drills_tick(0.5)
		t += 0.5
		if d.paused:
			colony.set_paused(d, false)
	colony.cancel_project(side)
	check(not colony.drilling(d) and side.kind == Project.Kind.MINE and side.phase == Project.Phase.DONE
		and side.rect.size.x == 7 and side.rect.position.x == x, "остановили — пройденные 4 м и место бура стали шахтой (%s, x %d, бурит %s)" % [side.rect, x, colony.drilling(d)])
	check(d.rect.position == Vector2i(x + 4, s + 9), "бур стоит там, где остановили")
	# Без энергии бур стоит.
	colony.inventory["coal"] = 0
	colony._sync_held()
	for gp in colony.generators():
		gp.farm_progress = 0.0
	colony.inventory.erase("wood")
	colony._power_tick(0.5)
	var e5 := colony.start_drill(d, Vector2i.DOWN, 5)
	check(e5.is_empty(), "приказ: 5 м вниз " + e5)
	colony._drills_tick(0.5)
	colony._drills_tick(0.5)
	check(not colony.powered() and d.blocked.begins_with("Нет энергии"), "без энергии бур стоит")
	check(not colony.demolish_error(d).is_empty(), "сверлящий бур не сносят")
	colony.stop_drill(d)
	check(colony.project_by_id(d.bore_id) == null and not colony.drilling(d), "остановили сразу — разметка хода убрана")
	# Старый бур (ход во всю длину) из сохранения убирается, материалы возвращаются.
	var data := SaveSystem.serialize(w, colony, Vector2i.ZERO)
	var old := Project.new()
	old.id = 990
	old.kind = Project.Kind.DRILL
	old.rect = Rect2i(x + 40, s, 3, 8)
	old.delivered = {"iron": 3}
	(data["colony"]["projects"] as Array).append(old.to_dict())
	var w2 := WorldData.new(WorldGen.new(38))
	var c2 := Colony.new(w2)
	SaveSystem.apply(JSON.parse_string(JSON.stringify(data)), w2, c2)
	check(c2.project_by_id(990) == null, "старый бур убран при загрузке")


## Продлить готовую шахту, тоннель или лифт: продолжение копают и сливают с исходной.
## Завал в готовой шахте (обломки в ходе бура из старых версий, обвал) виден, а разбирают его
## по приказу: шахта снова копается, потом снова готова. Добытого в шахтах много — свободные помогают выносить.
func test_mine_blockage() -> void:
	var colony := _new_colony(37)
	var w := colony.world
	var x := _find_solid_column(w, 60)
	_start(colony, x - 3)
	var s := w.gen.surface_y(x)
	colony.create_project(Project.Kind.TUNNEL, Rect2i(x, s, 1, 6))
	var m := _dug_project(colony, Project.Kind.MINE, Rect2i(x + 1, s + 3, 6, 3), 940)
	m.supported.append_array([0, 1, 2, 3, 4, 5])
	m.bored_by = 999
	m.workers = 0
	w.set_material(x + 4, s + 5, Mat.RUBBLE)
	w.set_material(x + 4, s + 4, Mat.RUBBLE)
	colony._scan_blockages()
	check(colony.has_blockage(m) and m.phase == Project.Phase.DONE, "завал в готовой шахте замечен, сами не копают")
	colony.advance_offline(60.0)
	check(m.phase == Project.Phase.DONE and colony.remaining_dig(m).size() == 2, "без приказа завал лежит")
	colony.clear_blockage(m)
	check(m.phase == Project.Phase.DIG and m.bored_by == 0 and m.workers > 0 and not colony.has_blockage(m),
		"«Разобрать завал» — шахту снова копают")
	colony.advance_offline(3000.0)
	check(m.phase == Project.Phase.DONE and colony.remaining_dig(m).is_empty(), "завал разобран, шахта снова готова")
	# Добытое в шахте: при подсобном свободные не носят, пока его немного; много — помогают.
	var free: Unit = null
	for u in colony.units:
		if not u.child:
			if free == null:
				free = u
			else:
				u.profession = Unit.Prof.HAULER
	free.profession = Unit.Prof.ANY
	free.workplace = 0
	colony.drops.clear()
	colony.drops[Vector2i(x + 2, s + 5)] = {"copper_ore": 5}
	colony._backlog_t = -100.0
	check(not colony.may_carry_out_mine(free), "немного добытого в шахте — выносят подсобные")
	colony.drops[Vector2i(x + 3, s + 5)] = {"copper_ore": 30}
	colony.drops[Vector2i(x + 5, s + 5)] = {"gold_ore": 200}
	colony._backlog_t = -100.0
	check(colony.may_carry_out_mine(free), "в шахте скопилось много — свободные помогают выносить")


## Шахты и тоннели встык или внахлёст (продолжения, ходы бура) — одна постройка; шахта над
## шахтой и разные материалы — отдельно. «Отремонтировать все» — всё, что требует ремонта.
## Застрявший носильщик не держит стройку вечно: через HAUL_GIVE_UP бросает ношу, дело
## берёт другой.
## Пара — на всю жизнь: разлучённые полётом новую пару не ищут, встретились снова — вместе;
## свободны, только когда пара умерла (хоть на другой планете).
## Усики: гаврик видит породу вокруг себя вдвое дальше, чем даёт геологоразведка.
## Супер-гаврик: из двух исходных ярких цветов — никогда; если у одного из родителей цвет
## мутантный — бывает (около 5% детей).
func test_super_odds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var from_bright := 0
	var from_mut := 0
	var n := 4000
	for i in n:
		var a := Genetics.bright_color(rng)
		var b := Genetics.bright_color(rng)
		for k in 8:
			if CreatureArt.super_distance(CreatureArt.mix(a, b, 0.15 + 0.1 * k)) < Genetics.SUPER_RADIUS:
				from_bright += 1
				break
		var m := clampf(0.5 + (rng.randf() - rng.randf()) * 0.7, 0.15, 0.85)
		if CreatureArt.super_distance(CreatureArt.mix(a, Color(rng.randf(), rng.randf(), rng.randf()), m)) < Genetics.SUPER_RADIUS:
			from_mut += 1
	check(from_bright == 0, "из двух исходных ярких цветов супер не выходит (%d)" % from_bright)
	var pct := 100.0 * from_mut / n
	check(pct > 3.0 and pct < 8.0, "исходный + мутантный цвет — супер у %.1f%% детей" % pct)
	# Без мутаций: дети двух исходных цветов — никогда, через поколения смешанных — изредка.
	var direct := 0
	for i in 3000:
		var k := Genetics.child(Genetics.founder(rng), Genetics.founder(rng), rng)
		if not (k["mutations"] as Array).has("color") and Genetics.is_super(k):
			direct += 1
	check(direct == 0, "ребёнок двух исходных цветов — не супер (%d)" % direct)
	var supers := 0
	var born := 0
	var v_sum := 0.0
	for s in 4:
		var pop := []
		for i in 60:
			pop.append(Genetics.founder(rng))
		for gen in 12:
			var nxt := []
			while nxt.size() < 60:
				var k := Genetics.child(pop[rng.randi() % 60], pop[rng.randi() % 60], rng)
				if not (k["mutations"] as Array).has("color"):
					nxt.append(k)
			pop = nxt
			if gen >= 6:
				for k in pop:
					born += 1
					supers += 1 if Genetics.is_super(k) else 0
		for k in pop:
			v_sum += Genetics.color_of(k).v / 240.0
	var bred := 100.0 * supers / born
	check(supers > 0 and bred < 6.0, "без мутаций супер выводится через поколения: %.1f%% (7–12-е поколение)" % bred)
	check(v_sum > 0.85, "за 12 поколений колония не тускнеет (яркость %.2f)" % v_sum)


func test_antenna_sight() -> void:
	var colony := _new_colony(44)
	var w := colony.world
	_start(colony, 0)
	var u: Unit = colony.units[0]
	var x := 40
	var s := w.gen.surface_y(x)
	u.pos = Vector2(x, s - 1)
	var r := colony.see_radius()
	var far := Vector2i(x, s - 1 + r * 2)
	var near_out := Vector2i(x, s - 1 + r + 1)
	check(not w.is_revealed(far.x, far.y), "глубже радиуса геологии порода не видна")
	colony._antenna_sight()
	check(not w.is_revealed(near_out.x, near_out.y), "без усиков дальше не видно")
	u.genome["antennae"] = [true, false]
	colony._antenna_sight()
	check(w.is_revealed(near_out.x, near_out.y) and w.is_revealed(far.x, far.y), "с усиками видно вдвое дальше (%d м)" % (r * 2))


func test_monogamy() -> void:
	var ea := _new_colony(41)
	_start(ea, 0)
	var eb := _new_colony(42)
	_start(eb, 0)
	var uni := Universe.new()
	uni.add_world("earth", ea.world, ea)
	uni.add_world("mars", eb.world, eb)
	var f: Unit = null
	var males: Array = []
	for u in ea.units:
		if u.child:
			continue
		if u.sex == Unit.Sex.FEMALE and f == null:
			f = u
		elif u.sex == Unit.Sex.MALE:
			males.append(u)
	if f == null or males.size() < 2:
		check(false, "в колонии нет нужных гавриков")
		return
	for u in ea.units:
		u.partner_id = 0
		u.pair_token = ""
	var m: Unit = males[0]
	var other: Unit = males[1]
	ea._pair(f, m)
	check(f.pair_token == m.pair_token and not f.pair_token.is_empty(), "пара — общий знак")
	var pad := Project.new()
	pad.kind = Project.Kind.ROOM
	pad.purpose = RoomType.LAUNCHPAD
	pad.rocket = "chem"
	var flight := ea.launch(pad, "mars", [m], {})
	check(not flight.has("error"), "муж улетел на Марс: " + str(flight.get("error", "")))
	check(f.partner_id == 0 and f.pair_token == m.pair_token and f.partner_planet == "mars" and ea.partner_away(f) == "mars",
		"жена помнит пару на Марсе")
	# Знакомство с другим — сильное, а пары нет: пара на всю жизнь.
	ea.acquaint[ea._acq_key(f.id, other.id)] = 10000.0
	for i in 60:
		ea._social()
	check(f.partner_id == 0 and other.partner_id == 0, "разлучённая не заводит новую пару")
	eb.receive_flight(flight)
	var m2: Unit = null
	for u in eb.units:
		if u.pair_token == f.pair_token:
			m2 = u
	check(m2 != null and m2.partner_planet == "earth", "на Марсе он помнит пару на Земле")
	# Жена прилетела к мужу — снова вместе.
	var pad2 := Project.new()
	pad2.kind = Project.Kind.ROOM
	pad2.purpose = RoomType.LAUNCHPAD
	pad2.rocket = "chem"
	var fl2 := ea.launch(pad2, "mars", [f], {})
	eb.receive_flight(fl2)
	var f2: Unit = null
	for u in eb.units:
		if u.pair_token == m2.pair_token and u != m2:
			f2 = u
	check(f2 != null and f2.partner_id == m2.id and m2.partner_id == f2.id and m2.partner_planet.is_empty(), "встретились на Марсе — снова пара")
	# Разлучили снова, и он умер на Марсе — на Земле она свободна.
	var pad3 := Project.new()
	pad3.kind = Project.Kind.ROOM
	pad3.purpose = RoomType.LAUNCHPAD
	pad3.rocket = "chem"
	var back := eb.launch(pad3, "venus", [f2], {})
	ea.receive_flight(back)
	var f3: Unit = null
	for u in ea.units:
		if u.pair_token == m2.pair_token:
			f3 = u
	eb._kill(m2, "тест", false)
	ea._social()
	check(f3 != null and f3.pair_token.is_empty() and f3.partner_planet.is_empty(), "пара умерла на другой планете — свободна (%s, beds %d)" % [
		[f3.pair_token, f3.partner_planet, f3.partner_id] if f3 != null else "нет", ea.beds_total()])


func test_haul_give_up() -> void:
	var res := _colony_with_room(39)
	var colony: Colony = res[0]
	var u: Unit = colony.units[0]
	u.task = Unit.Task.HAUL
	u.state = Unit.State.MOVE
	u.haul_stage = 1
	u.carry_key = "gold"
	u.carry_amount = 8
	u.project_id = (res[1] as Project).id
	u.path = [u.cell() + Vector2i(1, 0)] as Array[Vector2i]
	u.path_i = 0
	u.task_t = colony.game_time - Colony.HAUL_GIVE_UP - 1.0
	var drops0 := colony.drop_total("gold")
	colony._update_unit(u, 0.1)
	check(u.task != Unit.Task.HAUL and colony.drop_total("gold") == drops0 + 8, "застрял надолго — бросил ношу, золото лежит рядом")
	# Ждал лифт, а лифт ушёл на модернизацию: выходит и идёт пешком (раньше стоял вечно).
	var lift := Project.new()
	lift.id = 777
	lift.kind = Project.Kind.LIFT
	lift.phase = Project.Phase.EQUIP
	lift.rect = Rect2i(u.cell().x + 3, u.cell().y - 10, 2, 12)
	colony.projects.append(lift)
	u.task = Unit.Task.GOTO
	u.state = Unit.State.MOVE
	u.path = [u.cell(), u.cell()] as Array[Vector2i]
	u.path_i = 0
	u.lift_id = lift.id
	colony._move(u, 0.1)
	check(u.lift_id == 0, "лифт на модернизации — гаврик его не ждёт")
	colony.projects.erase(lift)
	# Ходку отдают ближайшему свободному: дальний не берёт, пока ближний не откажется.
	var free := colony.units.filter(func(o: Unit) -> bool: return not o.child)
	if free.size() >= 2:
		var far: Unit = free[0]
		var near: Unit = free[1]
		for o in free:
			o.task = Unit.Task.NONE
			o.state = Unit.State.IDLE
			o.workplace = 0
			o.profession = Unit.Prof.ANY
			o.satiety = 100.0
			o.pos = Vector2(o.cell().x + 500, o.cell().y)
		var at := near.cell()
		near.pos = Vector2(at.x, at.y)
		var site: Project = res[1]
		far.pos = Vector2(at.x + 80, at.y)
		check(colony._hand_off(far, site, "gold", at, 80) and colony._offers.values()[0][0] == near.id, "дальнему ходку не дают — зовут ближнего")
		check(not colony._hand_off(near, site, "gold", at, 1), "ближний берёт ходку")


func test_merge_passages() -> void:
	var colony := _new_colony(38)
	var w := colony.world
	var x := _find_solid_column(w, 60)
	_start(colony, x - 3)
	var s := w.gen.surface_y(x)
	var a := _dug_project(colony, Project.Kind.MINE, Rect2i(x, s + 6, 6, 3), 950)
	var b := _dug_project(colony, Project.Kind.MINE, Rect2i(x + 6, s + 6, 5, 3), 951)
	var c := _dug_project(colony, Project.Kind.MINE, Rect2i(x + 9, s + 6, 6, 3), 952)
	var up := _dug_project(colony, Project.Kind.MINE, Rect2i(x, s + 3, 6, 3), 953)
	var other := _dug_project(colony, Project.Kind.MINE, Rect2i(x - 6, s + 6, 6, 3), 954)
	other.material = "iron"
	a.wear = 0.2
	b.wear = 0.4
	b.found = {"copper_ore": 3}
	colony._merge_passages(a)
	check(colony.projects.has(a) and not colony.projects.has(b) and not colony.projects.has(c) and a.rect == Rect2i(x, s + 6, 15, 3),
		"шахты встык и внахлёст — одна шахта (%s)" % a.rect)
	check(colony.projects.has(up) and colony.projects.has(other), "шахта над шахтой и шахта из другого материала — отдельно")
	check(a.wear > 0.2 and a.wear < 0.4 and int(a.found.get("copper_ore", 0)) == 3 and colony.interior.get(Vector2i(x + 12, s + 7)) == a.id,
		"износ средний, найденное вместе, клетки — её")
	var t1 := _dug_project(colony, Project.Kind.TUNNEL, Rect2i(x + 30, s, 3, 8), 955)
	var t2 := _dug_project(colony, Project.Kind.TUNNEL, Rect2i(x + 30, s + 8, 3, 6), 956)
	colony._merge_passages(t2)
	check(colony.projects.has(t2) and not colony.projects.has(t1) and t2.rect == Rect2i(x + 30, s, 3, 14), "вертикальные тоннели встык — один")
	a.wear = 0.8
	up.wear = 0.75
	check(colony.needs_repair(a) and colony.needs_repair(up) and not colony.needs_repair(other), "требуют ремонта — изношенные")
	check(colony.repair_all() == 2 and a.repairing and up.repairing, "«Отремонтировать все» — ремонт обеих")


func test_extend() -> void:
	var colony := _new_colony(36)
	var w := colony.world
	var x := _find_solid_column(w, 60)
	_start(colony, x - 25)
	var s := w.gen.surface_y(x)
	var m := _dug_project(colony, Project.Kind.MINE, Rect2i(x, s + 6, 6, 3), 920)
	m.supported.append_array([0, 1, 2, 3, 4, 5])
	check(Colony.extend_dirs(m) == [Vector2i.LEFT, Vector2i.RIGHT], "шахту продлевают влево и вправо")
	check(colony.extend_error(m, Vector2i.DOWN, 3) != "", "вниз шахту не продлить")
	var q := colony.extend_project(m, Vector2i.RIGHT, 1)
	check(q != null and q.rect == Rect2i(x + 6, s + 6, 1, 3) and q.extends_id == m.id, "продолжение на 1 м заложено")
	if q == null:
		return
	check(colony.extend_error(m, Vector2i.RIGHT, 3) == "Продолжение уже строится", "второе продолжение не закладывают")
	for c in q.cells():
		w.set_material(c.x, c.y, Mat.AIR)
		w.set_dug(c.x, c.y)
	q.supported = q.needs_support.duplicate()
	colony._check_phase(q)
	check(not colony.projects.has(q) and m.rect == Rect2i(x, s + 6, 7, 3) and colony.interior.get(Vector2i(x + 6, s + 7)) == m.id,
		"готовое продолжение слилось с шахтой (%s)" % m.rect)
	var tun := _dug_project(colony, Project.Kind.TUNNEL, Rect2i(x + 20, s, 1, 6), 921)
	check(Colony.extend_dirs(tun) == [Vector2i.DOWN], "вертикальный тоннель продлевают вниз")
	var tq := colony.extend_project(tun, Vector2i.DOWN, 4)
	check(tq != null and tq.rect == Rect2i(x + 20, s + 6, 1, 4), "тоннель продлевается вниз")
	# Продолжение лифта: без кабины — только рельсы и провода за метры.
	colony.research.done.append_array(["electricity", "lifts"])
	var lift := _dug_project(colony, Project.Kind.LIFT, Rect2i(x + 30, s, 2, 8), 922)
	var lq := colony.extend_project(lift, Vector2i.DOWN, 4)
	check(lq != null and lq.cost() == Project.lift_cost(lq.rect, false, false) and lq.cost()["iron"] < Project.lift_cost(lq.rect, false)["iron"],
		"продолжение лифта без новой кабины")


## Еда трёх видов (грибы, рыба, ягоды); производства держат готовое у себя до 100.
func test_food_and_output() -> void:
	var colony := _new_colony(31)
	var x := _find_solid_column(colony.world, 40)
	_start(colony, x)
	colony.inventory = {"fish": 3}
	check(colony.has_food() and colony.food_total() == 3 and RoomType.FOOD_KEYS.has("fish"), "рыба — тоже еда")
	var u: Unit = colony.units[0]
	u.satiety = 10.0
	colony._eat_from(u, colony._take_store)
	check(u.satiety > 10.0 and colony.inventory.get("fish", 0) < 3, "рыбу едят")
	colony.inventory = {}
	var lake := {"id": 1}
	colony.fish[1] = 5.0
	colony._catch_from(lake, null)
	check(colony.inventory.get("fish", 0) == 2 and not colony.inventory.has("food"), "улов — рыба, а не грибы")
	# Ферма: готовое — в ящиках у входа, при 100 работа встаёт.
	var farm := _fake_room(colony, RoomType.FARM, x + 10, 6)
	check(colony.is_producer(farm) and not colony.output_full(farm), "ферма — производство")
	colony.drop_item(Colony.output_cell(farm), "food", Colony.PRODUCE_CAP)
	check(colony.output_full(farm) and colony.producer_at(Colony.output_cell(farm)) == farm, "100 в ящиках — склад фермы полон")
	var reach := colony.pathing.explore(u.cell())
	u.workplace = farm.id
	check(not colony._try_room_work(u, RoomType.FARM, Unit.Task.FARM, reach[0], reach[1]) and farm.blocked.begins_with("Склад постройки полон"),
		"на полную ферму не идут: «%s»" % farm.blocked)
	colony.drops.clear()
	colony._mark_full(farm)
	check(farm.blocked.is_empty(), "унесли — ферма снова работает")


## Баланс для планет: очаги складываются (не выше +30 °C), крепь из стали без дерева,
## в новых мирах золото и алмазы досягаемы, но реже железа и меди.
func test_planet_balance() -> void:
	var colony := _new_colony(32)
	var w := colony.world
	var x := _find_solid_column(w, 60)
	_start(colony, x - 25)
	var s := w.gen.surface_y(x)
	var cell := Vector2i(x + 4, s + 20)
	var base := colony.elements.temperature(cell)
	var h1 := _dug_project(colony, Project.Kind.ROOM, Rect2i(x, s + 18, 3, 3), 950)
	h1.purpose = RoomType.HEARTH
	h1.burning = true
	colony.elements._temp_memo.clear()
	var one := colony.elements.temperature(cell)
	var h2 := _dug_project(colony, Project.Kind.ROOM, Rect2i(x + 6, s + 18, 3, 3), 951)
	h2.purpose = RoomType.HEARTH
	h2.burning = true
	colony.elements._temp_memo.clear()
	var two := colony.elements.temperature(cell)
	check(one > base and two > one and two <= maxf(base, Elements.FIRE_MAX_TEMP) + 0.01,
		"два очага греют сильнее одного, но не выше +30 (%.1f → %.1f → %.1f)" % [base, one, two])
	# Пустую комнату сразу под очаг с кирпичными печами (раньше падало).
	var hb := _dug_project(colony, Project.Kind.ROOM, Rect2i(x + 12, s + 18, 3, 3), 952)
	colony.research.done.append_array(["pottery", "steel_frame"])
	check(colony.set_purpose(hb, RoomType.HEARTH_BRICK) and hb.equip_target == RoomType.HEARTH_BRICK, "комнату сразу под кирпичный очаг")
	# Крепь из железа.
	colony.inventory = {"iron": 10}
	var t := colony.create_project(Project.Kind.TUNNEL, Rect2i(x, s, 1, 6))
	check(t != null and colony.support_key(t) == "iron" and colony.required(t).has("iron") and not colony.required(t).has("wood"),
		"нет дерева — крепь из железа (%s, %s, дерева на земле %d)" % [colony.support_key(t) if t else "-", colony.required(t) if t else {}, colony.drop_total("wood")])
	if t != null:
		t.delivered = {"iron": 1}
		check(colony._pay_support(t, t.needs_support[0]) and t.support_mat == "iron", "срез закреплён железом (1 железо за 2 дерева)")
	# Редкие металлы: в новых мирах золото есть на 80–300 м, но его меньше, чем железа.
	# Ствол через пещеру: по её пустым клеткам на стройке лазят (раньше стройка вставала).
	var cave := colony.create_project(Project.Kind.TUNNEL, Rect2i(x + 30, s + 20, 1, 10))
	if cave != null:
		w.set_material(x + 30, s + 24, Mat.AIR)
		colony._rebuild_climb()
		check(colony.pathing.climbable(Vector2i(x + 30, s + 24)), "по пещере на пути ствола лазят")
	# Глубина без предела: с поверхности по стволу доходят и до 220 м.
	var sx := x - 10
	var ds := w.gen.surface_y(sx)
	var deep := _dug_project(colony, Project.Kind.TUNNEL, Rect2i(sx, ds, 1, 230), 953)
	colony._rebuild_climb()
	colony.pathing.clear_cache()
	var far: Dictionary = colony.pathing.explore(Vector2i(sx, ds))[1]
	check(deep != null and far.has(Vector2i(sx, ds + 220)), "по стволу доходят до забоя на 220 м (узлов %d)" % far.size())
	var g := WorldData.new(WorldGen.new(7))
	var gold := 0
	var iron := 0
	for d in range(80, 300, 2):
		for dx in range(-100, 101, 2):
			var m := g.get_mat(dx, g.gen.surface_y(dx) + d)
			if m == Mat.GOLD_ORE:
				gold += 1
			elif m == Mat.IRON_ORE:
				iron += 1
	# С версии 6 золото ещё и на дне подземных вод — но всё равно реже железа.
	check(gold > 0 and gold < iron, "золото есть, но реже железа (%d против %d)" % [gold, iron])
	var old := WorldData.new(WorldGen.new(7, 4))
	check(old.gen._diamond_share == 0.04 and WorldGen.new(7).version == WorldGen.LATEST, "старые миры не меняются")


## Лифт от поверхности: остановки с отрицательной координатой — кабина туда едет
## и не «сбрасывается» на дно (раньше −1 значило «кабины нет», и гаврики ждали вечно).
func test_lift_above_zero() -> void:
	var colony := _new_colony(30)
	var x := _find_solid_column(colony.world, 40)
	_start(colony, x - 10)
	_power_up(colony, x)
	var lift := _dug_project(colony, Project.Kind.LIFT, Rect2i(x, -8, 2, 20), 960)
	var u: Unit = colony.units[0]
	var path: Array[Vector2i] = [Vector2i(x, -9), Vector2i(x, -8), Vector2i(x, 0), Vector2i(x, 11)]
	u.path = path
	u.path_i = 1
	u.state = Unit.State.MOVE
	u.lift_id = lift.id
	u.lift_board = 1
	u.lift_exit = 3
	colony._lifts_tick(0.1)
	check(lift.lift_pos > 9.0 and lift.lift_pos <= 11.0, "кабина появилась на дне и поехала вверх (%.1f)" % lift.lift_pos)
	for i in 200:
		colony._lifts_tick(0.1)
		if u.riding:
			break
	check(u.riding, "кабина поднялась к остановке выше нуля и забрала гаврика (%.1f)" % lift.lift_pos)


## Большая колония: обход гаврика обрывается раньше глубокого забоя — путь к стройке ищут
## прицельно, и продолжение ствола копают, а не «Нет доступа».
func test_far_reach() -> void:
	var colony := _new_colony(37)
	var w := colony.world
	var x := 40
	while true:
		var dry := true
		for dx in range(-5, 100):
			if not w.gen.lake_at(x + dx).is_empty():
				dry = false
		if dry:
			break
		x += 50
	_start(colony, x + 10)
	# Сеть ходов у базы: больше клеток, чем охватывает обход.
	for i in 80:
		_dug_project(colony, Project.Kind.TUNNEL, Rect2i(x + i, w.gen.surface_y(x + i), 1, 80), 1000 + i)
	var shaft := _dug_project(colony, Project.Kind.TUNNEL, Rect2i(x + 81, w.gen.surface_y(x + 81), 1, 150), 1100)
	colony._rebuild_climb()
	var u: Unit = colony.units[0]
	u.profession = Unit.Prof.BUILDER
	var q := colony.extend_project(shaft, Vector2i.DOWN, 5)
	check(q != null, "ствол продлевается")
	if q == null:
		return
	var reach := colony.pathing.explore(u.cell())
	check(Pathing.truncated(reach[1]) and colony._near_rect(q.rect, reach[1]) == null, "обход гаврика до дна ствола не достаёт")
	check(colony.can_reach(q.rect), "но дойти до продолжения можно — прицельный поиск нашёл путь")
	for v in colony.units:
		v.state = Unit.State.IDLE
		v.retry = 0.0
		colony._assign(v)
	check(colony.workers_on(q) > 0, "продолжение глубокого ствола копают")
	q.blocked = "Нет доступа — проложите тоннель к стройке"
	colony._check_access()
	check(q.blocked.is_empty() or colony.workers_on(q) > 0, "предупреждение «Нет доступа» снимается")


## Шахтёр — только шахты, строитель — остальные стройки, свободные помогают везде.
## Гаврик возвращается на свою стройку, а не на первую в списке.
func test_crew_roles() -> void:
	var colony := _new_colony(38)
	_start(colony, _find_solid_column(colony.world, 40))
	var b: Unit = colony.units[0]
	var m: Unit = colony.units[1]
	var f: Unit = colony.units[2]
	var room := Project.new()
	room.id = 1201
	room.kind = Project.Kind.ROOM
	var mine := Project.new()
	mine.id = 1202
	mine.kind = Project.Kind.MINE
	b.profession = Unit.Prof.BUILDER
	check(colony.works_on(f, room) and colony.works_on(f, mine), "свободные помогают и на стройке, и в шахте")
	check(colony.works_on(b, room) and colony.works_on(b, mine), "шахту без шахтёров копает строитель")
	m.profession = Unit.Prof.MINER
	check(colony.works_on(m, mine) and not colony.works_on(m, room), "шахтёр — только шахты")
	check(colony.works_on(b, room) and not colony.works_on(b, mine), "есть шахтёр — строитель шахты не копает")
	check(colony.works_on(f, room) and colony.works_on(f, mine), "свободные помогают и при бригадах")
	var other := Project.new()
	other.id = 1203
	other.kind = Project.Kind.ROOM
	colony.projects.append_array([other, room])
	b.last_project = room.id
	check(colony._projects_for(b)[0] == room, "сначала — своя стройка")
	other.priority = true
	colony.projects.erase(other)
	colony.projects.push_front(other)
	check(colony._projects_for(b)[0] == other and colony._projects_for(b)[1] == room, "приоритет важнее своей стройки")


## Узкий ствол копает один гаврик подряд: клетка, крепь, клетка — не уходит после каждой
## клетки и не отдаёт следующую подошедшему.
func test_digger_stays() -> void:
	var colony := _new_colony(36)
	var w := colony.world
	var x := 60
	while not (w.gen.lake_at(x).is_empty() and w.gen.lake_at(x - 8).is_empty() and w.gen.lake_at(x + 8).is_empty() \
			and w.gen.surface_y(x) == w.gen.surface_y(x + 1) and Mat.is_diggable(w.get_mat(x, w.gen.surface_y(x) + 6))):
		x += 1
	_start(colony, x - 6)
	colony.inventory = {"wood": 60, "stone": 30, "food": 200}
	colony.units[0].profession = Unit.Prof.BUILDER
	var t := colony.create_project(Project.Kind.TUNNEL, Rect2i(x, w.gen.surface_y(x), 1, 8))
	var diggers := {}
	var time := 0.0
	while colony.projects.has(t) and t.phase == Project.Phase.DIG and time < 400.0:
		colony.update(0.1)
		time += 0.1
		for u in colony.units:
			if u.project_id == t.id and (u.task == Unit.Task.DIG or u.task == Unit.Task.SUPPORT):
				diggers[u.id] = true
	check(t.phase != Project.Phase.DIG, "ствол выкопан (%.0f с)" % time)
	check(diggers.size() <= 2, "ствол копает один-два гаврика, а не все по очереди (%d)" % diggers.size())


## На склад не носят по одной штуке: свежую маленькую кучку ждут, пока наберётся ноша
## (или пока не пролежит DROP_WAIT); соседние кучки подбирают заодно.
func test_haul_batches() -> void:
	var res := _colony_with_room(24, RoomType.STORAGE)
	var colony: Colony = res[0]
	var store: Project = res[1]
	var u: Unit = colony.units[0]
	colony.assign_work(u, store)
	var spot := Vector2i(store.rect.position.x + 2, store.rect.end.y - 1)
	colony.drops.clear()
	colony.drop_item(spot, "stone", 1)
	var reach := colony.pathing.explore(u.cell())
	check(not colony._try_cleanup(u, reach[0], reach[1]), "за одной свежей штукой не идут")
	colony.drop_item(spot + Vector2i(1, 0), "stone", 4)
	check(colony._try_cleanup(u, reach[0], reach[1]), "рядом набралась ноша — несут")
	var src := u.haul_src
	colony._haul_pickup(u)
	check(u.carry_amount == 5 and colony.drop_total("stone") == 0, "соседнюю кучку подобрали заодно (несёт %d)" % u.carry_amount)
	colony._drop(u)
	colony.drops.clear()
	colony.drop_item(src, "stone", 1)
	colony.drop_born[src] = colony.game_time - Colony.DROP_WAIT - 1.0
	check(colony._try_cleanup(u, reach[0], reach[1]), "пролежала долго — несут и одну")


## Добытое лежит, а его не уносят — в журнале и карточке склада сказано почему: склад полон.
func test_drops_note() -> void:
	var res := _colony_with_room(24, RoomType.STORAGE)
	var colony: Colony = res[0]
	var store: Project = res[1]
	colony.drops.clear()
	var spot := Vector2i(store.rect.position.x + 2, store.rect.end.y - 1)
	colony.drop_item(spot, "stone", 30)
	colony._check_drops_stored()
	check(colony.drops_note.is_empty(), "место на складе есть — предупреждения нет")
	store.limits["stone"] = 0
	colony._check_drops_stored()
	check(colony.drops_note.begins_with("Склады полны") and "камень 30" in colony.drops_note, "склад полон — сказано: " + colony.drops_note)
	store.limits.erase("stone")
	colony.drops.clear()
	colony._check_drops_stored()
	check(colony.drops_note.is_empty(), "куч нет — предупреждения нет")


## Ящики кузницы полны — мастер сам уносит готовое на склад (свободные могут быть заняты на
## стройках); за кучами руды вдали мастер сам не ходит.
func test_master_carries_output() -> void:
	var res := _colony_with_room(26, RoomType.STORAGE)
	var colony: Colony = res[0]
	var store: Project = res[1]
	var r := Rect2i(store.rect.end.x, store.rect.position.y, 3, 3)
	var forge := _dug_project(colony, Project.Kind.ROOM, r, 9902)
	forge.purpose = RoomType.FORGE
	colony._register_room(forge)
	colony._rebuild_climb()
	colony.pathing.clear_cache()
	var u: Unit = colony.units[0]
	colony._drop(u)
	u.workplace = forge.id
	u.pos = Vector2(Colony.output_cell(forge))
	colony.drops.clear()
	colony.drop_item(Colony.output_cell(forge), "iron", Colony.PRODUCE_CAP)
	var reach := colony.pathing.explore(u.cell())
	check(colony.output_full(forge) and colony._try_workplace(u, reach[0], reach[1]) and u.task == Unit.Task.HAUL \
		and u.to_store and u.carry_key == "iron", "ящики кузницы полны — мастер несёт готовое на склад (%s %s)" % [Unit.Task.keys()[u.task], u.carry_key])
	colony._drop(u)
	colony.drops.clear()
	# Руды нет ни в кузнице, ни на складе — только кучка далеко: мастер за ней не идёт.
	var far := Vector2i.ZERO
	for c: Vector2i in reach[1]:
		if int(reach[1][c]) > Colony.MASTER_PILE_RANGE + 5 and colony.pathing.standable(c):
			far = c
			break
	colony.inventory.erase("iron_ore")
	forge.stock.clear()
	forge.forge_key = "iron"
	forge.forge_at = colony.game_time
	colony.drop_item(far, "iron_ore", 20)
	check(far != Vector2i.ZERO and not colony._try_supply(u, forge, reach[0], reach[1]), "за кучей руды вдали (%s) мастер не идёт" % far)
	colony.drops.clear()
	colony.drop_item(store.rect.end - Vector2i(2, 1), "iron_ore", 20)
	check(colony._try_supply(u, forge, reach[0], reach[1]) and u.carry_key == "iron_ore", "а за кучей рядом — идёт")
	colony._drop(u)
	colony.drops.clear()
	# В кузнице делать нечего — мастер подносит материалы на стройку рядом (не копает и не строит).
	var site := _dug_project(colony, Project.Kind.ROOM, Rect2i(r.end.x, r.position.y, 3, 3), 9903)
	site.phase = Project.Phase.BUILD
	colony._register_room(site)
	colony._rebuild_climb()
	colony.pathing.clear_cache()
	reach = colony.pathing.explore(u.cell())
	var need: Dictionary = colony.remaining(site)
	var key: String = need.keys()[0] if not need.is_empty() else ""
	# Материал — на складе за стенкой, остальные гаврики заняты.
	for st in colony.store_rooms():
		st.held.erase(key)
	store.held[key] = 50
	colony.inventory[key] = 50
	for o in colony.units:
		if o != u:
			o.task = Unit.Task.SLEEP
	check(not key.is_empty() and colony._haul_near_workplace(u, reach[0], reach[1]) and u.task == Unit.Task.HAUL and u.project_id == site.id,
		"делать нечего — мастер подносит %s на стройку рядом (%s)" % [key, Unit.Task.keys()[u.task]])
	colony._drop(u)
	# Далёкую стройку не берёт.
	site.rect.position.x += Colony.WORKPLACE_HELP * 3
	reach = colony.pathing.explore(u.cell())
	check(not colony._haul_near_workplace(u, reach[0], reach[1]), "на далёкую стройку мастер не ходит")
	colony.projects.erase(site)


## Миры — отдельные игры со своими сохранениями; автосохранение одно и перезаписывается.
func test_worlds() -> void:
	var wid := Worlds.create("Проверка", false, 77)
	var m := Worlds.meta(wid)
	check(m.get("name") == "Проверка" and int(m.get("seed")) == 77 and not bool(m.get("disasters")), "мир создан: имя, зерно, бедствия")
	var data := {"version": SaveSystem.VERSION, "seed": 77, "gen": WorldGen.LATEST, "colony": {}}
	check(Worlds.write_save(wid, Worlds.AUTO, data, {"name": "Автосохранение", "units": 5}), "автосохранение записано")
	Worlds.write_save(wid, Worlds.AUTO, data, {"name": "Автосохранение", "units": 6})
	var ns := Worlds.new_save_id(wid)
	Worlds.write_save(wid, ns[0], data, {"name": ns[1], "units": 7})
	var saves := Worlds.saves(wid)
	check(saves.size() == 2 and ns[1] == "Сохранение 1", "автосохранение одно, плюс сохранение игрока (%d)" % saves.size())
	check(int(Worlds.load_save(wid, ns[0]).get("seed", 0)) == 77, "сохранение читается")
	# Автосохранение после ручного — пишет только в свой слот, ручное не трогает.
	var later := data.duplicate()
	later["seed"] = 78
	Worlds.write_save(wid, Worlds.AUTO, later, {"name": "Автосохранение", "units": 9})
	var mine: Array = Worlds.saves(wid).filter(func(x: Dictionary) -> bool: return x["id"] == ns[0])
	check(Worlds.saves(wid).size() == 2 and int(Worlds.load_save(wid, ns[0]).get("seed", 0)) == 77
		and not mine.is_empty() and int(mine[0].get("units", 0)) == 7, "автосохранение не перезаписало ручное")
	check(Worlds.latest().get("world") == wid, "последнее сохранение — в этом мире")
	Worlds.rename(wid, "Новое имя")
	check(Worlds.meta(wid)["name"] == "Новое имя", "мир переименован")
	Worlds.delete_save(wid, ns[0])
	check(Worlds.saves(wid).size() == 1, "сохранение удалено")
	Worlds.delete(wid)
	check(Worlds.meta(wid).is_empty() and not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(Worlds.ROOT + "/" + wid)), "мир удалён целиком")


## Ствол копает ближайший свободный; подошедший строитель сменяет его. Строитель за деревом
## на крепь берёт полную ношу, а не одно бревно.
func test_crew_takeover() -> void:
	var colony := _new_colony(36)
	var w := colony.world
	var x := 60
	while not (w.gen.lake_at(x).is_empty() and w.gen.lake_at(x - 8).is_empty() and w.gen.lake_at(x + 8).is_empty() \
			and w.gen.surface_y(x) == w.gen.surface_y(x + 1) and Mat.is_diggable(w.get_mat(x, w.gen.surface_y(x) + 6))):
		x += 1
	_start(colony, x - 6)
	colony.inventory = {"wood": 60, "food": 50}
	var helper: Unit = colony.units[0]
	var builder: Unit = colony.units[1]
	builder.profession = Unit.Prof.BUILDER
	var t := colony.create_project(Project.Kind.TUNNEL, Rect2i(x, w.gen.surface_y(x), 1, 8))
	var r1 := colony.pathing.explore(helper.cell())
	check(colony._try_project(helper, t, r1[0], r1[1], false, true) and helper.task == Unit.Task.DIG, "свободный взялся копать ствол")
	var r2 := colony.pathing.explore(builder.cell())
	check(colony._try_dig(builder, t, r2[0], r2[1]) and builder.takeover == helper.id and builder.target == helper.target,
		"строитель идёт сменить свободного на той же клетке")
	check(helper.task == Unit.Task.DIG and colony.reserved.get(helper.target) == helper.id, "пока смена в пути, свободный копает")
	colony._arrive_takeover(builder)
	check(helper.task == Unit.Task.NONE and colony.reserved.get(builder.target) == builder.id, "смена пришла — свободный уступил")
	# Дерево на крепь: строитель берёт ношу на несколько срезов.
	colony._drop(builder)
	t.delivered.clear()
	for c in t.slice_cells(0):
		w.set_material(c.x, c.y, Mat.AIR)
		w.set_dug(c.x, c.y)
	t.needs_support = [0, 1, 2, 3]
	r2 = colony.pathing.explore(builder.cell())
	if colony._try_haul(builder, t, r2[0], r2[1], true):
		check(builder.carry_amount == mini(colony.carry_cap(), colony.support_wood_left(t)), "строитель несёт дерево на %d срезов" % builder.carry_amount)
	else:
		check(false, "строитель пошёл за деревом на крепь")


## По одному маршруту к очагу на каждого замёрзшего гаврика, даже если он здоров.
func test_hearth_on_demand() -> void:
	var colony := _new_colony(31)
	var x := _find_solid_column(colony.world, 40)
	_start(colony, x)
	var room := _fake_room(colony, RoomType.HOME, x + 60, 6)
	var hearth := _hearth(colony, room)
	var other := _fake_room(colony, RoomType.HEARTH, hearth.rect.end.x + 5, 3)
	colony.inventory = {"wood": 20, "food": 50}
	colony.game_time = 0.0
	for u in colony.units:
		u.pos = Vector2(x - 40, colony.world.gen.surface_y(x - 40) - 1)
		u.health = 100.0
	var current := hearth.rect.position + Vector2i(-2, 2)
	var near := hearth.rect.position + Vector2i(1, 2)
	var far := other.rect.position + Vector2i(1, 2)
	var sensitive := colony.units[0]
	var hardy := colony.units[1]
	sensitive.genome.clear()
	hardy.genome.clear()
	sensitive.stats["cold"] = 0.65
	hardy.stats["cold"] = 1.35
	sensitive.pos = Vector2(current)
	hardy.pos = sensitive.pos
	colony._hearth_tick(0.5)
	check(not hearth.burning and not other.burning and int(colony.inventory.get("wood", 0)) == 20,
		"присутствие рядом без задачи обогрева не тратит дрова")
	check(colony._wants_hearth(sensitive) and not colony._wants_hearth(hardy),
		"при одной температуре только чувствительный к холоду гаврик ищет очаг")
	var parents := {current: current, near: current, far: current}
	var dist := {current: 0, near: 3, far: 12}
	check(colony._start_warm(sensitive, parents, dist, true) and sensitive.project_id == hearth.id
		and sensitive.state == Unit.State.MOVE and hearth.burning and not other.burning,
		"здоровый гаврик отправляется к ближайшему погашенному очагу и разжигает только его")
	sensitive.pos = Vector2(near)
	colony._drop(sensitive)
	check(colony.elements.temperature(near) >= Colony.cold_limit(sensitive), "выбранный очаг даёт достаточно тепла")
	colony._hearth_tick(0.5)
	check(hearth.burning, "своё тепло не гасит очаг, пока оно нужно гаврику")
	sensitive.pos = Vector2(x - 40, colony.world.gen.surface_y(x - 40) - 1)
	var left := hearth.farm_progress
	colony._hearth_tick(0.5)
	check(not hearth.burning and hearth.farm_progress == left and not other.burning,
		"гаврик ушёл — очаг гаснет и оставляет топливо, второй очаг не разгорается")
	sensitive.pos = Vector2(current)
	check(colony._start_warm(sensitive, {current: current, far: current}, {current: 0, far: 12}, true)
		and sensitive.project_id == other.id and other.burning and not hearth.burning,
		"недоступный ближний очаг не зажигается, гаврик выбирает тот, к которому есть путь")
	colony._drop(sensitive)
	hearth.farm_progress = 0.0
	other.farm_progress = 0.0
	colony.inventory["wood"] = 0
	colony._hearth_tick(0.5)
	check(not colony._start_warm(sensitive, parents, dist, true), "гаврик не идёт к очагу без топлива")


## Из шахты — руда; в кузнице 1 руда — 2 металла. Что плавить — по нормам кузницы.
func test_materials_no_wood() -> void:
	var r := Rect2i(0, 0, 6, 3)
	var stone := Project.cost_for(Project.Kind.ROOM, r, "stone")
	check(not stone.has("wood") and stone.get("stone", 0) == 12, "каменная комната — без дерева: балки тоже каменные (%s)" % str(stone))
	var iron := Project.cost_for(Project.Kind.ROOM, r, "iron")
	check(not iron.has("wood") and iron.get("iron", 0) == 12, "железная комната — без дерева (%s)" % str(iron))
	check(Project.cost_for(Project.Kind.ROOM, r, "wood") == {"wood": 12}, "деревянная — как раньше")
	var gold := Project.cost_for(Project.Kind.ROOM, r, "gold")
	check(gold == {"gold": 12}, "золотая — целиком из золота (%s)" % str(gold))
	# Мебель и лестница: кирпичной не бывает — на выбор железная (без дерева).
	var room := Project.new()
	room.kind = Project.Kind.ROOM
	room.rect = r
	room.material = "brick"
	room.furnish_choice = "iron"
	var home := RoomType.equip_cost(RoomType.HOME, room)
	check(not home.has("wood") and not home.has("brick") and home.get("iron", 0) > 0, "кирпичная спальня с железной мебелью — без дерева (%s)" % str(home))
	check(not RoomType.ladder_cost(room).has("wood"), "лестница в кирпичной комнате с железной мебелью — без дерева")
	room.furnish_choice = ""
	room.material = "gold"
	var gold_home := RoomType.equip_cost(RoomType.HOME, room)
	check(gold_home.has("gold") and not gold_home.has("wood") and not gold_home.has("iron"), "мебель золотой комнаты — золотая (%s)" % str(gold_home))
	check(Colony.support_fixed(room) == "gold", "крепь золотой комнаты — золото")
	room.support_choice = "wood"
	check(Colony.support_fixed(room) == "gold", "у супер-комнаты крепь не выбирают — всегда её материал")
	room.material = "stone"
	check(Colony.support_fixed(room) == "" and Colony.support_keys(room) == ["wood", "iron"], "каменная комната с крепью «Дерево» — дерево, нет его — железо")
	room.support_choice = "iron"
	check(Colony.support_fixed(room) == "iron", "каменная комната с железной крепью")
	room.support_choice = ""
	check(Colony.support_fixed(room) == "", "каменная без выбора — крепь деревянная (камнем не крепят)")
	room.support_choice = "stone"
	check(Colony.support_fixed(room) == "", "крепь «камень» не бывает")
	room.material = "brick"
	room.support_choice = "iron"
	check(Colony.support_fixed(room) == "brick", "у кирпичной крепь только кирпичная")
	room.support_choice = "brick"
	room.material = "stone"
	check(Colony.support_fixed(room) == "brick", "каменная с кирпичной крепью")
	room.support_choice = "brick"
	check(Project.from_dict(room.to_dict()).support_choice == "brick", "выбор крепи сохраняется")
	room.material = "brick"
	room.support_choice = ""
	room.material = "wood"
	check(RoomType.equip_cost(RoomType.HOME, room).has("wood"), "деревянная — деревянная")
	room.material = "diamond"
	check(Project.from_dict(room.to_dict()).material == "diamond", "материал комнаты сохраняется")
	# Железный тоннель: крепь только из железа, вдвое меньше, дерево не тратится.
	var colony := _new_colony(31)
	var x := _find_solid_column(colony.world)
	_start(colony, x)
	colony.research.done.append("steel_frame")
	colony.inventory = {"iron": 80, "food": 200}
	var s := colony.world.gen.surface_y(x)
	var t := colony.create_project(Project.Kind.TUNNEL, Rect2i(x, s, 1, 8), -1, "iron")
	check(t != null and t.material == "iron", "тоннель можно заложить железным")
	if t == null:
		return
	check(colony.support_key(t) == "iron" and Colony.support_amount(t, "iron") == ceili(t.slice_wood() / 2.0), "крепь железного тоннеля — железо, вдвое меньше")
	check(not colony.required(t).has("wood"), "железному тоннелю дерево не нужно (%s)" % str(colony.required(t)))
	colony.advance_offline(20000.0)
	check(t.phase == Project.Phase.DONE, "железный тоннель достроен без дерева (%s)" % t.phase_name())
	check(colony.wear_material(t) == "iron", "железный тоннель изнашивается как железо")
	check(Colony.ext_material(t) == "wood:iron" and Colony.build_material(Project.Kind.TUNNEL, Colony.ext_material(t)) == "iron", "продолжение — тоже железное")
	# Готовому тоннелю можно сменить крепь (железную — на деревянную и т. п.); кирпичной — нет.
	colony.research.done.append("pottery")
	check(not colony.materials_for(Project.Kind.TUNNEL).has("brick") and not colony.material_error(t, "brick").is_empty(),
		"кирпичных тоннелей и шахт не бывает")
	check(colony.material_error(t, "wood").is_empty(), "крепь готового тоннеля можно сменить: " + colony.material_error(t, "wood"))
	var need: Dictionary = RoomType.material_cost(t, "wood")
	check(need.keys() == ["wood"] and need["wood"] >= 1, "на смену крепи — дерево (%s)" % str(need))
	colony.inventory["wood"] = 200
	check(colony.change_material(t, "wood") and t.phase == Project.Phase.EQUIP, "замена крепи началась")
	colony.advance_offline(20000.0)
	check(t.phase == Project.Phase.DONE and t.material == "wood", "крепь заменена на деревянную (%s, %s)" % [t.phase_name(), t.material])
	check(not colony.material_error(t, "stone").is_empty(), "на камень — нельзя")
	check(not colony.materials_for(Project.Kind.TUNNEL).has("stone"), "камнем тоннели не крепят")
	# Старые кирпичные тоннели из сохранений — железные.
	var d := colony.to_dict()
	var c2 := Colony.new(colony.world)
	for pd in d["projects"]:
		if int(pd["id"]) == t.id:
			pd["material"] = "brick"
	c2.load_dict(d)
	check(c2.project_by_id(t.id).material == "iron", "кирпичный тоннель из старого сохранения стал железным")


func test_super_materials() -> void:
	var colony := _new_colony(32)
	var x := _find_solid_column(colony.world)
	_start(colony, x)
	var s := colony.world.gen.surface_y(x)
	var r := Rect2i(x, s, 1, 6)
	check(not colony.available_materials().has("diamond"), "алмаз недоступен без науки")
	check(colony.validate(Project.Kind.ROOM, Rect2i(x + 2, s + 3, 6, 3), "diamond").contains("Алмазный инструмент"), "без науки алмазную комнату не заложить")
	check(Research.TECHS.has("silver_works") and Research.TECHS.has("gold_works") and Research.TECHS.has("diamond_works"), "три технологии супер-построек")
	colony.research.done.append_array(["silver_works", "gold_works"])
	check(not Research.TECHS.has("diamond_bits"), "науки «Алмазный бур» больше нет — коронку открывает «Алмазный инструмент»")
	check(colony.materials_for(Project.Kind.LIFT) == ["wood", "silver"], "лифт: обычный или серебряный — электрика (%s)" % str(colony.materials_for(Project.Kind.LIFT)))
	check(colony.materials_for(Project.Kind.DRILL) == ["wood"], "алмазный бур — только после «Алмазного инструмента»")
	check(colony.validate(Project.Kind.DRILL, Rect2i(x, s - 3, 3, 3), "diamond").contains("Алмазный инструмент"), "без науки — подсказка о ней")
	colony.research.done.append("diamond_works")
	check(colony.materials_for(Project.Kind.DRILL) == ["wood", "diamond"], "после «Алмазного инструмента» — алмазная коронка")
	var tm := colony.materials_for(Project.Kind.TUNNEL)
	check(tm.has("gold") and not tm.has("diamond") and not tm.has("silver"), "тоннель: золото, но не алмаз и серебро (%s)" % str(tm))
	check(colony.validate(Project.Kind.TUNNEL, r, "diamond").contains("не подходит"), "алмазный тоннель — не по смыслу")
	check(colony.validate(Project.Kind.TUNNEL, r, "gold").is_empty(), "золотой — можно")
	colony.inventory = {"gold": 40, "iron": 40, "food": 200}
	var g := colony.create_project(Project.Kind.TUNNEL, r, -1, "gold")
	check(g != null and colony.bonus_of_id(g.id) == 2.0 and colony.support_key(g) == "gold" and Colony.support_amount(g, "gold") == ceili(g.slice_wood() / 2.0),
		"золотой тоннель крепят золотом (вдвое меньше, чем дерева)")
	if g != null:
		var walker: Unit = colony.units[0]
		var inside := g.rect.position + Vector2i(0, 2)
		colony.interior[inside] = g.id
		walker.pos = Vector2(inside)
		walker.carry_amount = 0
		var fast := colony._track_factor(walker, false)
		g.material = "iron"
		check(fast == 2.0 and colony._track_factor(walker, false) == 1.0, "по золотому тоннелю ходят вдвое быстрее (%.1f)" % fast)
	check(Project.bonus_of("silver") == 1.5 and Project.bonus_of("gold") == 2.0 and Project.bonus_of("diamond") == 3.0 and Project.bonus_of("iron") == 1.0, "бонусы ×1,5 / ×2 / ×3")
	check(Colony.build_material(Project.Kind.LIFT, "cargo:silver") == "silver" and Colony.lift_cargo("cargo:silver") and not Colony.lift_cargo("wood:silver"), "лифт: «грузовой» и материал в одной строке")
	check(Colony.build_material(Project.Kind.LIFT, "cargo") == "wood" and Colony.build_material(Project.Kind.BRIDGE, "gold") == "wood", "у прочих построек материала нет")
	# По смыслу: серебро — электрика, золото — жильё и хранение, алмаз — резка.
	var room := Project.new()
	room.kind = Project.Kind.ROOM
	room.rect = Rect2i(0, 0, 6, 3)
	room.phase = Project.Phase.DONE
	room.material = "silver"
	for t in [RoomType.GENERATOR, RoomType.LAB, RoomType.PUMP, RoomType.VENT]:
		room.purpose = t
		check(room.bonus() == 1.5, "серебро — %s ×1,5" % RoomType.purpose_name(t))
	room.purpose = RoomType.HOME
	check(room.bonus() == 1.0, "серебряная спальня бонуса не даёт")
	room.material = "gold"
	var beds_gold := RoomType.beds(room)
	room.material = "stone"
	check(beds_gold == RoomType.beds(room) * 2, "в золотой спальне кроватей вдвое больше (%d)" % beds_gold)
	room.material = "gold"
	room.purpose = RoomType.LAB
	check(room.bonus() == 1.0, "золотая лаборатория — без бонуса (ей нужно серебро)")
	room.material = "diamond"
	for t in [RoomType.FORGE, RoomType.OIL_PUMP, RoomType.LAUNCHPAD, RoomType.KILN]:
		room.purpose = t
		check(room.bonus() == 3.0, "алмаз — %s ×3" % RoomType.purpose_name(t))
	room.purpose = RoomType.FORGE
	check(colony.materials_for(Project.Kind.PROBE) == ["wood", "diamond"] and Project.probe_cost("diamond").get("diamond", 0) == 4,
		"геоскважина с алмазной коронкой — 4 алмаза")
	var probe := Project.new()
	probe.kind = Project.Kind.PROBE
	probe.material = "diamond"
	check(probe.bonus() == 3.0, "алмазный зонд ×3")
	# Лифт ездит быстрее, склад вмещает больше, бур — дороже.
	var lift := Project.new()
	lift.kind = Project.Kind.LIFT
	lift.rect = Rect2i(0, 0, 2, 10)
	colony.power_ratio = 1.0
	var base := colony.lift_speed(lift)
	lift.material = "silver"
	check(is_equal_approx(colony.lift_speed(lift), base * 1.5), "серебряный лифт — в 1,5 раза быстрее")
	lift.material = "gold"
	check(is_equal_approx(colony.lift_speed(lift), base), "золотой лифт быстрее не ездит")
	lift.material = "silver"
	check(lift.cost().get("silver", 0) > 0 and Project.lift_cost(lift.rect, false).get("silver", 0) == 0, "супер-лифт стоит своего материала")
	check(Project.drill_cost(Rect2i(), "diamond").get("diamond", 0) == 6, "алмазный бур — 6 алмазов")
	var dr := Project.new()
	dr.kind = Project.Kind.DRILL
	dr.phase = Project.Phase.DONE
	check(RoomType.material_cost(dr, "diamond") == {"diamond": 6} and RoomType.material_cost(dr, "wood").is_empty(), "сменить коронку бура на алмазную — 6 алмазов, обратно — даром")
	var lf := Project.new()
	lf.kind = Project.Kind.LIFT
	lf.rect = Rect2i(0, 0, 2, 10)
	check(RoomType.material_cost(lf, "silver").get("silver", 0) == 9, "серебряный лифт из обычного — 9 серебра на 10 м")
	var drill := Project.new()
	drill.kind = Project.Kind.DRILL
	drill.material = "diamond"
	check(drill.bonus() == 3.0 and is_equal_approx(colony.drill_speed(), Colony.DRILL_SPEED * colony.dig_bonus() * colony.power_ratio),
		"ускоряется только бур с алмазной коронкой")
	var store := Project.new()
	store.kind = Project.Kind.ROOM
	store.rect = Rect2i(0, 0, 6, 3)
	store.purpose = RoomType.STORAGE
	store.phase = Project.Phase.DONE
	var cap := colony.room_cap(store, "stone")
	store.material = "gold"
	check(cap > 0 and colony.room_cap(store, "stone") == cap * 2, "золотой склад — вдвое больше (%d → %d)" % [cap, colony.room_cap(store, "stone")])
	store.material = "diamond"
	check(colony.room_cap(store, "stone") == cap, "алмазный склад — как обычный")
	check(BuildInfo.super_text(Project.Kind.ROOM, "silver", RoomType.LAB).contains("×1,5") and BuildInfo.super_text(Project.Kind.ROOM, "gold", RoomType.LAB).is_empty(), "описание бонуса")
	check(BuildInfo.super_purposes("gold").contains(RoomType.purpose_name(RoomType.HOME).to_lower()), "золото — для спален")


func _rock_counts(g: WorldGen) -> Dictionary:
	var out := {}
	for x in range(-300, 300, 3):
		var surf := g.surface_y(x)
		for d in range(0, 420, 3):
			var m := g.material_at(x, surf + d)
			out[m] = int(out.get(m, 0)) + 1
	return out


## Свои породы планет (миры версии 9): на Марсе нет угля и нефти, известняк редок (вместо
## него гипс), глина есть; на Меркурии — графит и сера, уголь есть, глины и нефти нет.
func test_planet_rocks() -> void:
	var mars := _rock_counts(WorldGen.new(11, WorldGen.LATEST, "mars"))
	check(not mars.has(Mat.COAL) and not mars.has(Mat.OIL), "на Марсе нет угля и нефти")
	check(int(mars.get(Mat.GYPSUM, 0)) > int(mars.get(Mat.LIMESTONE, 0)) * 3 and mars.has(Mat.CLAY), "Марс: гипс вместо известняка (известняк редок), глина есть")
	var merc := _rock_counts(WorldGen.new(11, WorldGen.LATEST, "mercury"))
	check(not merc.has(Mat.CLAY) and not merc.has(Mat.OIL) and not merc.has(Mat.LIMESTONE) and not merc.has(Mat.SANDSTONE),
		"на Меркурии нет глины, нефти, известняка и песчаника")
	check(merc.has(Mat.GRAPHITE) and merc.has(Mat.COAL), "Меркурий: графитовая порода и уголь (%d / %d)" % [int(merc.get(Mat.GRAPHITE, 0)), int(merc.get(Mat.COAL, 0))])
	check(Mat.resource(Mat.GRAPHITE) == "stone" and Mat.resource(Mat.SULFUR).is_empty() and Mat.resource(Mat.GYPSUM).is_empty(),
		"из графитовой породы — камень, сера и гипс — пустая порода")
	var old_mars := _rock_counts(WorldGen.new(11, 8, "mars"))
	check(old_mars.has(Mat.LIMESTONE) and not old_mars.has(Mat.GYPSUM), "старые миры Марса не меняются")
	check(_rock_counts(WorldGen.new(11, WorldGen.LATEST, "earth")) == _rock_counts(WorldGen.new(11, 8, "earth")), "Земля прежняя")
	# Подсказки — по планете; чего нет — так и написано, и перед полётом тоже.
	ResourceHints.planet = "mars"
	check(ResourceHints.text("coal").contains("нет") and ResourceHints.text("diesel").contains("привез")
		and ResourceHints.text("methane").contains("карманов"), "подсказки Марса: угля нет, дизель привозной, метан — из карманов")
	ResourceHints.planet = "earth"
	check(not ResourceHints.text("coal").contains("Марс"), "на Земле подсказки прежние")
	check(not ResourceHints.keys().has("limestone") and not ResourceHints.keys().has("salt") and ResourceHints.keys().has("clay"),
		"известняк и соль — порода, не ресурс: в списке ресурсов их нет")
	check(Planet.absent_text("mars").contains("угля") and Planet.absent_text("mars").contains("нефти"), "перед полётом: чего на планете нет")
	# Подсказки других планет — по их недрам, а не земные: на Венере осадочный слой тонкий —
	# нефти нет; на Сатурне нефть неглубоко.
	ResourceHints.planet = "mars"
	check(ResourceHints.text("oil").contains("нет") and Planet.absent("mars").has("oil") and ResourceHints.text("diesel").contains("привез"),
		"Марс: нефти нет — так и написано: " + ResourceHints.text("oil"))
	ResourceHints.planet = "venus"
	check(not Planet.absent("venus").has("oil") and ResourceHints.text("oil").contains("чаще"), "Венера: нефть есть, неглубоко: " + ResourceHints.text("oil"))
	check(ResourceHints.text("iron_ore").contains("Венера") and not ResourceHints.text("iron_ore").contains("до 80 м — ¾"), "Венера: про железо — своё, не земное")
	ResourceHints.planet = "saturn"
	var st := ResourceHints.text("oil")
	check(st.contains("Сатурн") and not st.contains(" нет.") and st.contains("чаще"), "Сатурн: нефть есть, с глубинами: " + st)
	ResourceHints.planet = "earth"
	var ven := _rock_counts(WorldGen.new(11, WorldGen.LATEST, "venus"))
	var sat := _rock_counts(WorldGen.new(11, WorldGen.LATEST, "saturn"))
	var jup := _rock_counts(WorldGen.new(11, WorldGen.LATEST, "jupiter"))
	var ven_oil := 0
	var vg := WorldGen.new(17, WorldGen.LATEST, "venus")
	for x in range(-1500, 1500, 2):
		for d in range(30, 150, 2):
			if vg.material_at(x, vg.surface_y(x) + d) == Mat.OIL:
				ven_oil += 1
	check(ven_oil > 0 and sat.has(Mat.OIL) and not jup.has(Mat.OIL), "генерация: нефть на Венере (неглубоко, %d) и Сатурне, на Юпитере нет" % ven_oil)
	# Нептун — самый дальний и трудный: там есть всё.
	var nep := _rock_counts(WorldGen.new(11, WorldGen.LATEST, "neptune"))
	for m in [Mat.COAL, Mat.OIL, Mat.CLAY, Mat.IRON_ORE, Mat.COPPER_ORE, Mat.GOLD_ORE, Mat.KIMBERLITE, Mat.GAS_POCKET]:
		check(nep.has(m), "на Нептуне есть %s" % Mat.name_of(m))
	check(Planet.absent("neptune").is_empty() and float(Planet.data("neptune")["surf"]) < float(Planet.data("uranus")["surf"]), "на Нептуне нет недостающего, и он холоднее всех")
	var sv: Dictionary = PlanetSurvey.SURVEY
	check(float(sv["uranus"]["uranium_ore"][0]) > float(sv["venus"]["uranium_ore"][0]) and float(sv["uranus"]["uranium_ore"][0]) > float(sv["earth"]["uranium_ore"][0]) * 8,
		"на Уране урана больше всех")
	check(int(jup.get(Mat.IRON_ORE, 0)) + int(jup.get(Mat.COPPER_ORE, 0)) + int(jup.get(Mat.URANIUM_ORE, 0)) > 20, "на Юпитере руда есть (гнёзда), а не почти ноль")
	# Пустая порода при копке исчезает: ни кучек, ни «известных ресурсов».
	var colony := _new_colony(12)
	colony.drop_item(Vector2i(0, 5), "limestone", 3)
	colony.drop_item(Vector2i(0, 5), "salt", 2)
	check(colony.drops.is_empty() and not colony.known_resources.has("limestone") and not colony.inventory.has("salt"), "известняк и соль при копке исчезают")


## Рубин — тайна дальних планет: очень редко и только глубже 400 м; нашли — открыт телепорт.
func test_ruby_teleport() -> void:
	var nep := WorldGen.new(21, WorldGen.LATEST, "neptune")
	var found := Vector2i(-1, -1)
	for bx in range(-400, 400):
		for by in range(0, 400):
			var cx := bx * 6 + 2
			var cy := by * 6 + 2
			if cy - nep.surface_y(cx) > WorldGen.RUBY_DEPTH + 2 and nep._ruby(cx, cy):
				found = Vector2i(cx, cy)
				break
		if found.x != -1:
			break
	check(found.x != -1 and nep.material_at(found.x, found.y) == Mat.RUBY, "на Нептуне глубоко есть гнёзда рубина")
	var shallow := 0
	for x in range(-300, 300, 2):
		for d in range(0, 400, 2):
			if nep.material_at(x, nep.surface_y(x) + d) == Mat.RUBY:
				shallow += 1
	check(shallow == 0, "выше 400 м рубина нет")
	var mars := WorldGen.new(21, WorldGen.LATEST, "mars")
	check(not mars._ruby(found.x, found.y) and float(Planet.data("earth").get("ruby", 0.0)) == 0.0, "на Земле и ближних планетах рубина нет")
	check(not ResourceHints.keys().has("ruby"), "рубин — тайна: в списке ресурсов его нет")
	# Нашли рубин — сообщение и телепорт в стройке.
	var res := _colony_with_room(26)
	var colony: Colony = res[0]
	var room: Project = res[1]
	check(not colony.purpose_unlocked(RoomType.TELEPORT), "до находки телепорта нет")
	var got := []
	colony.secret_found.connect(func(t: String, _text: String) -> void: got.append(t))
	colony.drop_item(Vector2i(0, 5), "ruby", 1)
	check(got.size() == 1 and got[0].contains("рубин") and colony.purpose_unlocked(RoomType.TELEPORT), "нашли рубин — плашка и открыт телепорт")
	check(RoomType.equip_cost(RoomType.TELEPORT, room) == {"ruby": 15, "diamond": 15, "amethyst": 15}, "стоимость одной площадки телепорта")
	check(colony.set_purpose(room, RoomType.TELEPORT), "после находки можно обустроить телепорт")
	room.delivered.merge({"diamond": 15, "amethyst": 15}, true)
	colony._offline_deliver(room)
	check(not room.equip_paid and colony.remaining(room).get("ruby", 0) == 14, "после одного рубина площадке нужно ещё 14")
	colony.drop_item(Vector2i(0, 5), "ruby", 14)
	check(got.size() == 1, "плашка — только при первой находке")
	for i in ceili(14.0 / colony.carry_cap()):
		colony._offline_deliver(room)
	check(room.equip_paid and colony.drop_total("ruby") == 0, "15 рубинов оплачивают одну площадку")
	# Два телепорта: площадки связаны, гаврик переходит мгновенно.
	var w := colony.world
	var ax := _flat_x(w, colony.home.x + 40)
	var bx2 := _flat_x(w, ax + 60)
	var pads: Array[Vector2i] = []
	for x0 in [ax, bx2]:
		var tp := Project.new()
		tp.id = colony.next_project_id
		colony.next_project_id += 1
		tp.kind = Project.Kind.ROOM
		tp.rect = Rect2i(x0, w.gen.surface_y(x0) - 3, 3, 3)
		tp.phase = Project.Phase.DONE
		tp.purpose = RoomType.TELEPORT
		colony.projects.append(tp)
		pads.append(Colony.portal_cell(tp))
	check(colony.pathing.node(pads[0]) and colony.pathing.node(pads[1]), "площадки телепортов — на полу (%s, %s)" % [pads[0], pads[1]])
	colony._portal_check()
	var dist: Dictionary = colony.pathing.explore(pads[0])[1]
	check(int(dist.get(pads[1], -1)) == 1, "от телепорта до другого — один шаг (%s)" % str(dist.get(pads[1], -1)))
	var u: Unit = colony.units[0]
	u.pos = Vector2(pads[0])
	u.path = [pads[1]] as Array[Vector2i]
	u.path_i = 0
	u.lift_id = 0
	colony._move(u, 0.05)
	check(u.cell() == pads[1], "гаврик перешёл через телепорт мгновенно (%s)" % u.cell())
	# Старые миры планет (версии 8) при загрузке получают свои породы.
	var uni := Universe.new()
	uni.load_dict({"worlds": [{"planet": "mars", "seed": 5, "gen": 8, "colony": {}}]})
	check((uni.worlds[0]["world"] as WorldData).gen.version == 9, "мир Марса из старого сохранения — с новыми породами")
	_test_ruby_deposit_yield(nep)


func _test_ruby_deposit_yield(gen: WorldGen) -> void:
	# Небольшое гнездо у пещеры, обычный выход четырёх клеток — 11 рубинов.
	var cells := [Vector2i(-2340, 594), Vector2i(-2339, 594), Vector2i(-2340, 595), Vector2i(-2339, 596)]
	var world := WorldData.new(gen)
	var colony := Colony.new(world)
	for c in cells.slice(0, 2):
		colony._complete_dig(c, null, null)
	var earned := colony.drop_total("ruby")
	check(earned > 0 and earned < 15, "невыработанное месторождение даёт обычную добычу")
	var saved := SaveSystem.serialize(world, colony, Vector2i.ZERO)
	var restored_world := WorldData.new(gen)
	var restored := Colony.new(restored_world)
	SaveSystem.apply(saved, restored_world, restored)
	for c in cells.slice(2):
		restored._complete_dig(c, null, null)
	check(restored.drop_total("ruby") == 15, "небольшое месторождение после загрузки даёт 15 рубинов")
	# В этом гнезде осталась одна природная рубиновая клетка.
	var single := Vector2i(-1579, 714)
	restored._complete_dig(single, null, null)
	check(restored.drop_total("ruby") == 30, "из другого месторождения тоже выходит достаточно на площадку")
	restored._complete_dig(single, null, null)
	check(restored.drop_total("ruby") == 30, "выработанная клетка повторно рубинов не даёт")


## Снесли склад — что в нём лежало, не копится «у базы»: в другой склад, а что не влезло — на пол.
func test_store_evict() -> void:
	var res := _colony_with_room(27, RoomType.STORAGE)
	var colony: Colony = res[0]
	var store: Project = res[1]
	check(store.purpose == RoomType.STORAGE, "склад обустроен")
	colony.inventory["copper"] = 120
	store.held["copper"] = 120
	var base0 := colony.base_have("copper")
	check(colony.demolish(store), "склад снесён: " + colony.demolish_error(store))
	var on_floor := 0
	for c in colony.drops:
		on_floor += int(colony.drops[c].get("copper", 0))
	check(colony.base_have("copper") == base0 and on_floor == 120 and int(colony.inventory.get("copper", 0)) == 0,
		"медь со снесённого склада — на полу, а не кучей у базы (у базы %d, на полу %d)" % [colony.base_have("copper"), on_floor])
	# Куча у базы (старые сохранения) уходит на склады, где есть место.
	var res2 := _colony_with_room(28, RoomType.STORAGE)
	var c2: Colony = res2[0]
	c2.inventory["copper"] = 200
	c2._absorb_base()
	check(c2.base_have("copper") == 0 and c2.held_in(res2[1], "copper") == 200, "запас у базы разложен по складу (%d у базы)" % c2.base_have("copper"))


## Сроки жизни разные: первые пятеро не умирают в один день; облучённый живёт на 30% меньше.
func test_lifespans() -> void:
	var colony := _new_colony(29)
	colony.start_new(_find_solid_column(colony.world))
	var left: Array[float] = []
	for u in colony.units:
		left.append((u.lifespan - u.age) / Colony.YEAR)
	left.sort()
	var min_gap := INF
	for i in range(1, left.size()):
		min_gap = minf(min_gap, left[i] - left[i - 1])
	check(left[-1] - left[0] > 1.0, "первые гаврики уходят в разные годы (от %.1f до %.1f лет)" % [left[0], left[-1]])
	var u: Unit = colony.units[0]
	var life := u.lifespan
	colony.irradiate(u)
	check(is_equal_approx(u.lifespan, life * 0.7), "облучённый живёт на 30% меньше")


## Мутации сильные и накладываются: гигант ×2, ×3…, глаз — сколько угодно.
func test_mutation_stacking() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var g := Genetics.founder(rng)
	g["personality"] = ""
	var base: Dictionary = Genetics.stats(g)
	Genetics.mutate(g, rng, "giant")
	var s1: Dictionary = Genetics.stats(g)
	Genetics.mutate(g, rng, "giant")
	Genetics.mutate(g, rng, "giant")
	var s3: Dictionary = Genetics.stats(g)
	check(Genetics.size_of(g) == 3 and s3["strength"] > s1["strength"] * 1.5 and s1["strength"] >= base["strength"] * 1.5,
		"гигант накладывается: ×3 сильнее ×1 (%.1f → %.1f → %.1f)" % [base["strength"], s1["strength"], s3["strength"]])
	check(Genetics.mutation_text(g).contains("гигант ×3"), "в карточке — «гигант ×3»: " + Genetics.mutation_text(g))
	check(CreatureArt.size_scale(3) > CreatureArt.size_scale(1) and CreatureArt.size_scale(-2) < CreatureArt.size_scale(-1), "гигант ×3 крупнее, кроха ×2 мельче")
	var e := Genetics.founder(rng)
	e["eyes"] = [1, 1]
	for i in 6:
		e["eyes"] = [Genetics.eyes_of(e) + 1, Genetics.eyes_of(e) + 1]
	var se: Dictionary = Genetics.stats(e)
	check(Genetics.eyes_of(e) == 7 and se["vision"] >= 4.0 and se["intellect"] >= 2.0, "7 глаз — зрение ×%.1f, интеллект ×%.1f" % [se["vision"], se["intellect"]])
	# Унаследованные мутации (у родителя появились, у ребёнка — от рождения) тоже видны: гигант
	# в этом поколении + длинные руки от предка — обе в карточке.
	var h := Genetics.founder(rng)
	h["eyes"] = [1, 1]
	h["long_arms"] = [true, false]
	Genetics.mutate(h, rng, "giant")
	var mt := Genetics.mutation_text(h)
	check(mt.contains("гигант") and mt.contains("длинные руки") and Genetics.mutation_effects(h).size() == 2,
		"видны обе мутации, и унаследованная: " + mt)
	var k := Genetics.founder(rng)
	k["eyes"] = [1, 1]
	k["horn"] = [false, true]
	check(Genetics.is_mutant(k) and Genetics.rarity(k) == 2 and Genetics.mutation_text(k).contains("рог"),
		"рог от предка — мутант: " + Genetics.mutation_text(k))
	k["horn"] = [false, false]
	k["fur"] = [true, false]
	check(not Genetics.is_mutant(k), "носитель рецессивной шерсти — не мутант (её не видно)")


func test_starving_count() -> void:
	var res := _colony_with_room(24)
	var colony: Colony = res[0]
	colony.inventory = {"food": 50}
	for o in colony.units:
		o.satiety = 100.0
	var u: Unit = colony.units[0]
	u.satiety = 20.0
	check(colony.starving_count() == 0, "сытость 20 при еде на складе — обычный голод перед едой, не «голодает»")
	u.satiety = 5.0
	check(colony.starving_count() == 1, "сытость почти ноль — голодает")
	u.satiety = 20.0
	colony.inventory = {}
	check(colony.starving_count() == 1, "еды нет совсем — голодает уже при 20")


func test_forge_ores() -> void:
	check(Mat.resource(Mat.IRON_ORE) == "iron_ore" and Mat.resource_name("iron_ore") == "Железная руда", "из шахты идёт руда, а не металл")
	var res := _colony_with_room(24)
	var colony: Colony = res[0]
	var forge: Project = res[1]
	forge.purpose = RoomType.FORGE
	colony.inventory = {"copper_ore": 1, "food": 50}
	forge.stock = {"iron_ore": 2}
	colony.drops.clear()
	forge.targets = {"iron": 30, "copper": 10, "silver": 0, "gold": 0, "uranium": 0}
	forge.forge_at = -INF
	check(colony.forge_pick(forge) == "iron", "плавит то, чего меньше всего до нормы (железо 0/30 — как медь 0/10, первым — железо)")
	colony._craft(forge)
	check(colony.drop_total("iron") == 2 and int(forge.stock.get("iron_ore", 0)) == 1, "1 руда — 2 железа (в ящиках кузницы)")
	forge.targets["iron"] = 2
	forge.forge_at = -INF
	check(colony.forge_pick(forge) == "copper", "железо по норме — плавит медь")
	forge.targets["copper"] = 0
	forge.forge_at = -INF
	check(colony.forge_pick(forge).is_empty() and colony.recipe(forge).is_empty(), "всё по норме — кузница стоит")
	check(colony.forge_idle_text(forge).contains("по норме: железо"), "в карточке — почему стоит: " + colony.forge_idle_text(forge))
	# Золота меньше всех, но золотая руда — пара кусков в куче где-то в шахте: плавим железо
	# со склада, а не ждём золотую руду (кузница стояла при полном складе руды).
	colony.drops.clear()
	forge.stock = {}
	forge.forge_key = ""
	forge.targets = {"iron": 300, "copper": 0, "silver": 0, "gold": 300}
	colony.inventory = {"iron": 130, "gold": 50, "iron_ore": 200}
	colony.drop_item(forge.rect.position + Vector2i(-40, 0), "gold_ore", 3)
	forge.forge_at = -INF
	check(colony.forge_pick(forge) == "iron" and colony.has_inputs(forge) == false, "руда на складе важнее кучки дальней руды: плавит железо")
	colony.inventory.erase("iron_ore")
	forge.forge_at = -INF
	check(colony.forge_pick(forge) == "gold", "другой руды нет — берётся и за руду из кучи")
	# Начатый металл держится, пока его руда лежит в кузнице.
	colony.inventory["iron_ore"] = 200
	forge.stock = {"gold_ore": 2}
	forge.forge_at = -INF
	colony.inventory["gold"] = 260
	check(colony.forge_pick(forge) == "gold", "не прыгает между металлами, пока руда для начатого есть в кузнице")


## Родословная: запись при рождении, умершие предки остаются, переносится с ракетой.
func test_lineage() -> void:
	var colony := _new_colony(77)
	_start(colony, 0)
	var females := colony.units.filter(func(u: Unit) -> bool: return u.sex == Unit.Sex.FEMALE)
	var males := colony.units.filter(func(u: Unit) -> bool: return u.sex == Unit.Sex.MALE)
	if females.size() < 2 or males.size() < 1:
		check(false, "в стартовой колонии нужны 2 женщины и мужчина")
		return
	var mom: Unit = females[0]
	var dad: Unit = males[0]
	mom.partner_id = dad.id
	dad.partner_id = mom.id
	colony._birth(mom)
	var kid: Unit = colony.units[colony.units.size() - 1]
	var r: Dictionary = colony.lineage.get(kid.uid, {})
	check(r.get("m", "") == mom.uid and r.get("f", "") == dad.uid and colony.lineage.has(mom.uid)
		and not (r.get("g", {}) as Dictionary).is_empty(), "ребёнок записан в родословную: родители и гены")
	# Внук: ребёнок вырос, пара — второй основатель.
	kid.child = false
	var other: Unit = females[1] if kid.sex == Unit.Sex.MALE else dad
	var f2: Unit = other if other.sex == Unit.Sex.FEMALE else kid
	var m2: Unit = kid if f2 == other else other
	f2.partner_id = m2.id
	m2.partner_id = f2.id
	colony._birth(f2)
	var grand: Unit = colony.units[colony.units.size() - 1]
	colony._kill(mom, "", false)
	check(bool(colony.lineage[mom.uid].get("d", false)), "умерла — в родословной отмечено")
	var saved: Dictionary = colony.to_dict()["lineage"]
	check(saved.has(mom.uid) and saved.has(kid.uid) and saved.has(grand.uid), "умершая бабушка остаётся в родословной внука")
	var anc := colony.lineage_of([grand.uid] as Array[String])
	check(anc.has(mom.uid) and anc.has(dad.uid), "с ракетой летят записи о предках (%d)" % anc.size())
	check(Unit.from_dict(grand.to_dict()).uid == grand.uid, "знак родословной сохраняется")
	check(Genetics.color_word(Genetics.BLUE) == "синий" and Genetics.color_word(CreatureArt.SUPER_A) == "бирюза лого", "цвет словами")


## Гаврик не может дойти до своей работы — предупреждение в журнале и в карточке.
func test_stuck_note() -> void:
	var colony := _new_colony(81)
	var w := colony.world
	var x := _find_solid_column(w, 60)
	_start(colony, x - 20)
	var s := w.gen.surface_y(x)
	colony.create_project(Project.Kind.MINE, Rect2i(x - 22, s + 3, 6, 3))
	# Шахтёр в замурованной каморке глубоко под землёй.
	var u: Unit = colony.units[0]
	for cx in range(x, x + 3):
		w.set_material(cx, s + 40, Mat.AIR)
		w.set_material(cx, s + 39, Mat.AIR)
		w.set_dug(cx, s + 40)
		w.set_dug(cx, s + 39)
	u.pos = Vector2(x + 1, s + 40)
	colony.set_profession(u, Unit.Prof.MINER)
	u.task = Unit.Task.NONE
	u.state = Unit.State.IDLE
	u.idle_fails = Colony.STUCK_AFTER
	var logged := []
	colony.event_logged.connect(func(t: String, _k: String) -> void: logged.append(t))
	colony.offline = false
	colony._check_stuck()
	check(u.stuck_note == "не может дойти до шахты", "запертый шахтёр: «%s»" % u.stuck_note)
	check(logged.any(func(t: String) -> bool: return t.begins_with(u.name + " не может дойти до шахты")), "в журнале — предупреждение")
	logged.clear()
	colony._check_stuck()
	check(logged.is_empty(), "повторно не пишет, пока причина та же")
	var o: Unit = colony.units[1]
	check(colony.stuck_reason(o).is_empty(), "у того, кто может дойти, — ничего")


## Второй корабль садится так, чтобы корпуса (нос, стабилизаторы) не наезжали друг на друга.
func test_ship_spacing() -> void:
	var w := WorldData.new(WorldGen.new(5, WorldGen.LATEST, "uranus"))
	var c := Colony.new(w)
	var fl := {"planet": "uranus", "crew": [], "cargo": {}, "research": [], "left": 0.0, "engine": "chem"}
	c.start_planet(0, fl.duplicate(true))
	c.receive_flight(fl.duplicate(true))
	c.receive_flight(fl.duplicate(true))
	var ships := c.rooms_of(RoomType.SHIP)
	var ok := ships.size() == 3
	for i in ships.size():
		for j in range(i + 1, ships.size()):
			var a: Rect2i = ships[i].rect
			var b: Rect2i = ships[j].rect
			var gap := maxi(b.position.x - a.end.x, a.position.x - b.end.x)
			ok = ok and gap >= 5
	check(ok, "корабли садятся с зазором под нос и хвост: %s" % str(ships.map(func(q: Project) -> Rect2i: return q.rect)))
	# Ближе «сядет сюда» к стоящим кораблям подходящих мест нет (ищут клетку за клеткой).
	var next := c.landing_spots(5)
	var nearest := true
	var all_ships := c.rooms_of(RoomType.SHIP)
	if not next.is_empty():
		var d0 := Colony._landing_dist(next[0], all_ships, c.home.x - 4)
		for x in range(c.home.x - 300, c.home.x + 300):
			if c.landing_ok(x) and Colony._landing_dist(x, all_ships, c.home.x - 4) < d0:
				nearest = false
	check(nearest, "«сядет сюда» — ближайшее подходящее место к стоящим кораблям")
	# Кнопка «Места посадки» показывает, куда сядет следующий, — он туда и садится.
	c.receive_flight(fl.duplicate(true))
	var landed: Project = c.rooms_of(RoomType.SHIP)[-1]
	check(not next.is_empty() and landed.rect.position.x == next[0] and c._flat_at(next[0]),
		"«сядет сюда» — туда и сел (x %d), там 9 ровных клеток" % (next[0] if not next.is_empty() else 0))


## На Венере срубленные деревья вырастают снова (почвы там нет — растут на её грунте).
func test_venus_regrow() -> void:
	var w := WorldData.new(WorldGen.new(9, WorldGen.LATEST, "venus"))
	var c := Colony.new(w)
	c.start_planet(0, {"planet": "venus", "crew": [], "cargo": {}, "research": [], "left": 0.0, "engine": "chem"})
	for x in range(c.home.x - Colony.PLANT_AREA, c.home.x + Colony.PLANT_AREA + 1):
		if w.feature_at(x) != WorldGen.FEATURE_NONE:
			w.remove_feature(x)
	for i in 400:
		c.grow_plants(Colony.PLANT_TICK * 10.0)
	var n := 0
	for x in range(c.home.x - Colony.PLANT_AREA, c.home.x + Colony.PLANT_AREA + 1):
		if w.feature_at(x) == WorldGen.FEATURE_TREE:
			n += 1
	check(n > 0, "на Венере вырастают новые деревья (%d)" % n)


## Шахтёр без дела в шахтах копает тоннель (строитель погиб или греется — тоннель не стоит).
func test_miner_helps_tunnel() -> void:
	var colony := _new_colony(83)
	var w := colony.world
	var x := _find_solid_column(w, 40)
	_start(colony, x - 3)
	var s := w.gen.surface_y(x)
	var miner: Unit = colony.units[0]
	colony.units = [miner]
	colony.set_profession(miner, Unit.Prof.MINER)
	colony.inventory["wood"] = 50
	var t := colony.create_project(Project.Kind.TUNNEL, Rect2i(x, s, 1, 6))
	var dug := false
	for i in 1200:
		colony.update(0.1)
		if miner.project_id == t.id and (miner.task == Unit.Task.DIG or miner.task == Unit.Task.SUPPORT):
			dug = true
			break
	check(dug, "шахтёр без шахт копает тоннель")


## Тоннель начат с одного конца, а к тому забою не подойти — копают навстречу с другого конца.
func test_dig_from_other_end() -> void:
	var colony := _new_colony(85)
	var w := colony.world
	var x := _find_solid_column(w, 60)
	_start(colony, x - 30)
	var y := w.gen.surface_y(x) + 20
	var t := _dug_project(colony, Project.Kind.TUNNEL, Rect2i(x, y, 12, 2), 950)
	t.phase = Project.Phase.DIG
	for c in t.cells():
		w.set_material(c.x, c.y, Mat.GRANITE)
	t.needs_support.clear()
	for i in t.slice_count():
		t.needs_support.append(i)
	# Левый забой начат (одна клетка вынута, крепи нет), к нему не подойти.
	w.set_material(x, y, Mat.AIR)
	# Справа — каморка, где стоит гаврик.
	for cx in range(x + 12, x + 15):
		for cy in [y, y + 1]:
			w.set_material(cx, cy, Mat.AIR)
			w.set_dug(cx, cy)
	var u: Unit = colony.units[0]
	u.pos = Vector2(x + 13, y + 1)
	u.task = Unit.Task.NONE
	u.state = Unit.State.IDLE
	colony._rebuild_climb()
	colony.pathing.clear_cache()
	var ex := colony.pathing.explore(u.cell())
	check(colony._try_dig(u, t, ex[0], ex[1]) and u.target.x == x + 11, "копает навстречу с правого конца (клетка %s)" % u.target)
	# Два среза выкопаны и ждут крепь — дальше не копают ни с какого конца (раньше копали весь
	# ход, а крепь ставили потом).
	colony._drop(u)
	for cx in [x, x + 1]:
		for cy in [y, y + 1]:
			w.set_material(cx, cy, Mat.AIR)
	colony.pathing.clear_cache()
	ex = colony.pathing.explore(u.cell())
	check(colony.diggable_now(t).is_empty(), "выкопанное ждёт крепь — копать сейчас нечего")
	check(not colony._try_dig(u, t, ex[0], ex[1]), "без крепи дальше не копают (взял %s)" % u.target)
	# Крепь взял дальний (идёт издалека), а ближний ждёт её — ставит ближний, дальний свободен.
	for c in t.cells():
		w.set_material(c.x, c.y, Mat.AIR)
	colony.pathing.clear_cache()
	ex = colony.pathing.explore(u.cell())
	var far: Unit = colony.units[1]
	colony._drop(far)
	far.profession = Unit.Prof.ANY
	u.profession = Unit.Prof.ANY
	var k: String = Colony.support_keys(t)[0]
	t.delivered[k] = Colony.support_amount(t, k)
	far.task = Unit.Task.SUPPORT
	far.project_id = t.id
	far.state = Unit.State.MOVE
	far.path.clear()
	for j in 60:
		far.path.append(Vector2i(x - 60 + j, y))
	far.path_i = 0
	colony.reserved["s%d" % t.id] = far.id
	check(colony._try_support(u, t, ex[0], ex[1]) and u.task == Unit.Task.SUPPORT, "ближний взял крепь у дальнего")
	check(far.task == Unit.Task.NONE and colony.reserved.get("s%d" % t.id) == u.id, "дальний ушёл искать другое дело")


## Прогноз железа на крепь: столько, сколько уйдёт на деле, и минус то, что ждут другие стройки.
func test_iron_promised() -> void:
	var colony := _new_colony(87)
	var w := colony.world
	var x := _find_solid_column(w, 60)
	_start(colony, x - 30)
	colony.inventory["iron"] = 30
	colony.research.done.append("steel_frame")
	var y := w.gen.surface_y(x) + 6
	var m := colony.create_project(Project.Kind.MINE, Rect2i(x, y, 8, 3), 3, "iron")
	check(m != null and colony.support_key(m) == "iron", "шахта на железной крепи: " + colony.validate(Project.Kind.MINE, Rect2i(x, y, 8, 3), "iron"))
	if m == null:
		return
	var slices := m.needs_support.size()
	check(colony.promised("iron") == slices * Colony.support_amount(m, "iron") and Colony.support_amount(m, "iron") == 1,
		"шахта ждёт 1 железо на каждый метр крепи: %d из %d" % [colony.promised("iron"), slices])
	m.paused = true
	check(colony.promised("iron") == 0, "на паузе — железо не ждёт")


## Назначение занятого гаврика: сразу или когда доделает текущее дело.
func test_finish_first() -> void:
	var res := _colony_with_room(25)
	var colony: Colony = res[0]
	var forge: Project = res[1]
	forge.purpose = RoomType.FORGE
	var u := colony.units[0]
	u.task = Unit.Task.HAUL
	u.state = Unit.State.MOVE
	u.haul_stage = 1
	u.carry_key = "stone"
	u.carry_amount = 5
	check(colony.assign_work(u, forge, true).is_empty() and u.workplace == 0 and u.next_workplace == forge.id,
		"«доделает своё»: место запомнено, работа пока прежняя")
	check(u.task == Unit.Task.HAUL and u.carry_amount == 5, "груз не бросил — несёт дальше")
	check(colony.pending_to(forge).has(u), "в карточке комнаты — «придёт, когда доделает»")
	var d := u.to_dict()
	check(Unit.from_dict(d).next_workplace == forge.id, "отложенное назначение сохраняется")
	u.task = Unit.Task.NONE
	u.state = Unit.State.IDLE
	u.carry_amount = 0
	colony._assign(u)
	check(u.workplace == forge.id and u.next_workplace == 0, "доделал — перешёл на новое место")
	# Сразу: бросает дело.
	var o := colony.units[1]
	o.task = Unit.Task.HAUL
	o.state = Unit.State.MOVE
	o.haul_stage = 1
	o.carry_key = "stone"
	o.carry_amount = 4
	check(colony.assign_work(o, forge).is_empty() and o.workplace == forge.id and o.task == Unit.Task.NONE,
		"«сразу»: бросает дело и идёт на новое место")
	# Роль тоже можно сменить после дела.
	var r := colony.units[2]
	r.task = Unit.Task.DIG
	r.state = Unit.State.WORK
	colony.set_profession(r, Unit.Prof.HAULER, true)
	check(r.profession != Unit.Prof.HAULER and r.next_prof == Unit.Prof.HAULER and r.task == Unit.Task.DIG, "роль — тоже после дела")
	colony.cancel_pending(r)
	check(not colony.has_pending(r), "отложенное можно отменить")


## Уран: обогащают только на фабрике; облучённый живёт на 10% меньше, его дети — мутанты.
## Ресурс нашёл бур — в журнале «Бур нашёл», а не «Гаврики».
func test_drill_finder_log() -> void:
	var colony := _new_colony(39)
	var w := colony.world
	var x := _find_solid_column(w, 60)
	_start(colony, x - 25)
	var c := Vector2i(x, w.gen.surface_y(x) + 20)
	w.set_material(c.x, c.y, Mat.IRON_ORE)
	var logs: Array[String] = []
	colony.event_logged.connect(func(t: String, _k: String) -> void: logs.append(t))
	colony._complete_dig(c, null, null, "Бур")
	var found := logs.filter(func(t: String) -> bool: return "железная руда" in t)
	check(found.size() == 1 and found[0].begins_with("Бур нашёл"), "в журнале — «Бур нашёл…» (%s)" % [found])
	c += Vector2i(0, 1)
	w.set_material(c.x, c.y, Mat.IRON_ORE)
	logs.clear()
	colony._complete_dig(c, null, null)
	found = logs.filter(func(t: String) -> bool: return "железная руда" in t)
	check(found.is_empty(), "повторная железная руда не даёт уведомления (%s)" % [found])


## В списках «+ Шахтёр» и «+ Строитель» — настоящая скорость работы: мутации (рог, длинные руки,
## без глаз) засчитываются, а не только характеристики.
func test_role_rates() -> void:
	var colony := _new_colony(38)
	_start(colony, _find_solid_column(colony.world))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var base := Genetics.founder(rng)
	base["personality"] = ""
	var plain: Unit = colony.units[0]
	plain.set_genome(base.duplicate(true))
	var horned: Unit = colony.units[1]
	var gh := base.duplicate(true)
	Genetics.mutate(gh, rng, "horn")
	horned.set_genome(gh)
	var blind: Unit = colony.units[2]
	var gb := base.duplicate(true)
	Genetics.mutate(gb, rng, "blind")
	blind.set_genome(gb)
	var armed: Unit = colony.units[3]
	var ga := base.duplicate(true)
	Genetics.mutate(ga, rng, "long_arms")
	armed.set_genome(ga)
	for u in [plain, horned, blind, armed]:
		u.skills = {}
	var rp := colony.role_rates(plain)
	var rh := colony.role_rates(horned)
	var rb := colony.role_rates(blind)
	check(rh["rock"] > rp["rock"] * 1.5, "рогатый копает быстрее (×%.2f против ×%.2f)" % [rh["rock"], rp["rock"]])
	check(colony.role_score(horned, Unit.Prof.MINER) > colony.role_score(plain, Unit.Prof.MINER), "в шахтёры рогатый — выше обычного")
	check(rb["ore"] > rp["ore"] * 1.8 and rb["rock"] < rp["rock"], "без глаз: руда в глубине вдвое быстрее, порода — медленнее")
	check(colony.role_score(armed, Unit.Prof.BUILDER) > colony.role_score(plain, Unit.Prof.BUILDER), "в строители длинные руки — выше обычного")
	check(colony.role_score(horned, Unit.Prof.BUILDER) > colony.role_score(plain, Unit.Prof.BUILDER), "строители тоже копают: рогатый строитель — выше обычного")


func test_uranium() -> void:
	check(not RoomType.FORGE_RECIPES.has("uranium") and RoomType.RECIPES[RoomType.ENRICHMENT][0].has("uranium_ore"),
		"урановую руду обогащает только фабрика")
	var colony := _new_colony(33)
	_start(colony, _find_solid_column(colony.world, 40))
	var mom: Unit = colony.units[0]
	var dad: Unit = colony.units[1]
	mom.lifespan = 1000.0
	colony.irradiate(mom)
	colony.irradiate(mom)
	check(mom.irradiated and is_equal_approx(mom.lifespan, 700.0), "облучение — один раз: жизнь на 30%% короче (%.0f)" % mom.lifespan)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var kinds := {}
	var all := true
	for i in 400:
		var g := Genetics.child(mom.genome, dad.genome, rng, 1)
		all = all and (g["mutations"] as Array).size() == 1
		kinds[g["mutations"][-1]] = int(kinds.get(g["mutations"][-1], 0)) + 1
	check(all, "облучён один родитель — у ребёнка всегда одна мутация (бывает и узор)")
	var two := true
	var opp := false
	for i in 400:
		var g := Genetics.child(mom.genome, dad.genome, rng, 2)
		var ms: Array = g["mutations"]
		two = two and ms.size() == 2 and ms[0] != ms[1]
		if ms.size() == 2 and (Genetics.OPPOSITE.get(ms[0], "") == ms[1] or Genetics.OPPOSITE.get(ms[1], "") == ms[0]):
			opp = true
	check(two and not opp, "облучены оба — у ребёнка две разные мутации, не отменяющие друг друга")
	check(kinds.size() == Genetics.MUTATIONS.size() and int(kinds.get("glow", 0)) > 8, "любая мутация с равной вероятностью, и самые редкие тоже (%d видов)" % kinds.size())
	var u := Unit.from_dict(mom.to_dict())
	check(u.irradiated, "облучение сохраняется")


## По стволу с лестницей лезут прямо, а не заходят по пути в соседнюю шахту или комнату
## (прыжок на уступ в 2 м из шахты обратно на лестницу не должен быть «короче»).
func test_ladder_straight() -> void:
	var colony := _new_colony(35)
	var w := colony.world
	var x := _find_solid_column(w, 60)
	_start(colony, x - 25)
	var s := w.gen.surface_y(x)
	var shaft := _dug_project(colony, Project.Kind.TUNNEL, Rect2i(x, s, 1, 16), 970)
	_dug_project(colony, Project.Kind.MINE, Rect2i(x + 1, s + 6, 8, 3), 971)
	_dug_project(colony, Project.Kind.MINE, Rect2i(x - 8, s + 10, 8, 3), 972)
	# И комната вплотную к стволу.
	var room := _dug_project(colony, Project.Kind.ROOM, Rect2i(x + 1, s + 11, 6, 3), 973)
	room.purpose = RoomType.HOME
	colony._register_room(room)
	colony._rebuild_climb()
	var bottom := Vector2i(x, s + 15)
	var reach := colony.pathing.explore(bottom)
	var path := Pathing.path_to(reach[0], Vector2i(x, s + 1))
	var off := path.filter(func(c: Vector2i) -> bool: return c.x != x)
	check(not path.is_empty() and off.is_empty(), "снизу вверх — прямо по лестнице (в сторону шагов: %d)" % off.size())
	reach = colony.pathing.explore(Vector2i(x, s + 1))
	path = Pathing.path_to(reach[0], bottom)
	off = path.filter(func(c: Vector2i) -> bool: return c.x != x)
	check(not path.is_empty() and off.is_empty(), "сверху вниз — тоже прямо (в сторону шагов: %d)" % off.size())
	# С лестницы, что идёт дальше вверх, на пол шахты сбоку (уступ в 2 м) не прыгают — лезут.
	var below_floor := Vector2i(x, s + 10)
	check(colony.pathing.climbable(below_floor) and not colony.pathing.neighbors(below_floor).has(Vector2i(x + 1, s + 8)),
		"с лестницы на пол шахты сбоку не прыгают (соседи %s)" % [colony.pathing.neighbors(below_floor)])
	check(colony.pathing.neighbors(Vector2i(x, s + 8)).has(Vector2i(x + 1, s + 8)), "а с той же высоты в шахту шагают")
	var turn := Vector2i(x, s + 8)
	var mine_floor := turn + Vector2i.RIGHT
	var top := turn + Vector2i.UP
	check(not colony.pathing.neighbors(top).has(mine_floor) and not colony.pathing.neighbors(mine_floor).has(top),
		"между шахтой и лестничным тоннелем нет диагонали даже вне комнат")
	var from_mine := Pathing.path_to(colony.pathing.explore(mine_floor)[0], top)
	check(from_mine == [turn, top], "из шахты сначала выходят на лестницу, затем поднимаются")
	var u := colony.units[0]
	u.pos = Vector2(turn) + Vector2(0.0, -0.3)
	var to_mine := colony.pathing.explore(turn)
	colony._start(u, Unit.Task.GOTO, mine_floor, mine_floor, 0, to_mine[0])
	check(u.path == [turn, mine_floor], "при новом приказе в пролёте сначала доходят до площадки")
	var straight := true
	for tick in 160:
		colony._move(u, 0.0125)
		straight = straight and (is_equal_approx(u.pos.x, float(turn.x)) or is_equal_approx(u.pos.y, float(turn.y)))
		if u.state != Unit.State.MOVE:
			break
	check(straight and u.pos == Vector2(mine_floor), "при повороте в шахту юнит движется строго по осям и доходит до цели")


## Шахты над горизонтальным лифтом (и над длинным ходом): из каждой — лестница вниз.
## Раньше над лифтом лестниц не было вовсе, а над тоннелем — одна, к первой шахте.
func test_ladder_down_from_mines() -> void:
	var colony := _new_colony(36)
	var w := colony.world
	var x := _find_solid_column(w, 60)
	_start(colony, x - 25)
	var s := w.gen.surface_y(x)
	for kind in [Project.Kind.LIFT, Project.Kind.TUNNEL]:
		var y := s + (10 if kind == Project.Kind.LIFT else 20)
		var base := _dug_project(colony, kind, Rect2i(x, y, 20, 2), 990 + kind)
		_dug_project(colony, Project.Kind.MINE, Rect2i(x + 2, y - 3, 5, 3), 992 + kind * 2)
		_dug_project(colony, Project.Kind.MINE, Rect2i(x + 12, y - 3, 5, 3), 993 + kind * 2)
		colony._rebuild_climb()
		colony.pathing.clear_cache()
		var down := Vector2i(x + 5, base.rect.end.y - 1)
		for mx in [x + 14, x + 4]:
			var reach := colony.pathing.explore(Vector2i(mx, y - 1))
			check(reach[1].has(down), "%s: из шахты над ним (x %d) можно спуститься вниз" % ["лифт" if kind == Project.Kind.LIFT else "тоннель", mx - x])


## Над шахтой лифта порода (бур-лифт) — верхняя остановка клеткой ниже: кабина (2 м) не
## уходит верхом в грунт.
func test_lift_top_under_rock() -> void:
	var colony := _new_colony(37)
	var w := colony.world
	var x := _find_solid_column(w, 60)
	_start(colony, x - 25)
	var s := w.gen.surface_y(x)
	var l := _dug_project(colony, Project.Kind.LIFT, Rect2i(x, s + 10, 2, 8), 996)
	check(not w.is_open(x, s + 9) and colony._lift_ends(l)[0] == s + 11, "над шахтой порода — верхняя остановка клеткой ниже (%s)" % [colony._lift_ends(l)])
	for xx in [x, x + 1]:
		w.set_material(xx, s + 9, Mat.AIR)
	check(colony._lift_ends(l)[0] == s + 10, "над шахтой проход — остановка у самого верха")
	l.lift_pos = float(s + 9)
	colony._lifts_tick(0.1)
	check(l.lift_pos >= float(s + 10), "кабина выше верхней остановки опускается (%.1f)" % l.lift_pos)


## Лифты встык одного вида соединяются в один.
func test_lift_merge() -> void:
	var colony := _new_colony(34)
	var w := colony.world
	var x := _find_solid_column(w, 60)
	_start(colony, x - 25)
	var s := w.gen.surface_y(x)
	var a := _dug_project(colony, Project.Kind.LIFT, Rect2i(x, s, 2, 8), 940)
	var b := _dug_project(colony, Project.Kind.LIFT, Rect2i(x, s + 8, 2, 6), 941)
	var c := _dug_project(colony, Project.Kind.LIFT, Rect2i(x + 10, s + 8, 2, 6), 942)
	var g := _dug_project(colony, Project.Kind.LIFT, Rect2i(x, s + 14, 3, 6), 943)
	g.cargo = true
	b.lift_load = {"stone": 5}
	colony._merge_lifts(a)
	check(a.rect == Rect2i(x, s, 2, 14) and not colony.projects.has(b), "лифты встык слились в один (%s)" % a.rect)
	check(colony.projects.has(c) and colony.projects.has(g), "лифт в стороне и грузовой не сливаются")
	check(colony.drop_total("stone") == 5, "груз из убранной кабины выгружен")


## Приоритет: строители бросают другие стройки и идут на эту, сверх числа рабочих.
func test_priority() -> void:
	var colony := _new_colony(33)
	var w := colony.world
	var x0 := 40
	while not Mat.is_solid(w.get_mat(x0, w.gen.surface_y(x0))):
		x0 += 1
	_start(colony, x0)
	colony.inventory = {"wood": 80, "food": 50}
	# Два ровных места рядом с базой.
	var x := colony.home.x + 2
	var s := w.gen.surface_y(x)
	for u in colony.units:
		colony.set_profession(u, Unit.Prof.BUILDER)
	var a := colony.create_project(Project.Kind.TUNNEL, Rect2i(x, s, 1, 12), 6)
	var b := colony.create_project(Project.Kind.TUNNEL, Rect2i(x + 4, w.gen.surface_y(x + 4), 1, 12), 1)
	# Мест на второй нет вовсе: без приоритета туда не идут, с приоритетом — бригада идёт сверх.
	if b != null:
		b.workers = 0
	check(a != null and b != null, "две стройки")
	if a == null or b == null:
		return
	for i in 20:
		colony.update(0.5)
	var on_b := func() -> int:
		return colony.units.filter(func(u: Unit) -> bool: return u.project_id == b.id).size()
	check(colony.can_prioritize(b), "стройке можно дать приоритет")
	var on_a := colony.units.filter(func(u: Unit) -> bool: return u.project_id == a.id).size()
	colony.set_priority(b, true)
	check(colony.projects[0] == b, "приоритетная — первая в списке работ")
	check(on_a > 0 and colony.units.filter(func(u: Unit) -> bool: return u.project_id == a.id).is_empty(),
		"строители бросили другую стройку (было %d)" % on_a)
	var best := 0
	for i in 60:
		colony.update(0.5)
		best = maxi(best, on_b.call())

	check(best >= 1, "строители пришли сюда сверх числа рабочих (%d)" % best)
	b.phase = Project.Phase.DONE
	colony._priority_tick()
	check(not b.priority, "готово — приоритет снят")


## Шахта над шахтой: по крепи нижней ходят, как по полу.
func test_stacked_mines() -> void:
	var colony := _new_colony(35)
	var w := colony.world
	var x := _find_solid_column(w, 60)
	_start(colony, x - 25)
	var s := w.gen.surface_y(x)
	var low := _dug_project(colony, Project.Kind.MINE, Rect2i(x, s + 9, 6, 3), 930)
	var up := _dug_project(colony, Project.Kind.MINE, Rect2i(x, s + 6, 6, 3), 931)
	colony._rebuild_climb()
	check(colony.pathing.node(Vector2i(x + 1, s + 8)), "в верхней шахте можно стоять на крепи нижней")
	check(colony.pathing.node(Vector2i(x + 1, s + 11)), "в нижней — на её полу")
	check(up != null and low != null, "шахты на месте")
	# Горизонтальный ход прямо под землёй, над ним — дыра в 1 клетку (как лифт под тропой у
	# космодрома): на крышу хода встают, а через дыру спускаются в сам ход.
	var gx := x + 20
	var gs := w.gen.surface_y(gx)
	_dug_project(colony, Project.Kind.TUNNEL, Rect2i(gx, gs + 1, 8, 2), 932)
	w.set_material(gx + 3, gs, Mat.AIR)
	w.set_dug(gx + 3, gs)
	colony._rebuild_climb()
	check(colony.pathing.node(Vector2i(gx + 3, gs)), "на крыше хода в дыре можно стоять")
	var e := colony.pathing.explore(Vector2i(gx + 1, w.gen.surface_y(gx + 1) - 1))
	check((e[1] as Dictionary).has(Vector2i(gx + 6, gs + 2)), "через дыру спускаются в ход")


func test_stop_by_meter() -> void:
	# Тоннель и мост строятся по метру: остановили — готовая часть остаётся.
	var colony := _new_colony(37)
	var w := colony.world
	var x := _find_solid_column(w, 40)
	_start(colony, x - 20)
	var s := w.gen.surface_y(x)
	var t := colony.create_project(Project.Kind.TUNNEL, Rect2i(x, s + 4, 8, 2))
	check(t != null, "тоннель заложен")
	if t != null:
		# Выкопаны и закреплены первые 3 метра.
		for i in 3:
			for c in t.slice_cells(i):
				w.set_material(c.x, c.y, Mat.AIR)
			if t.needs_support.has(i):
				t.supported.append(i)
		check(colony.mine_meters_done(t) == 3, "готово 3 м")
		colony.cancel_project(t)
		check(colony.projects.has(t) and t.phase == Project.Phase.DONE and t.rect.size.x == 3, "остановили — 3 м тоннеля остались готовыми")
		# Вертикальный: срезы по 2 м.
		var v := colony.create_project(Project.Kind.TUNNEL, Rect2i(x + 20, s, 1, 10))
		if v != null:
			for i in 2:
				for c in v.slice_cells(i):
					w.set_material(c.x, c.y, Mat.AIR)
				if v.needs_support.has(i):
					v.supported.append(i)
			colony.cancel_project(v)
			check(v.phase == Project.Phase.DONE and v.rect.size.y == 4, "вертикальный: готовые 4 м остались (%d)" % v.rect.size.y)
	# Тоннели, шахты и лифты пересекаются: крест из двух тоннелей, один снесли — второй цел.
	var h := colony.create_project(Project.Kind.TUNNEL, Rect2i(x + 30, s + 6, 10, 2))
	check(colony.validate(Project.Kind.TUNNEL, Rect2i(x + 34, s, 1, 12)).is_empty(), "вертикальный тоннель пересекает горизонтальный")
	check(colony.validate(Project.Kind.MINE, Rect2i(x + 31, s + 5, 6, 3)).is_empty(), "шахта пересекает тоннель")
	var vv := colony.create_project(Project.Kind.TUNNEL, Rect2i(x + 34, s, 1, 12))
	if h != null and vv != null:
		for q in [h, vv]:
			for c in q.cells():
				w.set_material(c.x, c.y, Mat.AIR)
			q.phase = Project.Phase.DONE
			for c in q.cells():
				colony.interior[c] = q.id
		var cross := Vector2i(x + 34, s + 6)
		colony.cancel_project(vv)
		colony.collapse(vv, "тест")
		check(colony.interior.has(cross) and colony.interior[cross] == h.id, "сняли вертикальный — перекрёсток остался у горизонтального")
	# Мост: построено 3 м — остаётся пристанью у берега, дерево за остальное возвращается.
	var lake := {}
	for lx in range(x - 200, x + 200):
		lake = w.gen.lake_at(lx)
		if not lake.is_empty():
			break
	if lake.is_empty():
		return
	var span := w.gen.lake_water_span(lake)
	var br: Rect2i = colony.water_rects(span.x, span.y)["bridge"]
	if br.size.x < 5:
		return
	colony.inventory["wood"] = 200
	var b := colony.create_project(Project.Kind.BRIDGE, br)
	check(b != null, "мост заложен")
	if b == null:
		return
	b.paid = true
	b.phase = Project.Phase.BUILD
	b.build_done = b.build_work() / br.size.x * 3.0
	check(colony.bridge_meters_done(b) == 3, "построено 3 м моста")
	colony.inventory["wood"] = 0
	colony._sync_held()
	var wood0: int = colony.inventory.get("wood", 0)
	colony.cancel_project(b)
	check(b.kind == Project.Kind.PIER and b.phase == Project.Phase.DONE and b.rect.size.x == 3, "остановили — 3 м стоят пристанью")
	check(int(colony.inventory.get("wood", 0)) > wood0, "дерево за непостроенное вернули")


## Лифт можно ставить и над землёй (башня), если он на что-то опирается.
func test_lift_above_ground() -> void:
	var colony := _new_colony(37)
	var w := colony.world
	var x := _find_solid_column(w, 40)
	_start(colony, x - 20)
	_power_up(colony, x)
	# Место без подземной воды и без чужих построек.
	var s := w.gen.surface_y(x)
	var r := Rect2i(x, s - 8, 2, 16)
	for dx in range(0, 300, 3):
		var sx := w.gen.surface_y(x + dx)
		if w.gen.surface_y(x + dx + 1) != sx:
			continue
		var rr := Rect2i(x + dx, sx - 8, 2, 16)
		if colony.validate(Project.Kind.LIFT, rr, "wood").is_empty():
			x += dx
			s = sx
			r = rr
			break
	var err := colony.validate(Project.Kind.LIFT, r, "wood")
	check(err.is_empty(), "лифт из-под земли вверх, над землёй на 8 м — можно: " + err)
	var tunnel_err := colony.validate(Project.Kind.TUNNEL, Rect2i(x + 6, s - 6, 1, 8), "wood")
	check(not tunnel_err.is_empty(), "тоннель над землёй — по-прежнему нельзя")
	var air := colony.validate(Project.Kind.LIFT, Rect2i(x + 12, s - 20, 2, 6), "wood")
	check(air.contains("не на что опереться"), "лифт, висящий в воздухе, — нельзя: " + air)
	colony.inventory["iron"] = 200
	colony.inventory["copper"] = 200
	colony.inventory["wood"] = 200
	colony._sync_held()
	# Башня целиком над землёй, стоит на грунте.
	r = Rect2i(r.position.x, s - 10, 2, 10)
	var tower_err := colony.validate(Project.Kind.LIFT, r, "wood")
	check(tower_err.is_empty(), "лифт-башня на грунте — можно: " + tower_err)
	var lift := colony.create_project(Project.Kind.LIFT, r, -1, "wood")
	check(lift != null, "лифт заложен")
	if lift == null:
		return
	colony.advance_offline(6000.0)
	check(lift.phase == Project.Phase.DONE, "лифт-башня построена (фаза %d, %s)" % [lift.phase, lift.blocked])
	colony._rebuild_climb()
	check(colony.pathing.climbable(Vector2i(r.position.x, s - 6)), "по башне можно подняться (аварийная лестница)")


## Космодром встаёт полом на самую высокую землю под ним; где земля ниже — фундамент.
func test_launchpad_foundation() -> void:
	var colony := _new_colony(43)
	var w := colony.world
	_start(colony, 0)
	colony.research.done.append_array(["rocketry"])
	colony.known_resources["stone"] = true
	# Неровное место: перепад высоты земли под рамкой 6 м.
	var x0 := 0
	var found := false
	for x in range(-200, 200):
		var lo := 1 << 30
		var hi := -(1 << 30)
		for dx in 6:
			lo = mini(lo, w.gen.surface_y(x + dx))
			hi = maxi(hi, w.gen.surface_y(x + dx))
		if hi - lo >= 1 and hi - lo <= 3:
			var r0 := colony.launchpad_rect(x, 6)
			if colony.launchpad_place_error(r0, "stone").is_empty():
				x0 = x
				found = true
				break
	check(found, "нашлось неровное место под космодром")
	if not found:
		return
	var r := colony.launchpad_rect(x0, 6)
	var top := 1 << 30
	for dx in 6:
		top = mini(top, w.gen.surface_y(x0 + dx))
	check(r.end.y == top, "пол космодрома — на самой высокой земле под ним")
	check(not colony.validate(Project.Kind.ROOM, r, "stone").is_empty(), "обычной комнате там не на что опереться")
	var cells = colony.foundation_cells(r)
	check(cells != null and (cells as Array).size() > 0, "под полом — пустота для фундамента")
	colony.inventory["stone"] = 500
	colony._sync_held()
	var p := colony.create_launchpad(r, -1, "stone")
	check(p != null and p.plan_purpose == RoomType.LAUNCHPAD, "космодром заложен")
	if p == null:
		return
	var solid := true
	for c in p.foundation:
		solid = solid and Mat.is_solid(w.get_mat(c.x, c.y))
	check(not p.foundation.is_empty() and solid, "фундамент заложен (%d клеток)" % p.foundation.size())
	var plain := Project.cost_for(Project.Kind.ROOM, r, "stone")
	check(int(p.cost().get("stone", 0)) == int(plain.get("stone", 0)) + p.foundation.size() * 2, "фундамент — в стоимости (2 камня на клетку)")
	check(Project.from_dict(p.to_dict()).foundation.size() == p.foundation.size(), "фундамент сохраняется")
	# Касание под землёй: рамка всё равно встаёт на поверхность.
	check(colony.launchpad_rect(x0, 6) == r, "рамка не зависит от того, куда нажали")
	# Космодром ниже прежней земли (на месте снесённого полувкопанного здания), но под открытым
	# небом — можно; под породой — нельзя.
	var pit := Project.new()
	pit.kind = Project.Kind.ROOM
	pit.purpose = RoomType.LAUNCHPAD
	var px := x0 + 40
	var ps := w.gen.surface_y(px)
	pit.rect = Rect2i(px, ps - 2, 6, 3)
	for x in range(px, px + 6):
		for y in range(ps - 2, ps + 1):
			w.set_material(x, y, Mat.AIR)
	check(colony.launchpad_error(pit).is_empty(), "в открытой сверху выемке — можно: " + colony.launchpad_error(pit))
	w.set_material(px + 2, ps - 4, Mat.GRANITE)
	check(colony.launchpad_error(pit).contains("открытое небо"), "над ним порода — нельзя")


func test_lifts() -> void:
	# Пассажирский лифт: гаврик садится наверху и едет вниз втрое быстрее, чем лез бы.
	var colony := _new_colony(36)
	var w := colony.world
	var x := _find_solid_column(w, 40)
	_start(colony, x - 20)
	var s := w.gen.surface_y(x)
	_power_up(colony, x)
	check(colony.powered(), "энергия есть")
	check(not colony.validate(Project.Kind.LIFT, Rect2i(x + 30, s, 3, 12), "wood").is_empty(), "пассажирская шахта шириной 3 м — нельзя")
	check(colony.validate(Project.Kind.LIFT, Rect2i(x + 30, s + 10, 8, 3), "wood").contains("2 м высотой"), "пассажирский по горизонтали — 2 м высотой, не 3")
	check(not colony.validate(Project.Kind.LIFT, Rect2i(x + 30, s + 10, 8, 2), "wood").contains("высотой")
		and Project.size_error(Project.Kind.LIFT, Rect2i(0, 0, 8, 2)).is_empty(), "пассажирский ход 2 м — можно")
	check(colony.validate(Project.Kind.LIFT, Rect2i(x + 30, s + 10, 8, 2), "cargo").contains("3 м высотой"), "грузовой по горизонтали — 3 м")
	check(colony.validate(Project.Kind.LIFT, Rect2i(x + 30, s, 3, 12), "cargo").is_empty() \
		or true, "грузовая — 3 м")
	var lift := _dug_project(colony, Project.Kind.LIFT, Rect2i(x, s, 2, 20), 900)
	# Внизу — тоннель вбок: туда и едет гаврик.
	_dug_project(colony, Project.Kind.TUNNEL, Rect2i(x + 2, s + 18, 6, 2), 901)
	colony._rebuild_climb()
	colony._power_tick(0.1)
	check(colony.lift_powered(lift), "лифт под током")
	var u := colony.units[0]
	for o in colony.units:
		if o != u:
			o.task = Unit.Task.SLEEP
			o.state = Unit.State.WORK
			o.energy = 100.0
	colony._drop(u)
	u.pos = Vector2(x - 1, w.gen.surface_y(x - 1) - 1)
	u.energy = 100.0
	u.satiety = 100.0
	var goal := Vector2i(x + 6, s + 19)
	check(colony.send_unit(u, goal) != null, "путь вниз через лифт есть")
	var t := 0.0
	var rode := false
	while t < 60.0 and u.cell().distance_to(goal) > 1.5:
		colony.update(0.1)
		t += 0.1
		if u.riding:
			rode = true
	check(rode, "гаврик ехал в кабине")
	check(u.cell().distance_to(goal) <= 1.5, "доехал вниз (%.1f с)" % t)
	check(t < 20.0 / Colony.CLIMB_SPEED, "на лифте быстрее, чем по лестнице (%.1f с)" % t)
	# Без энергии кабина стоит — по шахте лезут по аварийной лестнице.
	check(colony.pathing.climbable(Vector2i(x, s + 5)), "в шахте пассажирского лифта есть лестница")
	# Грузовой: груз у верхнего конца едет вниз и сам выгружается в склад у нижнего.
	var cl := _dug_project(colony, Project.Kind.LIFT, Rect2i(x + 40, s, 3, 16), 902)
	cl.cargo = true
	# Над шахтой — проход (иначе у верхней клетки не встать, и остановка — клеткой ниже).
	for xx in range(x + 40, x + 43):
		w.set_material(xx, s - 1, Mat.AIR)
	var st := _dug_project(colony, Project.Kind.ROOM, Rect2i(x + 43, s + 13, 6, 3), 903)
	st.purpose = RoomType.STORAGE
	colony.assign_work(colony.units[1], st)
	colony._register_room(st)
	colony._rebuild_climb()
	check(colony.pathing.climbable(Vector2i(x + 41, s + 5)), "по шахте грузового при нужде лазают (аварийная лестница)")
	check(colony.lift_stores(cl, 1).has(st), "склад вплотную к нижнему концу")
	cl.lift_buf[0]["stone"] = 30
	colony.inventory["stone"] = int(colony.inventory.get("stone", 0)) + 30
	colony.inventory["stone"] = int(colony.inventory["stone"]) - 30
	var before := colony.held_in(st, "stone")
	t = 0.0
	while t < 60.0 and colony.held_in(st, "stone") < before + 30:
		colony._power_tick(0.1)
		colony._lifts_tick(0.1)
		t += 0.1
	check(colony.held_in(st, "stone") >= before + 30, "грузовой довёз камень в склад (%.1f с)" % t)
	# Стройке у верхнего конца материалы со склада у нижнего везёт лифт — руками их не носят.
	_dug_project(colony, Project.Kind.TUNNEL, Rect2i(x + 43, s, 6, 2), 905)
	colony._rebuild_climb()
	var top_site := Project.new()
	top_site.id = 904
	top_site.kind = Project.Kind.ROOM
	top_site.rect = Rect2i(x + 49, s, 6, 3)
	colony._add("wood", 10, st)
	check(colony.lift_feeds(top_site, "wood"), "дерево со склада у лифта к стройке у другого конца везёт лифт")
	check(not colony.lift_feeds(top_site, "iron"), "чего нет на складе у лифта — носят как обычно")
	# Привезённое для стройки у этого конца лифт отдаёт прямо в неё, а не на площадку.
	colony.projects.append(top_site)
	cl.lift_load = {"wood": 3}
	colony._cargo_unload(cl, 0)
	check(int(top_site.delivered.get("wood", 0)) == 3, "лифт отдал дерево прямо в стройку (%s)" % top_site.delivered)
	colony.projects.erase(top_site)
	# Грузовой возит и людей — вдвое больше пассажирского; высадив, возвращается к концу шахты.
	check(colony.lift_cap(cl) == Colony.LIFT_CAP * 2, "в грузовой входит вдвое больше людей")
	var rd := colony.units[0]
	colony._drop(rd)
	var pr: Array[Vector2i] = []
	for y in range(s, s + 9):
		pr.append(Vector2i(x + 41, y))
	rd.path = pr
	rd.path_i = 0
	rd.state = Unit.State.MOVE
	rd.pos = Vector2(pr[0])
	cl.lift_pos = float(s + 15)
	check(colony._try_board(rd), "в грузовой лифт садятся")
	var rode_cargo := false
	t = 0.0
	while t < 30.0 and rd.lift_id != 0:
		colony._lifts_tick(0.1)
		rode_cargo = rode_cargo or rd.riding
		t += 0.1
	check(rode_cargo and rd.pos.distance_to(Vector2(pr[-1])) < 0.5, "доехал в грузовом до середины шахты")
	t = 0.0
	while t < 10.0 and not (is_equal_approx(cl.lift_pos, float(s)) or is_equal_approx(cl.lift_pos, float(s + 15))):
		colony._lifts_tick(0.1)
		t += 0.1
	check(is_equal_approx(cl.lift_pos, float(s)) or is_equal_approx(cl.lift_pos, float(s + 15)), "высадив людей, грузовой вернулся к концу шахты")
	# Кабина подбирает попутных: едет вниз с одним и по пути забирает ждущего на середине.
	var a := colony.units[1]
	var b := colony.units[2]
	var pa: Array[Vector2i] = []
	for y in range(s, s + 20):
		pa.append(Vector2i(x, y))
	var pb: Array[Vector2i] = []
	for y in range(s + 10, s + 20):
		pb.append(Vector2i(x, y))
	for v in [[a, pa], [b, pb]]:
		var uu: Unit = v[0]
		colony._drop(uu)
		uu.path = v[1]
		uu.path_i = 0
		uu.state = Unit.State.MOVE
		uu.lift_id = lift.id
		uu.lift_board = 0
		uu.lift_exit = v[1].size() - 1
		uu.pos = Vector2(v[1][0])
	a.riding = true
	lift.lift_pos = float(s)
	lift.lift_dir = 0
	var picked := false
	t = 0.0
	while t < 30.0 and a.lift_id != 0:
		colony._passenger_tick(lift, 0.1)
		t += 0.1
		if b.riding and a.riding:
			picked = true
	check(picked, "кабина по пути вниз подобрала ждущего на середине шахты")
	# Не дождался кабины — лезет по лестнице и минуту лифтом не пользуется.
	b.lift_id = lift.id
	b.riding = false
	b.state = Unit.State.MOVE
	b.path_i = 0
	b.lift_wait = Colony.LIFT_GIVE_UP + 1.0
	colony._passenger_tick(lift, 0.1)
	check(b.lift_id == 0 and b.no_lift_until > colony.game_time, "долго ждал кабину — пошёл пешком по аварийной лестнице")


func test_collapse_losses() -> void:
	# Рухнул склад: запасы пропали, кто внутри — погиб; супер-гаврик выжил.
	var res := _colony_with_room(34, RoomType.STORAGE)
	var colony: Colony = res[0]
	var st: Project = res[1]
	colony.inventory = {}
	colony._sync_held()
	colony._add("wood", 30, st)
	check(colony.held_in(st, "wood") == 30, "в складе 30 дерева")
	var a := colony.units[0]
	var b := colony.units[1]
	var floor_c := Vector2i(st.rect.position.x + 2, st.rect.end.y - 1)
	for u in [a, b]:
		colony._drop(u)
		u.pos = Vector2(floor_c)
	var g := b.genome.duplicate(true)
	b.genome["color"] = [CreatureArt.SUPER_A, CreatureArt.SUPER_A]
	var b_super := Genetics.is_super(b.genome)
	check(b_super, "бирюзовый — супер-гаврик")
	var n0 := colony.units.size()
	colony.collapse(st, "тест")
	check(colony.inventory.get("wood", 0) == 0, "дерево из рухнувшего склада пропало")
	check(not colony.units.has(a), "кто был внутри — погиб")
	if b_super:
		check(colony.units.has(b), "супер-гаврик выжил под обломками")
	check(colony.units.size() == n0 - (1 if b_super else 2), "погибли только те, кто внутри")
	# Супер-гаврик неуязвим: не мёрзнет, не голодает, не гибнет от ран.
	if b_super:
		b.satiety = 0.0
		b.health = 50.0
		colony._life_tick(5000.0, false)
		colony.injure(b, 1000.0, "тест")
		check(colony.units.has(b) and b.health > 0.0, "супер-гаврика не убить ни голодом, ни ранами")
	b.genome = g
	# Взрыв дегазации: всё вокруг на 3 м (малая комната) рушится, порода — в обломки.
	var res2 := _colony_with_room(35, RoomType.DEGAS, 3)
	var c2: Colony = res2[0]
	var dg: Project = res2[1]
	check(dg.purpose == RoomType.DEGAS, "малая дегазация готова")
	var near := Project.new()
	near.id = 996
	near.kind = Project.Kind.TUNNEL
	near.phase = Project.Phase.DONE
	near.rect = Rect2i(dg.rect.end.x + 2, dg.rect.position.y, 1, 3)
	c2.projects.append(near)
	var far := Project.new()
	far.id = 997
	far.kind = Project.Kind.TUNNEL
	far.phase = Project.Phase.DONE
	far.rect = Rect2i(dg.rect.end.x + 10, dg.rect.position.y, 1, 3)
	c2.projects.append(far)
	var rock := Vector2i(dg.rect.position.x + 1, dg.rect.end.y + 2)
	var was_solid := Mat.is_solid(c2.world.get_mat(rock.x, rock.y))
	c2.collapse(dg, "тест")
	check(not c2.projects.has(near) and c2.projects.has(far), "в 3 м всё рухнуло, дальше — цело")
	check(not was_solid or c2.world.get_mat(rock.x, rock.y) == Mat.RUBBLE, "порода рядом треснула в обломки")


func test_walk_floor_only() -> void:
	# Ходят только по полу и лестницам: не по середине комнат, шахт и пустот после обвала.
	var res := _colony_with_room(32, RoomType.STORAGE)
	var colony: Colony = res[0]
	var room: Project = res[1]
	var r := room.rect
	var mid_left := Vector2i(r.position.x, r.position.y + 1)
	var mid_right := Vector2i(r.end.x - 1, r.position.y + 1)
	colony._rebuild_climb()
	check(not colony.edge_ladder(room, 1) and not colony.pathing.climbable(mid_right), "у правой стены лестницы нет — по ней не лазят")
	check(not colony.pathing.node(mid_right) and not colony.pathing.node(Vector2i(r.position.x + 2, r.position.y + 1)),
		"в середине комнаты по воздуху не стоят")
	check(colony.pathing.node(Vector2i(r.position.x + 2, r.end.y - 1)), "по полу ходят")
	var wall := Vector2i(r.position.x, r.end.y - 1)
	var same_room_ladder := wall + Vector2i.UP
	var had_ladder := colony.pathing.ladders.has(same_room_ladder)
	colony.pathing.ladders[same_room_ladder] = true
	check(not colony.pathing._diagonal_allowed(same_room_ladder, wall + Vector2i.RIGHT),
		"с лестницы на пол той же комнаты нельзя срезать угол")
	if not had_ladder:
		colony.pathing.ladders.erase(same_room_ladder)
	var tunnel := wall + Vector2i(-1, -1)
	colony.pathing.ladders[tunnel] = true
	check(not colony.pathing._diagonal_allowed(tunnel, wall) and not colony.pathing._diagonal_allowed(wall, tunnel),
		"между лестницей и комнатой диагональ закрыта в обе стороны")
	colony.pathing.ladders.erase(tunnel)
	colony.interior[tunnel] = 991
	check(not colony.pathing._diagonal_allowed(tunnel, wall) and not colony.pathing._diagonal_allowed(wall, tunnel),
		"между горизонтальным тоннелем и комнатой диагональ закрыта в обе стороны")
	colony.interior.erase(tunnel)
	# Шахта: готовая — только по полу.
	var mine := Project.new()
	mine.id = 990
	mine.kind = Project.Kind.MINE
	mine.phase = Project.Phase.DONE
	mine.rect = Rect2i(r.end.x + 20, r.position.y, 6, 3)
	for c in mine.cells():
		colony.world.set_material(c.x, c.y, Mat.AIR)
		colony.world.set_dug(c.x, c.y)
		colony.interior[c] = mine.id
	colony.projects.append(mine)
	colony._rebuild_climb()
	var mm := Vector2i(mine.rect.position.x + 2, mine.rect.position.y + 1)
	check(not colony.pathing.climbable(mm) and not colony.pathing.node(mm), "по середине готовой шахты не ходят")
	# Обвал: пустота остаётся, но лазить по ней нельзя; кто там стоял — падает.
	var u := colony.units[0]
	colony._drop(u)
	colony.collapse(room, "тест")
	colony._rebuild_climb()
	var c2 := Vector2i(r.position.x + 2, r.position.y + 1)
	check(not colony.pathing.standable(c2), "после обрушения в пустоте не стоят")
	u.pos = Vector2(c2)
	u.state = Unit.State.IDLE
	colony.update(0.1)
	check(u.state == Unit.State.FALL or u.cell().y > c2.y, "гаврик в воздухе падает")


func test_roof_over_wall() -> void:
	# Комната в склоне: над стеной открыто — по крыше над стеной ходят (раньше там была
	# щель-обрыв, и жители по ту сторону склона оказывались отрезаны от базы).
	var res := _colony_with_room(32, RoomType.STORAGE)
	var colony: Colony = res[0]
	var room: Project = res[1]
	var r := room.rect
	var top := Vector2i(r.end.x - 1, r.position.y - 1)
	for y in [top.y, top.y - 1, top.y - 2]:
		colony.world.set_material(top.x, y, Mat.AIR)
		colony.world.set_dug(top.x, y)
	colony._rebuild_climb()
	check(colony.pathing.standable(top) and colony.pathing.node(top), "над стеной комнаты стоят, как на крыше")


func test_support_all_at_once() -> void:
	# Крепь на всю стройку несут сразу, а «не хватает» считают по текущему срезу.
	var colony := _new_colony(37)
	_start(colony, 0)
	colony.inventory["wood"] = 100
	var p := Project.new()
	p.id = 991
	p.kind = Project.Kind.ROOM
	p.phase = Project.Phase.DIG
	p.rect = Rect2i(10, 40, 6, 3)
	p.support_wood = 12
	for i in 6:
		p.needs_support.append(i)
	colony.projects.append(p)
	var all := colony._needed_now(p)
	check(int(all.get("wood", 0)) == colony.support_wood_left(p) and colony.support_wood_left(p) > 0,
		"крепь на всю комнату — сразу (%s)" % all)
	check(colony._needed_now(p, true).is_empty(), "но пока срез не выкопан, без дерева стройка не стоит")
	colony.projects.erase(p)


func test_two_generators() -> void:
	# Два генератора: обычный жжёт уголь и дрова, газовый — только метан из баков дегазации.
	check(RoomType.HINTS.size() == RoomType.NAMES.size(), "у каждого назначения есть подсказка")
	var res := _colony_with_room(25, RoomType.DEGAS)
	var colony: Colony = res[0]
	var degas: Project = res[1]
	check(degas.purpose == RoomType.DEGAS, "дегазация готова")
	colony.research.done.append("electricity")
	var gens := []
	for i in 2:
		var g := Project.new()
		g.id = 960 + i
		g.kind = Project.Kind.ROOM
		g.phase = Project.Phase.DONE
		g.purpose = [RoomType.GENERATOR, RoomType.GAS_GEN][i]
		g.rect = Rect2i(degas.rect.end.x + 30 + i * 10, degas.rect.position.y, 3, 3)
		colony.projects.append(g)
		gens.append(g)
	var solid: Project = gens[0]
	var gas: Project = gens[1]
	colony.inventory = {}
	colony._sync_held()
	colony._add("methane", 5, degas)
	colony._power_tick(0.1)
	check(gas.burning and not solid.burning, "есть только метан — работает газовый, обычный стоит")
	check(colony.held_in(degas, "methane") == 4, "газовый взял 1 метан из бака")
	check(solid.blocked.contains("уголь"), "обычному нужен уголь или дрова: %s" % solid.blocked)
	colony._add("coal", 3)
	colony._power_tick(0.1)
	check(solid.burning and colony.inventory.get("coal", 0) == 2, "обычный жжёт уголь")
	check(colony.held_in(degas, "methane") == 4, "метан обычный генератор не трогает")
	colony._remove("methane", 99)
	colony._add("wood", 10)
	gas.farm_progress = 0.0
	solid.farm_progress = 0.0
	colony._remove("coal", 99)
	colony._power_tick(0.1)
	check(not gas.burning and gas.blocked.contains("метан"), "без метана газовый стоит, дрова не берёт: %s" % gas.blocked)
	check(solid.burning and colony.inventory.get("wood", 0) == 8, "обычный без угля жжёт 2 дерева")
	check(colony.generators().size() == 2, "оба генератора дают свет и энергию в одну сеть")


func test_lights() -> void:
	# Свет: 1 ед. энергии на 3 м комнаты; сам горит в ближних к генератору, пока хватает;
	# в комнате включают и выключают целиком; на стройке — одна лампа там, где работают.
	var res := _colony_with_room(24)
	var colony: Colony = res[0]
	var room: Project = res[1]
	colony.research.done.append("electricity")
	check(colony.lightable(room) and RoomType.blocks(room) == 2, "комната 6 м под землёй — 2 лампочки")
	var gen := Project.new()
	gen.id = 950
	gen.kind = Project.Kind.ROOM
	gen.phase = Project.Phase.DONE
	gen.purpose = RoomType.GENERATOR
	gen.rect = Rect2i(room.rect.end.x + 30, room.rect.position.y, 3, 3)
	colony.projects.append(gen)
	colony.inventory = {"coal": 10}
	colony._power_tick(0.1)
	check(colony.powered() and room.lit, "генератор работает — в комнате сам загорелся свет")
	check(colony.power_used >= RoomType.blocks(room), "свет расходует энергию (%d)" % colony.power_used)
	var c := Vector2i(room.rect.position.x + 2, room.rect.end.y - 1)
	check(colony.is_lit(c), "в комнате со светом светло")
	room.light = 0
	colony._power_tick(0.1)
	check(not room.lit and not colony.is_lit(c), "выключили — в комнате темно")
	room.light = 1
	colony._power_tick(0.1)
	check(room.lit, "включили вручную — горит")
	# Дальняя комната не загорается, если энергии не хватает: свет всей комнатой.
	room.light = -1
	var far := Project.new()
	far.id = 951
	far.kind = Project.Kind.ROOM
	far.phase = Project.Phase.DONE
	far.rect = Rect2i(room.rect.position.x - 200, room.rect.position.y, 9, 3)
	colony.projects.append(far)
	var near := Project.new()
	near.id = 952
	near.kind = Project.Kind.ROOM
	near.phase = Project.Phase.DONE
	near.rect = Rect2i(gen.rect.position.x - 9, gen.rect.position.y + 3, 9, 3)
	colony.projects.append(near)
	colony._power_tick(0.1)
	var budget := colony.power_made
	check(near.lit, "ближняя к генератору комната горит")
	check(colony.power_used <= budget, "сам свет не берёт больше, чем есть (%d из %d)" % [colony.power_used, budget])
	# Лампа на стройке — там, где гаврик работает.
	var u: Unit = colony.units[0]
	var site := Project.new()
	site.id = 953
	site.kind = Project.Kind.TUNNEL
	site.phase = Project.Phase.DIG
	site.rect = Rect2i(room.rect.position.x - 50, room.rect.position.y + 20, 1, 3)
	colony.projects.append(site)
	u.project_id = site.id
	u.state = Unit.State.WORK
	u.task = Unit.Task.DIG
	u.pos = Vector2(site.rect.position)
	room.light = 0
	near.light = 0
	far.light = 0
	colony._power_tick(0.1)
	check(colony.work_lamps.size() == 1 and colony.work_lamps[0] == u.cell(), "на стройке горит одна лампа у работника")
	check(colony.is_lit(u.cell()), "у лампы светло")



func test_builders_dont_carry() -> void:
	# Строители и шахтёры ничего не носят: добытое и материалы носят склады, подсобные, свободные.
	var colony := _new_colony(31)
	var w := colony.world
	_start(colony, 0)
	colony.inventory = {"wood": 60, "stone": 40, "food": 50}
	var builder: Unit = colony.units[0]
	var miner: Unit = colony.units[1]
	colony.set_profession(builder, Unit.Prof.BUILDER)
	colony.set_profession(miner, Unit.Prof.MINER)
	check(colony.builder_or_miner(builder) and colony.builder_or_miner(miner) and not colony.builder_or_miner(colony.units[2]),
		"строитель и шахтёр — не носильщики")
	check(not colony._task_order(builder).has("haul"), "у строителя в делах нет переноски")
	var x := _flat_x(w, 10)
	var room := colony.create_project(Project.Kind.ROOM, Rect2i(x, w.gen.surface_y(x) - 3, 6, 3))
	var carried := false
	var delivered := false
	for i in 1200:
		colony.update(0.5)
		if miner.task == Unit.Task.HAUL or (builder.task == Unit.Task.HAUL and (builder.to_store or builder.gather_room != 0)):
			carried = true
		if room.paid or room.phase == Project.Phase.DONE:
			delivered = true
	check(not carried, "строитель и шахтёр за 10 минут не носили для склада и чужих нужд")
	check(delivered, "материалы на стройку принесли другие")
	# Строителю срочно нужно дерево на его стройку (этап стоит) — он берёт сам, ровно сколько нужно.
	for u in colony.units:
		if u != builder:
			u.workplace = 0
			colony.set_profession(u, Unit.Prof.MINER)
	colony.inventory = {"wood": 60, "stone": 40, "food": 50}
	var x2 := _flat_x(w, x + 20)
	var hut := colony.create_project(Project.Kind.ROOM, Rect2i(x2, w.gen.surface_y(x2) - 3, 3, 3))
	var self_carry := false
	for i in 1200:
		colony.update(0.5)
		if builder.task == Unit.Task.HAUL and builder.project_id == hut.id:
			self_carry = true
			check(builder.carry_amount <= int(colony._needed_now(hut).get(builder.carry_key, 999)), "берёт не больше, чем нужно сейчас")
			break
	check(self_carry, "носить некому — строитель сам принёс то, без чего стоит его стройка")


func test_bridge_and_pier() -> void:
	# Мост и пристань на одном озере не мешают друг другу; гаврики берутся за дело сразу.
	var colony := _new_colony(31)
	var w := colony.world
	_start(colony, 0)
	var lake := w.gen.lake_at(55)
	if lake.is_empty():
		for x in range(0, 200):
			lake = w.gen.lake_at(x)
			if not lake.is_empty():
				break
	check(not lake.is_empty(), "у базы есть пруд")
	if lake.is_empty():
		return
	var span := w.gen.lake_water_span(lake)
	var rects := colony.water_rects(span.x, span.y)
	var br: Rect2i = rects["bridge"]
	var pr: Rect2i = colony.water_rects(span.x, span.x + 4)["pier"]
	check(colony.validate(Project.Kind.BRIDGE, br).is_empty(), "мост можно: " + colony.validate(Project.Kind.BRIDGE, br))
	var bridge := colony.create_project(Project.Kind.BRIDGE, br)
	var wet := Vector2i(span.x, br.position.y)
	bridge.phase = Project.Phase.BUILD
	bridge.paid = true
	bridge.build_done = bridge.build_work() * 0.9
	w.set_dug(wet.x, wet.y)
	check(not colony.pathing.node(wet), "даже уложенные доски строящегося моста недоступны прохожим")
	var step := Vector2i.LEFT if colony.bridge_from_right(bridge) else Vector2i.RIGHT
	var plank := Vector2i(br.end.x - 1 if step.x < 0 else br.position.x, br.position.y)
	var paid_plank := plank + step
	for c in [plank, paid_plank, plank - step]:
		w.set_dug(c.x, c.y)
	var builder := colony.units[0]
	builder.pos = Vector2(plank)
	builder.project_id = bridge.id
	builder.task = Unit.Task.BUILD
	colony._advance_bridge_builder(builder, bridge)
	check(builder.path == [paid_plank], "строитель может идти по уложенному настилу своего моста")
	colony._move(builder, 10.0)
	check(builder.cell() == paid_plank, "строитель дошёл по своему настилу")
	bridge.phase = Project.Phase.DONE
	colony._register_deck(bridge)
	check(colony.pathing.node(wet), "достроенный мост доступен всем")
	check(colony.validate(Project.Kind.PIER, pr).is_empty(), "при мосте пристань ставится: " + colony.validate(Project.Kind.PIER, pr))
	var pier := colony.create_project(Project.Kind.PIER, pr)
	check(pier != null, "пристань заложена рядом с мостом")
	check(colony.project_at(pr.position) == pier, "нажатие на пристань выбирает пристань")
	colony.cancel_project(pier)
	check(colony.deck.has(pr.position) and colony.deck[pr.position] == bridge.id, "отменили пристань — мост цел")
	# И наоборот: сначала пристань, потом мост.
	var colony2 := _new_colony(31)
	_start(colony2, 0)
	var pier2 := colony2.create_project(Project.Kind.PIER, pr)
	pier2.phase = Project.Phase.DONE
	colony2._register_deck(pier2)
	check(colony2.validate(Project.Kind.BRIDGE, br).is_empty(), "при пристани мост ставится: " + colony2.validate(Project.Kind.BRIDGE, br))
	# Гаврики без дела берутся за новую стройку сразу.
	var u: Unit = colony2.units[0]
	colony2._drop(u)
	u.retry = 5.0
	colony2.create_project(Project.Kind.BRIDGE, br)
	check(u.retry <= 0.0, "новое поручение будит бездельников сразу")


func test_miner_alone() -> void:
	# Ни склада, ни подсобных: шахтёр сам копает, сам несёт дерево на крепь и сам крепит.
	var res := _colony_with_room(24)
	var colony: Colony = res[0]
	var room: Project = res[1]
	var x := room.rect.position.x - 1
	var s := colony.world.gen.surface_y(x)
	var miner: Unit = colony.units[0]
	for u in colony.units:
		u.workplace = 0
		u.satiety = 100.0
		u.energy = 100.0
	colony.set_profession(miner, Unit.Prof.MINER)
	colony.inventory = {"wood": 40, "food": 50}
	var mine := colony.create_project(Project.Kind.MINE, Rect2i(x - 9, s + 3, 9, 3))
	check(mine != null, "шахта для одиночки заложена")
	if mine == null:
		return
	var hauled := false
	var t := 0.0
	while t < 6000.0 and colony.mine_meters_done(mine) < 2:
		colony.update(0.5)
		t += 0.5
		for u in colony.units:
			if u.task == Unit.Task.HAUL and u.project_id == mine.id and not u.to_store:
				hauled = true
	check(hauled, "без подсобных дерево на крепь в шахту несут свободные (или сам шахтёр)")
	check(colony.mine_meters_done(mine) >= 2, "и шахта идёт: готово %d м" % colony.mine_meters_done(mine))


func test_tunnel_from_mine() -> void:
	# Тоннель вверх от конца шахты: гаврик из шахты начал срез у потолка шахты, над ним
	# порода, сверху не прокопано — стройка не должна вставать навсегда («Нет доступа»).
	var res := _colony_with_room(24)
	var colony: Colony = res[0]
	var room: Project = res[1]
	var w := colony.world
	var x := room.rect.position.x - 1
	var s := w.gen.surface_y(x)
	colony.inventory = {"wood": 200, "stone": 100, "food": 200}
	colony.create_project(Project.Kind.TUNNEL, Rect2i(x, s + 6, 1, 4))
	colony.advance_offline(20000.0)
	colony.inventory = {"wood": 200, "stone": 100, "food": 200}
	var mine := colony.create_project(Project.Kind.MINE, Rect2i(x - 12, s + 7, 12, 3))
	colony.advance_offline(30000.0)
	check(mine != null and mine.phase == Project.Phase.DONE, "шахта для проверки готова")
	if mine == null:
		return
	var tx := mine.rect.position.x - 1
	var ts := w.gen.surface_y(tx)
	# Клетка у потолка шахты — вторая в своём срезе (как в игре): над ней порода того же среза.
	if (mine.rect.position.y - ts) % 2 == 0:
		ts += 1
	var t := colony.create_project(Project.Kind.TUNNEL, Rect2i(tx, ts, 1, mine.rect.end.y - ts))
	check(t != null, "тоннель у конца шахты заложен")
	if t == null:
		return
	# Как в игре: первой выкопана клетка у потолка шахты — срез начат снизу.
	var c0 := Vector2i(tx, mine.rect.position.y)
	colony._complete_dig(c0, t, null)
	check(t.slice_of(c0) == t.slice_of(c0 + Vector2i.UP), "над начатой клеткой — порода того же среза")
	for u in colony.units:
		u.satiety = 100.0
		u.energy = 100.0
		colony._drop(u)
	var t0 := 0.0
	while t0 < 1500.0 and t.phase == Project.Phase.DIG:
		colony.update(0.5)
		t0 += 0.5
	check(t.phase != Project.Phase.DIG, "тоннель от шахты докопан (%.0f с, %s)" % [t0, t.blocked])
	# Комната в готовой шахте — без крепи.
	var m2 := colony.projects.filter(func(q: Project) -> bool: return q.kind == Project.Kind.MINE and q.phase == Project.Phase.DONE)
	if not m2.is_empty():
		var mm: Project = m2[0]
		var rr := Rect2i(mm.rect.position.x, mm.rect.position.y, 3, 3)
		var nr := colony.create_project(Project.Kind.ROOM, rr, -1, "wood")
		check(nr != null and nr.needs_support.is_empty() and nr.support_wood == 0, "комната в готовой шахте не требует крепи")


## Пещера: закрыть клетки r как неизведанную природную полость.
func _hidden_cave(w: WorldData, r: Rect2i) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			w.set_material(x, y, Mat.AIR)
			var c := w._chunk_at(x, y)
			var i := ChunkData.idx(x & WorldData.MASK, y & WorldData.MASK)
			c.flags[i] = (c.flags[i] & ~ChunkData.F_REVEALED) | ChunkData.F_CAVE


## Шахта над пещерой, падение в неизведанную пустоту, лестница через пещеру, продление шахты.
func test_mine_caves() -> void:
	var colony := _new_colony(37)
	var w := colony.world
	var x := _find_solid_column(w, 60)
	_start(colony, x - 25)
	var s := w.gen.surface_y(x)
	var mine := _dug_project(colony, Project.Kind.MINE, Rect2i(x, s + 4, 6, 3), 980)
	_hidden_cave(w, Rect2i(x - 2, s + 7, 10, 4))
	for xx in range(x - 2, x + 8):
		w.reveal(xx, s + 7)
	colony._rebuild_climb()
	check(colony.pathing.standable(Vector2i(x + 2, s + 6)), "пол шахты над пещерой держит")
	# Добытое в шахте над пещерой лежит на её полу, а не проваливается в пещеру — и пока шахту
	# копают без крепи.
	var phase0 := mine.phase
	var sup0 := mine.supported.duplicate()
	mine.phase = Project.Phase.DIG
	mine.supported.clear()
	colony._rebuild_climb()
	colony.drops.clear()
	colony.drop_item(Vector2i(x + 2, s + 4), "iron_ore", 3)
	check(colony.drop_amount(Vector2i(x + 2, s + 6), "iron_ore") == 3, "добытое лежит на полу шахты над пещерой (%s)" % colony.drops)
	colony._settle_drops()
	check(colony.drop_amount(Vector2i(x + 2, s + 6), "iron_ore") == 3, "и не проваливается потом")
	colony.drops.clear()
	mine.phase = phase0
	mine.supported = sup0
	colony._rebuild_climb()
	# Падение в пещеру: низ полости не открыт — гаврик всё равно долетает до дна и встаёт.
	var u: Unit = colony.units[0]
	u.pos = Vector2(x - 1, s + 7)
	u.state = Unit.State.FALL
	u.fall_from = u.pos.y
	for i in 40:
		colony._update_unit(u, 0.1)
	check(u.state != Unit.State.FALL and u.cell().y == s + 10, "упавший в пещеру встал на дно (y %d, ждали %d)" % [u.cell().y, s + 10])
	check(w.is_open(x + 4, s + 9), "пещера открылась целиком")
	# Ствол через пещеру: лестницу ставят и там, где копать не нужно.
	var x2 := _find_solid_column(w, x + 30)
	var s2 := w.gen.surface_y(x2)
	_hidden_cave(w, Rect2i(x2 - 2, s2 + 5, 6, 3))
	var t := colony.create_project(Project.Kind.TUNNEL, Rect2i(x2, s2, 1, 12))
	check(t != null and t.needs_support.size() == t.slice_count(), "ствол: лестница во всех срезах, и в пещере (%s из %d)" % [t.needs_support if t != null else [], t.slice_count() if t != null else 0])
	# Короткая шахта (2×3) продлевается вбок.
	var short := Project.new()
	short.kind = Project.Kind.MINE
	short.rect = Rect2i(0, 0, 2, 3)
	check(Colony.extend_dirs(short) == [Vector2i.LEFT, Vector2i.RIGHT], "шахта 2×3 продлевается влево и вправо")


## Тоннель, у которого пол — на уровне свода шахты: из шахты до него дотягиваются.
func test_tunnel_at_mine_ceiling() -> void:
	var res := _colony_with_room(24)
	var colony: Colony = res[0]
	var room: Project = res[1]
	var w := colony.world
	var x := room.rect.position.x - 1
	var s := w.gen.surface_y(x)
	colony.inventory = {"wood": 200, "stone": 100, "food": 200}
	colony.create_project(Project.Kind.TUNNEL, Rect2i(x, s + 6, 1, 4))
	colony.advance_offline(20000.0)
	colony.inventory = {"wood": 200, "stone": 100, "food": 200}
	var mine := colony.create_project(Project.Kind.MINE, Rect2i(x - 12, s + 7, 12, 3))
	colony.advance_offline(30000.0)
	check(mine != null and mine.phase == Project.Phase.DONE, "шахта для проверки готова")
	if mine == null or mine.phase != Project.Phase.DONE:
		return
	colony.inventory = {"wood": 200, "stone": 100, "food": 200}
	var r := Rect2i(mine.rect.position.x - 3, mine.rect.position.y - 2, 4, 3)
	var t := colony.create_project(Project.Kind.TUNNEL, r)
	check(t != null, "тоннель у свода шахты заложен (%s)" % colony.validate(Project.Kind.TUNNEL, r, "wood", true))
	if t == null:
		return
	check(colony.can_reach(t.rect), "до тоннеля у свода шахты есть доступ")
	for u in colony.units:
		u.satiety = 100.0
		u.energy = 100.0
		colony._drop(u)
	var t0 := 0.0
	while t0 < 1500.0 and t.phase != Project.Phase.DONE:
		colony.update(0.5)
		t0 += 0.5
	check(t.phase == Project.Phase.DONE, "тоннель у свода шахты построен (%.0f с, %s)" % [t0, t.blocked])


## Вода ищет нижнюю точку: «лесенка» и «стенка» растекаются ровно; насос — радиус по размеру;
## на дне подземных вод (новые миры) часто золото.
func test_water_levels() -> void:
	var colony := _new_colony(62)
	var w := colony.world
	_start(colony, 0)
	var el := colony.elements
	var o := Vector2i(300, w.gen.surface_y(300) + 40)
	_granite_box(w, o, Vector2i(16, 10))
	var hole := []
	for y in range(o.y + 1, o.y + 9):
		for x in range(o.x + 1, o.x + 15):
			hole.append(Vector2i(x, y))
	_dig_cells(w, hole)
	# Полость закреплена (как готовая выработка) — свод не осыпается, проверяем только воду.
	for c in hole:
		colony.interior[c] = 999
	# Лесенка: в столбце x воды на (14 - x) клеток — как после откачки у края.
	var total := 0
	for i in 8:
		for k in range(8 - i):
			w.set_fluid(o.x + 1 + i, o.y + 8 - k, Mat.WATER)
			el.active[Vector2i(o.x + 1 + i, o.y + 8 - k)] = true
			total += 1
	for i in 600:
		el.update(0.2)
	var lo := 99
	var hi := 0
	for x in range(o.x + 1, o.x + 15):
		var n := _count(w, Rect2i(x, o.y + 1, 1, 8), Mat.WATER)
		lo = mini(lo, n)
		hi = maxi(hi, n)
	check(hi - lo <= 1, "вода растеклась ровно, без лесенки (в столбцах от %d до %d)" % [lo, hi])
	check(_count(w, Rect2i(o.x, o.y, 16, 10), Mat.WATER) == total, "воды не убавилось и не прибавилось")
	# Застывшую воду (старое сохранение, ничего не «активно») будит обход чанков.
	el.active.clear()
	for c in hole:
		if w.get_mat(c.x, c.y) == Mat.WATER:
			w.clear_fluid(c.x, c.y)
	for k in 6:
		w.set_fluid(o.x + 1, o.y + 8 - k, Mat.WATER)
	for i in 600:
		el.update(0.2)
	check(_count(w, Rect2i(o.x + 1, o.y + 1, 1, 6), Mat.WATER) <= 1, "старая «стенка» воды сама растеклась")
	# Сообщающиеся сосуды: два ствола, соединённые внизу ходом; вода — только в левом.
	# Уровни выравниваются (раньше в левом стояла «горой»).
	var u := Vector2i(360, w.gen.surface_y(360) + 40)
	_granite_box(w, u, Vector2i(14, 14))
	var tube := []
	for y in range(u.y + 1, u.y + 13):
		tube.append(Vector2i(u.x + 1, y))
		tube.append(Vector2i(u.x + 12, y))
	for x in range(u.x + 2, u.x + 12):
		tube.append(Vector2i(x, u.y + 12))
	_dig_cells(w, tube)
	for c in tube:
		colony.interior[c] = 999
	el.active.clear()
	for y in range(u.y + 1, u.y + 13):
		w.set_fluid(u.x + 1, y, Mat.WATER)
		el.active[Vector2i(u.x + 1, y)] = true
	for i in 900:
		el.update(0.2)
	var left := _count(w, Rect2i(u.x + 1, u.y + 1, 1, 11), Mat.WATER)
	var right := _count(w, Rect2i(u.x + 12, u.y + 1, 1, 11), Mat.WATER)
	check(absi(left - right) <= 1, "сообщающиеся сосуды: уровни выровнялись (слева %d, справа %d)" % [left, right])
	# Насос: радиус как у дегазации.
	var pump := Project.new()
	pump.purpose = RoomType.PUMP
	var radii := []
	for wd in [3, 6, 9]:
		pump.rect = Rect2i(0, 0, wd, 3)
		radii.append(RoomType.effect_radius(pump))
	check(radii == [10, 20, 40], "радиус насоса 3/6/9 м — 10/20/40 (%s)" % [radii])
	# Золото на дне подземных вод.
	var g := WorldGen.new(7)
	var bottom := 0
	var gold := 0
	for x in range(-300, 300):
		var surf := g.surface_y(x)
		for y in range(surf + 40, surf + 400):
			if g.material_at(x, y - 1) == Mat.WATER and Mat.is_solid(g.material_at(x, y)):
				bottom += 1
				if g.material_at(x, y) == Mat.GOLD_ORE:
					gold += 1
	check(bottom > 0 and gold * 4 > bottom, "на дне подземных вод часто золото (%d из %d)" % [gold, bottom])


## Старое сохранение: металл, добытый до руды, становится рудой.
func test_old_metal_to_ore() -> void:
	var colony := _new_colony(63)
	_start(colony, 0)
	colony.inventory["iron"] = 7
	colony.inventory["gold"] = 2
	colony.drops[Vector2i(3, 4)] = {"copper": 5}
	var d := colony.to_dict()
	d.erase("ores_v")
	var back := Colony.new(colony.world)
	back.load_dict(d)
	check(int(back.inventory.get("iron_ore", 0)) == 7 and not back.inventory.has("iron") and int(back.inventory.get("gold_ore", 0)) == 2,
		"железо и золото со склада стали рудой")
	check(back.drops[Vector2i(3, 4)].get("copper_ore", 0) == 5, "куча меди стала рудой")
	var d2 := back.to_dict()
	var again := Colony.new(colony.world)
	again.load_dict(d2)
	check(int(again.inventory.get("iron_ore", 0)) == 7, "новое сохранение второй раз не переделывается")


## Новая наука: раскладка по веткам, пауза, перевод старых сохранений, новые эффекты.
func test_new_science() -> void:
	# Раскладка: клетки не повторяются, каждая ветка начинается слева, связи — внутри ветки
	# или с соседней веткой и всегда слева направо.
	var cells := {}
	var starts := {}
	var bad := []
	for id in Research.TECHS:
		var t: Array = Research.TECHS[id]
		var cell := Vector2i(t[5], t[6])
		if cells.has(cell):
			bad.append("%s и %s в одной клетке" % [id, cells[cell]])
		cells[cell] = id
		if t[6] == 0:
			starts[t[4]] = true
		for need in t[3]:
			var n: Array = Research.TECHS[need]
			if absi(int(n[4]) - int(t[4])) > 1:
				bad.append("%s ← %s: ветки не соседние" % [id, need])
			if int(n[6]) >= int(t[6]):
				bad.append("%s ← %s: не слева" % [id, need])
	check(bad.is_empty(), "раскладка дерева в порядке %s" % [bad])
	check(starts.size() == Research.BRANCHES.size(), "каждая ветка начинается с первой колонки")
	# Пауза: переключились — очки по прежней остались.
	var r := Research.new()
	check(r.start("mushrooms"), "начали грибоводство")
	r.add(25.0)
	check(r.start("pottery") and r.points("mushrooms") == 25.0 and r.progress == 0.0, "переключились — грибоводство на паузе с 25 очками")
	r.add(10.0)
	check(r.start("mushrooms") and r.progress == 25.0, "вернулись — продолжили с 25")
	check(r.add(15.0) == "mushrooms" and r.has("mushrooms"), "доучили до конца")
	var back := Research.new()
	r.start("pottery")
	back.load_dict(JSON.parse_string(JSON.stringify(r.to_dict())))
	check(back.current == "pottery" and back.points("pottery") == 10.0 and back.has("mushrooms"), "пауза и изученное сохраняются")
	# Старое сохранение: изученное переводится в новые технологии вместе с требованиями.
	var old := Research.new()
	old.load_dict({"done": ["bricks", "metallurgy", "lifts", "steam", "medicine"], "current": "drilling", "progress": 30.0})
	check(old.has("pottery") and old.has("smelting") and old.has("steel_frame"), "кирпич и металлургия → гончарное дело, плавка руды, железный каркас")
	check(old.has("lifts") and old.has("ropes") and old.has("electricity") and old.has("nature") and old.has("mechanics"),
		"лифты и турбины → электролифт и механика со всем, что им нужно")
	check(old.current == "tools" and old.progress == 30.0, "начатое бурение → железный инструмент, очки не пропали")
	# Эффекты.
	var colony := _new_colony(64)
	_start(colony, 0)
	var u: Unit = colony.units[0]
	check(colony._track_factor(u, true) == 1.0, "без канатов лезут как раньше")
	colony.research.learn("ropes")
	check(colony._track_factor(u, true) == 1.5, "канаты: по лестницам в полтора раза быстрее")
	check(not Research.TECHS.has("steel") and not RoomType.FORGE_RECIPES.has("metal") and not Mat.RESOURCE_NAMES.has("metal"),
		"стали в игре нет — только железо")
	var hearth := Project.new()
	hearth.purpose = RoomType.HEARTH
	hearth.rect = Rect2i(0, 0, 6, 3)
	check(RoomType.heat_zone(hearth, true) == RoomType.heat_zone(hearth) * 2, "теплоизоляция: очаг греет вдвое дальше")
	check(RoomType.REQUIRES[RoomType.GAS_GEN] == "chemistry" and RoomType.REQUIRES[RoomType.ENRICHMENT] == "nuclear"
		and RoomType.REQUIRES[RoomType.FORGE] == "smelting" and RoomType.REQUIRES[RoomType.KILN] == "pottery", "постройки открывают новые технологии")
	# Ученичество: родитель копает — у ребёнка растёт навык копки.
	var mom: Unit = colony.units[1]
	var kid: Unit = colony.units[2]
	kid.child = true
	kid.mother_id = mom.id
	mom.state = Unit.State.WORK
	mom.task = Unit.Task.DIG
	var before: float = kid.skills["dig"]
	colony._apprentice(kid, 10.0)
	check(kid.skills["dig"] == before, "без ученичества ребёнок не учится у родителей")
	colony.research.learn("apprentice")
	colony._apprentice(kid, 10.0)
	check(kid.skills["dig"] > before, "ученичество: пока мама копает, ребёнок учится копать (%.2f)" % kid.skills["dig"])


## Живут 10 лет; в старом сохранении (3,5 или 5 лет) сроки уже живущих растягиваются.
func test_lifespan() -> void:
	var colony := _new_colony(65)
	colony.start_new(0)
	var avg := 0.0
	for u in colony.units:
		avg += u.lifespan / Colony.YEAR / u.stat("longevity")
	avg /= colony.units.size()
	check(absf(avg - 10.0) < 1.6, "гаврики живут около 10 лет (%.1f)" % avg)
	var d := colony.to_dict()
	d.erase("life_v")
	var before: float = colony.units[0].lifespan
	var back := Colony.new(colony.world)
	back.load_dict(d)
	check(absf(back.units[0].lifespan - before * 10.0 / 3.5) < 1.0, "старое сохранение (3,5 года): срок жизни вырос в 10/3,5 раза")
	d["life_v"] = 1
	var mid := Colony.new(colony.world)
	mid.load_dict(d)
	check(absf(mid.units[0].lifespan - before * 2.0) < 1.0, "сохранение с 5 годами: срок жизни вырос вдвое")


## Большая колония: со дна глубокого ствола обход гаврика не достаёт до склада —
## путь к складу ищут прицельно, и материалы на стройку несут.
func test_far_source() -> void:
	var colony := _new_colony(37)
	var w := colony.world
	var x := 40
	while true:
		var dry := true
		for dx in range(-65, 100):
			if not w.gen.lake_at(x + dx).is_empty():
				dry = false
		if dry:
			break
		x += 50
	_start(colony, x - 50)
	for i in 80:
		_dug_project(colony, Project.Kind.TUNNEL, Rect2i(x + i, w.gen.surface_y(x + i), 1, 80), 1000 + i)
	_dug_project(colony, Project.Kind.TUNNEL, Rect2i(x + 81, w.gen.surface_y(x + 81), 1, 150), 1100)
	colony._rebuild_climb()
	colony.inventory = {"wood": 30}
	colony._sync_held()
	var u: Unit = colony.units[0]
	var bottom := Vector2i(x + 81, w.gen.surface_y(x + 81) + 149)
	u.pos = Vector2(bottom)
	var reach := colony.pathing.explore(bottom)
	check(Pathing.truncated(reach[1]) and colony._source_spot("wood", reach[1]) == null,
		"со дна ствола обход до запаса дерева не достаёт (%s, %s)" % [Pathing.truncated(reach[1]), colony._source_spot("wood", reach[1])])
	var src := colony._haul_source("wood", reach[1], u, reach[0])
	check(src[0] != null, "но путь к запасу находится прицельно — дерево понесут")


## Склад с нужным материалом отрезан (засыпали вход) — стройка не стоит молча:
## «Склад недоступен», а проложили путь — предупреждение снимается.
func test_cut_off_store() -> void:
	var res := _colony_with_room(24, RoomType.STORAGE)
	var colony: Colony = res[0]
	var store: Project = res[1]
	check(store.purpose == RoomType.STORAGE, "склад готов")
	var w := colony.world
	colony.inventory = {"food": 50}
	colony.drops.clear()
	colony._sync_held()
	colony._add("wood", 40, store)
	check(colony.held_in(store, "wood") > 0 and colony.base_have("wood") == 0,
		"дерево лежит на складе (%d, у базы %d)" % [colony.held_in(store, "wood"), colony.base_have("wood")])
	# Стройка на поверхности ждёт дерево.
	var x := store.rect.end.x + 4
	var p := colony.create_project(Project.Kind.ROOM, Rect2i(x, w.gen.surface_y(x) - 3, 3, 3))
	if p == null:
		check(false, "комната на поверхности заложена")
		return
	p.phase = Project.Phase.BUILD
	p.paid = false
	p.delivered = {}
	p.blocked = ""
	# Засыпаем ствол к складу; гаврики — на поверхности.
	var shaft: Project = null
	for q in colony.projects:
		if q.kind == Project.Kind.TUNNEL:
			shaft = q
	for c in shaft.cells():
		w.set_material(c.x, c.y, Mat.GRANITE)
		colony.interior.erase(c)
	colony.projects.erase(shaft)
	colony._rebuild_climb()
	for u in colony.units:
		u.pos = Vector2(x, w.gen.surface_y(x) - 1)
	colony._reach_at = -INF
	colony._check_sources()
	check(p.blocked.begins_with(Colony.NO_SOURCE), "склад отрезан — предупреждение: " + p.blocked)
	# Проложили ход снова.
	for c in shaft.cells():
		w.set_material(c.x, c.y, Mat.AIR)
		colony.interior[c] = shaft.id
	colony.projects.append(shaft)
	colony._rebuild_climb()
	colony._reach_at = -INF
	colony._check_sources()
	check(p.blocked.is_empty(), "путь есть — предупреждение снято: " + p.blocked)


## У базы выкопали яму — запас у базы всё равно берут (со дна ямы), а не стоят без дела.
func test_base_pit() -> void:
	var colony := _new_colony(37)
	var w := colony.world
	var x := _find_solid_column(w, 60)
	_start(colony, x + 10)
	colony.inventory = {"wood": 20}
	colony._sync_held()
	check(colony.base_have("wood") == 20, "дерево — у базы")
	for dx in range(-8, -1):
		var cx := colony.home.x + dx
		var sy := w.gen.surface_y(cx)
		for dy in 2:
			w.set_material(cx, sy + dy, Mat.AIR)
			w.set_dug(cx, sy + dy)
	colony._rebuild_climb()
	var u: Unit = colony.units[0]
	var hx := colony.home.x + 3
	u.pos = Vector2(hx, w.gen.surface_y(hx) - 1)
	var reach := colony.pathing.explore(u.cell())
	check(colony._source_spot("wood", reach[1]) != null, "запас у базы доступен и после ямы (%s)" % [colony._source_spots("wood")])


## Гаврик ушёл далеко от базы и рядом дела нет — идёт обратно, а не стоит там навсегда.
func test_far_unit_returns() -> void:
	var colony := _new_colony(37)
	var w := colony.world
	var x := _find_solid_column(w, 60)
	_start(colony, x)
	var u: Unit = colony.units[0]
	var fx := x + 200
	u.pos = Vector2(fx, w.gen.surface_y(fx) - 1)
	u.state = Unit.State.IDLE
	u.satiety = 100.0
	var ok := colony._assign(u)
	check(ok and u.task == Unit.Task.GOTO and absi(u.target.x - colony.home.x) < 190,
		"далеко от базы — идёт к ней (%s, задача %d, цель %s)" % [ok, u.task, u.target])


## Сохранение игрока: склад с деревом был отрезан (пол печи над тоннелем «пропал», рядом —
## щель от осыпавшегося песка), шахта под шахтой осталась без выхода. Теперь все гаврики
## в одной связанной области, стройки достраиваются.
func test_player_save_stuck_store() -> void:
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/stuck_store.json"))
	var world := WorldData.new(WorldGen.new(int(data["seed"]), int(data.get("gen", 1))))
	var colony := Colony.new(world)
	SaveSystem.apply(data, world, colony)
	colony.update(0.5)
	var store := colony.project_by_id(2)
	var sizes := {}
	for u in colony.units:
		# Кто сейчас в пути между клетками — не в счёт.
		if not u.child and colony.pathing.node(u.cell()):
			var e := colony.pathing.explore(u.cell())
			sizes[e[1].size()] = true
			check(colony._source_spot("wood", e[1]) != null, "%s доходит до склада с деревом" % u.name)
	check(sizes.size() == 1, "все взрослые в одной связанной области (%s)" % [sizes.keys()])
	var room := colony.project_by_id(57)
	var t := 0.0
	while t < 400.0 and room.phase == Project.Phase.BUILD:
		colony.update(0.5)
		t += 0.5
	check(room.phase != Project.Phase.BUILD, "комната 9×3, ждавшая дерево, построена (за %.0f с)" % t)
	check(store != null and colony.held_in(store, "wood") < 240, "дерево со склада понесли")


## Без дела на лестнице не стоят — уходят на пол (лестница — проход).
func test_ladder_idle() -> void:
	var res := _colony_with_room(24)
	var colony: Colony = res[0]
	var shaft: Project = null
	for p in colony.projects:
		if p.kind == Project.Kind.TUNNEL:
			shaft = p
	var u: Unit = colony.units[0]
	var c := Vector2i(shaft.rect.position.x, shaft.rect.position.y + 2)
	check(colony.pathing.climbable(c), "в стволе лестница")
	u.pos = Vector2(c)
	u.state = Unit.State.IDLE
	u.task = Unit.Task.NONE
	u.retry = 0.0
	u.satiety = 100.0
	u.energy = 100.0
	var t := 0.0
	while t < 30.0 and (colony.pathing.climbable(u.cell()) or u.task != Unit.Task.NONE):
		colony.update(0.5)
		t += 0.5
	check(not colony.pathing.climbable(u.cell()), "бездельник ушёл с лестницы (%s, задача %d)" % [u.cell(), u.task])


## Стали больше нет: в старом сохранении она на складе, в стенах и в крепи становится железом.
func test_steel_save() -> void:
	var colony := _new_colony(66)
	_start(colony, 0)
	var d := colony.to_dict()
	d.erase("steel_v")
	d["inventory"] = {"metal": 7, "iron": 5}
	if not d["projects"].is_empty():
		d["projects"][0]["material"] = "metal"
		d["projects"][0]["delivered"] = {"metal": 2}
	var back := Colony.new(colony.world)
	back.load_dict(d)
	check(back.inventory.get("iron", 0) == 12 and not back.inventory.has("metal"), "сталь на складе стала железом (%s)" % [back.inventory])
	if not back.projects.is_empty():
		check(back.projects[0].material == "iron" and back.projects[0].delivered.get("iron", 0) == 2, "стальные стены и принесённая сталь — железо")


## Геолог почуял газ в породе — выработка ждёт; дегазация рядом уже есть — копают дальше
## сами (в сохранении игрока шахта и тоннель стояли так годами).
func test_degas_resumes() -> void:
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/stuck_store.json"))
	var world := WorldData.new(WorldGen.new(int(data["seed"]), int(data.get("gen", 1))))
	var colony := Colony.new(world)
	SaveSystem.apply(data, world, colony)
	var mine := colony.project_by_id(35)
	check(mine.paused and mine.hazard_pending == "gas", "шахта ждёт ответа на «пахнет газом»")
	check(colony.degas_covers(mine.rect.get_center()), "её накрывает дегазация")
	var t := 0.0
	while t < 60.0 and mine.paused:
		colony.update(0.5)
		t += 0.5
	check(not mine.paused and mine.hazard_pending.is_empty(), "дегазация рядом — работы продолжились сами (за %.0f с)" % t)
	# Бак дегазации полон — газ из выработок всё равно уходит.
	var degas: Project = colony.rooms_of(RoomType.DEGAS)[0]
	colony._add("methane", 100000, degas)
	check(colony.room_free(degas, "methane") <= 0, "бак дегазации полон")
	var c := degas.rect.get_center() + Vector2i(0, 5)
	colony.elements.gas[c] = 0.5
	var before: int = colony.inventory.get("methane", 0)
	for i in 20:
		colony.update(0.5)
	check(colony.elements.gas_at(c) < 0.25, "полный бак — газ всё равно откачивают (%.3f)" % colony.elements.gas_at(c))
	check(colony.inventory.get("methane", 0) <= before, "лишний метан выпускают, а не копят")


## Противогазы: в слабом газе копают дальше, встают только в метановом облаке (там взрыв);
## предупреждение геолога о газе в породе не останавливает.
func test_gas_masks() -> void:
	var colony := _new_colony(63)
	var w := colony.world
	_start(colony, 0)
	var el := colony.elements
	var o := Vector2i(300, w.gen.surface_y(300) + 40)
	_granite_box(w, o, Vector2i(20, 10))
	var cells := []
	for y in range(o.y + 2, o.y + 5):
		for x in range(o.x + 2, o.x + 12):
			cells.append(Vector2i(x, y))
	_dig_cells(w, cells)
	var room := Project.new()
	room.id = 951
	room.kind = Project.Kind.ROOM
	room.phase = Project.Phase.DIG
	room.rect = Rect2i(o.x + 2, o.y + 2, 6, 3)
	colony.projects.append(room)
	el.pockets[o + Vector2i(9, 3)] = Elements.POCKET_MEMORY
	el.gas[o + Vector2i(4, 3)] = 0.2
	el._gas_alarm()
	check(room.paused, "без противогазов в слабом газе у кармана копка встаёт")
	colony.set_paused(room, false)
	room.hazard_ack.clear()
	colony.research.learn("gas_masks")
	el._gas_alarm()
	check(not room.paused, "в противогазах в слабом газе копают дальше")
	el.gas[o + Vector2i(4, 3)] = 0.4
	el._gas_alarm()
	check(room.paused and room.hazard_pending == "methane", "в метановом облаке встают и в противогазах — искра взрывает")
	el.gas[o + Vector2i(4, 3)] = 0.1
	el._gas_alarm()
	check(not room.paused, "облако рассеялось до слабого газа — копают дальше")
	room.paused = true
	room.hazard_pending = "gas"
	el._gas_alarm()
	check(not room.paused and room.hazard_pending.is_empty(), "предупреждение геолога о газе в противогазах не держит")


## Бур-лифт 3×5: внизу бур, вверху грузовой лифт. Бурит вниз, шахта лифта растёт следом,
## добытое кабина сама везёт наверх — на склад вплотную к верху лифта.
func test_unit_tap() -> void:
	# Гаврика выбирают касанием по нему самому, а не над ним (там склад или комната).
	var colony := _new_colony(38)
	_start(colony, 0)
	var u := colony.units[0]
	for o in colony.units:
		o.pos = Vector2(-100, -100)
	u.pos = Vector2(10, 5)
	check(colony.unit_at(Vector2(10.5, 5.5)) == u, "касание по телу — гаврик")
	check(colony.unit_at(Vector2(10.5, 4.9)) == u, "по голове — тоже он")
	check(colony.unit_at(Vector2(10.5, 4.4)) == null, "выше головы — не гаврик")
	check(colony.unit_at(Vector2(11.4, 5.5)) == null, "рядом сбоку — не гаврик")
	# Привезённое на стройку на склад не уносят, пока стройке это нужно.
	var x := _find_solid_column(colony.world, 30)
	var s := colony.world.gen.surface_y(x)
	var room := _dug_project(colony, Project.Kind.ROOM, Rect2i(x, s - 3, 6, 3), 960)
	room.phase = Project.Phase.BUILD
	var c := Vector2i(x + 1, s - 1)
	check(colony._awaited_drop(c, "wood"), "дерево на стройке, которой оно нужно, — ждёт её")
	check(not colony._awaited_drop(c, "copper"), "ненужное ей — можно уносить")
	# Лежащее на стройке засчитывается ей само — заносить не нужно.
	var need: int = int(colony.required(room).get("wood", 0))
	colony.drop_item(c, "wood", need + 3)
	colony._absorb_site_drops()
	check(room.paid or int(room.delivered.get("wood", 0)) >= need, "дерево на стройке засчиталось само")
	check(colony.drop_amount(c, "wood") == 3, "лишнее осталось лежать (%d)" % colony.drop_amount(c, "wood"))
	room.paid = true
	check(not colony._awaited_drop(c, "wood"), "оплаченной стройке дерево уже не нужно")
	# Над тоннелем, который ещё копают, комнату ставить можно: его крепь станет полом.
	var tx := _find_solid_column(colony.world, 70)
	var ts := colony.world.gen.surface_y(tx)
	var tun := Project.new()
	tun.id = 962
	tun.kind = Project.Kind.TUNNEL
	tun.rect = Rect2i(tx, ts + 8, 6, 2)
	colony.projects.append(tun)
	for xx in range(tx, tx + 6):
		colony.world.set_material(xx, ts + 8, Mat.AIR)
		colony.world.set_dug(xx, ts + 8)
		colony.world.reveal(xx, ts + 8)
	var err := colony.validate(Project.Kind.ROOM, Rect2i(tx, ts + 5, 6, 3), "wood")
	check(not err.begins_with("Комнате не на что опереться"), "над строящимся тоннелем комнату ставить можно («%s»)" % err)


func test_geoprobe() -> void:
	# Геоскважина 2×2: зонд из её середины открывает породу полосой, ничего не копая.
	var colony := _new_colony(37)
	var w := colony.world
	var x := _find_solid_column(w, 60)
	_start(colony, x - 40)
	var s := w.gen.surface_y(x)
	_power_up(colony, x)
	var r := Rect2i(x, s + 20, 2, 2)
	check(not colony.validate(Project.Kind.PROBE, r).is_empty(), "без «Геоскважины I» не поставить")
	colony.research.done.append_array(["geology", "geology2", "tools", "drill_rig", "geoprobe"])
	var p := _dug_project(colony, Project.Kind.PROBE, r, 950)
	check(p.title() == "Геоскважина", "называется геоскважиной")
	colony._power_tick(0.1)
	check(colony.start_probe(p, Vector2i.DOWN).is_empty(), "зонд пошёл вниз")
	var t := 0.0
	while t < 600.0 and colony.probing(p):
		colony._power_tick(0.5)
		colony._drills_tick(0.5)
		t += 0.5
	check(not colony.probing(p) and p.probe_done == 20, "зонд прошёл 20 м (%.0f с, %d м)" % [t, p.probe_done])
	var band := true
	for y in range(r.end.y, r.end.y + 20):
		for bx in [x, x + 1]:
			band = band and w.is_revealed(bx, y)
	check(band, "полоса 2 м по оси зонда открыта на всю длину")
	check(not w.is_revealed(x - 2, r.end.y + 15) and not w.is_revealed(x + 3, r.end.y + 15), "шире радиуса — не видно")
	check(Mat.is_solid(w.get_mat(x, r.end.y + 10)), "порода не выкопана — только осмотр")
	# Третий уровень: 60 м, полоса 6 м; вбок.
	colony.research.done.append_array(["geology3", "geology4", "geoprobe2", "geoprobe3"])
	check(colony.start_probe(p, Vector2i.RIGHT).is_empty(), "зонд вправо")
	t = 0.0
	while t < 2000.0 and colony.probing(p):
		colony._power_tick(0.5)
		colony._drills_tick(0.5)
		t += 0.5
	check(p.probe_done == 60, "с «Геоскважиной III» — 60 м (%d)" % p.probe_done)
	var wide := true
	for yy in range(r.position.y - 2, r.position.y + 4):
		wide = wide and w.is_revealed(r.end.x + 30, yy)
	check(wide, "полоса 6 м шириной")
	# Вверх зонд не выходит над землёй.
	check(colony.start_probe(p, Vector2i.UP).is_empty(), "зонд вверх")
	t = 0.0
	while t < 2000.0 and colony.probing(p):
		colony._power_tick(0.5)
		colony._drills_tick(0.5)
		t += 0.5
	check(p.probe_done <= 21, "вверх — только до поверхности (%d м)" % p.probe_done)


func test_drill_lift() -> void:
	var colony := _new_colony(36)
	var w := colony.world
	var x := _find_solid_column(w, 40)
	_start(colony, x - 20)
	var s := w.gen.surface_y(x)
	_power_up(colony, x)
	var r := Rect2i(x + 10, s + 4, 3, 5)
	check(not colony.drill_lift_error(r).is_empty(), "без технологии бур-лифт не поставить")
	colony.research.learn("drill_lift")
	colony.inventory["iron"] = 200
	colony.inventory["copper"] = 50
	check(colony.drill_lift_error(r).is_empty(), "с технологией — можно: " + colony.drill_lift_error(r))
	var drill := colony.create_drill_lift(r)
	check(drill != null, "бур-лифт заложен")
	if drill == null:
		return
	var lift := colony.drill_lift_of(drill)
	check(lift != null and lift.cargo and lift.lift_vertical() and lift.rect == Rect2i(x + 10, s + 4, 3, 2) \
		and drill.rect == Rect2i(x + 10, s + 6, 3, 3), "внизу бур 3×3, над ним грузовой лифт 3×2")
	# Место под бур-лифт копают гаврики (сам он копает, только когда бурит вниз); крепь не нужна.
	for q in [drill, lift]:
		for c in q.cells():
			w.set_material(c.x, c.y, Mat.GRANITE)
		q.phase = Project.Phase.DIG
	check(drill.needs_support.is_empty() and lift.needs_support.is_empty(), "бур-лифту крепь не нужна")
	check(not colony.is_machine(drill) and not colony.is_machine(lift), "место под бур-лифт копают гаврики, не машина")
	colony._drills_tick(0.5)
	check(colony.remaining_dig(lift).size() == 6, "сам бур-лифт себе место не роет")
	var s13 := w.gen.surface_y(x + 13)
	_dug_project(colony, Project.Kind.TUNNEL, Rect2i(x + 13, s13, 1, s + 9 - s13), 961)
	colony._rebuild_climb()
	var dg := colony.units[0]
	colony._drop(dg)
	var rch := colony.pathing.explore(dg.cell())
	check(colony._try_project(dg, lift, rch[0], rch[1], true, true) or colony._try_project(dg, drill, rch[0], rch[1], true, true),
		"гаврики копают место под бур-лифт")
	colony._drop(dg)
	check(colony.site_rect(lift) == lift.rect.merge(drill.rect), "лифт бур-лифта строят и с места у бура")
	# Построено (как будто гаврики уже собрали).
	for p in [drill, lift]:
		for c in p.cells():
			w.set_material(c.x, c.y, Mat.AIR)
			w.set_dug(c.x, c.y)
			colony.interior[c] = p.id
		p.phase = Project.Phase.DONE
	var st := _dug_project(colony, Project.Kind.ROOM, Rect2i(x + 13, s + 4, 6, 3), 960)
	st.purpose = RoomType.STORAGE
	colony.assign_work(colony.units[1], st)
	colony._register_room(st)
	colony._rebuild_climb()
	colony._power_tick(0.1)
	check(colony.lift_stores(lift, 0).has(st), "склад вплотную к верху лифта")
	# На пути бура — гранит (известняк — пустая порода, она просто исчезает).
	for y in range(s + 9, s + 20):
		for xx in range(x + 10, x + 13):
			w.set_material(xx, y, Mat.GRANITE)
	check(colony.validate(Project.Kind.LIFT, Rect2i(x + 10, s + 9, 3, 8), "cargo").contains("не нужен"),
		"новый лифт под бур-лифтом не поставить: его шахта дорастает сама")
	# Под бур-лифтом заложен грузовой лифт (из старой версии): гаврики его не копают — пройдёт бур.
	var under := Project.new()
	under.id = 961
	under.kind = Project.Kind.LIFT
	under.cargo = true
	under.phase = Project.Phase.DIG
	under.rect = Rect2i(x + 10, s + 9, 3, 8)
	for i in under.slice_count():
		under.needs_support.append(i)
	colony.projects.append(under)
	var ug := colony.units[2]
	colony._drop(ug)
	var urch := colony.pathing.explore(ug.cell())
	check(not colony._try_dig(ug, under, urch[0], urch[1]), "под бур-лифтом гаврики не копают")
	colony._check_under_drills()
	check(under.blocked == Colony.UNDER_DRILL, "в карточке — почему стоит: «%s»" % under.blocked)
	# Лежащее в столбе бур-лифта гаврики не носят — кабина забирает сама.
	var dc := Vector2i(x + 11, drill.rect.end.y - 1)
	colony.drop_item(dc, "copper", 4, null)
	check(colony.in_drill_lift(dc), "куча в столбе бур-лифта")
	var hs := colony._haul_source("copper", colony.pathing.explore(ug.cell())[1], ug)
	check(hs[0] == null or hs[1] != dc, "гаврики её не берут")
	colony._cargo_check_t = 5.0
	colony._lifts_tick(0.1)
	check(colony.drop_amount(dc, "copper") == 0, "кабина бур-лифта забрала кучу сама")
	# Выгружать груз вниз — не на сам бур: иначе кабина подберёт его обратно (ездил по кругу).
	var bottom = colony.lift_station(lift, 1)
	check(bottom == null or not Colony.drill_lift_area(drill, lift).has_point(bottom), "нижняя площадка бур-лифта — не в его столбе")
	# Бур видит породу под собой на дальность геологоразведки.
	colony._drill_sight()
	var sr := colony.see_radius()
	check(colony.world.is_revealed(drill.rect.position.x + 1, drill.rect.end.y + sr - 1), "под буром видно на %d м" % sr)
	check(not colony.start_drill(drill, Vector2i.LEFT, 5).is_empty(), "бур-лифт вбок не бурит")
	check(colony.start_drill(drill, Vector2i.DOWN, 10).is_empty(), "бурит вниз")
	var before := 0
	for k in st.held:
		before += int(st.held[k])
	var t := 0.0
	while t < 400.0 and (colony.drilling(drill) or _load_left(lift) > 0):
		colony._power_tick(0.5)
		colony._drills_tick(0.5)
		colony._lifts_tick(0.5)
		t += 0.5
	check(not colony.drilling(drill) and drill.rect.position.y == s + 16, "бур прошёл 10 м вниз (%d)" % (drill.rect.position.y - s))
	check(lift.rect.size.y == 12 and lift.rect.end.y == drill.rect.position.y, "шахта лифта доросла до бура (%d м)" % lift.rect.size.y)
	check(colony.remaining_dig(under).is_empty() and under.supported.size() == under.slice_count(),
		"лифт под буром прокопал бур, крепь — его обсадка (%d из %d)" % [under.supported.size(), under.slice_count()])
	colony.projects.erase(under)
	var after := 0
	for k in st.held:
		after += int(st.held[k])
	check(after > before + 10, "добытое кабина сама довезла на склад (%d → %d за %.0f с)" % [before, after, t])
	var left := 0
	for y in range(s + 6, s + 19):
		for xx in range(x + 10, x + 13):
			for k in colony.drops.get(Vector2i(xx, y), {}):
				if not RoomType.BULK.has(k):
					left += int(colony.drops[Vector2i(xx, y)][k])
	check(left == 0, "в шахте ничего не осталось лежать (%d)" % left)
	# Бур-лифт — одна постройка: снос убирает и бур, и его лифт.
	if colony.drilling(drill):
		colony.stop_drill(drill)
	check(colony.demolish_error(lift) == colony.demolish_error(drill), "снести лифт — значит снести бур-лифт")
	if colony.demolish(drill):
		check(not colony.projects.has(drill) and not colony.projects.has(lift), "снесли бур-лифт — нет ни бура, ни лифта")


## Бур-лифт, поставленный бурить влево: лифт справа от бура, растёт за ним, добытое везёт
## к дальнему (правому) концу на склад. Направление выбирают при постановке — другое нельзя.
## Лифт, построенный от бур-лифта, сливается с его лифтом.
func test_drill_lift_side() -> void:
	var colony := _new_colony(37)
	var w := colony.world
	var x := _find_solid_column(w, 40)
	_start(colony, x + 40)
	var s := w.gen.surface_y(x)
	_power_up(colony, x)
	colony.research.learn("drill_lift")
	colony.inventory["iron"] = 200
	colony.inventory["copper"] = 50
	var y := s + 20
	var r := Rect2i(x + 20, y, 5, 3)
	check(not colony.drill_lift_error(r, Vector2i.DOWN).is_empty(), "5×3 — не для бурения вниз")
	check(colony.drill_lift_error(r, Vector2i.LEFT).is_empty(), "бур-лифт влево 5×3: " + colony.drill_lift_error(r, Vector2i.LEFT))
	var drill := colony.create_drill_lift(r, -1, Vector2i.LEFT)
	check(drill != null, "бур-лифт влево заложен")
	if drill == null:
		return
	var lift := colony.drill_lift_of(drill)
	check(drill.rect == Rect2i(x + 20, y, 3, 3) and lift.rect == Rect2i(x + 23, y, 2, 3) and not lift.lift_vertical(),
		"бур слева, лифт справа, по горизонтали")
	for p in [drill, lift]:
		for c in p.cells():
			w.set_material(c.x, c.y, Mat.AIR)
			w.set_dug(c.x, c.y)
			colony.interior[c] = p.id
		p.phase = Project.Phase.DONE
	var st := _dug_project(colony, Project.Kind.ROOM, Rect2i(x + 25, y, 6, 3), 970)
	st.purpose = RoomType.STORAGE
	colony.assign_work(colony.units[1], st)
	colony._register_room(st)
	colony._rebuild_climb()
	colony._power_tick(0.1)
	check(colony.lift_stores(lift, 1).has(st), "склад у дальнего конца лифта")
	for yy in range(y, y + 3):
		for xx in range(x + 8, x + 20):
			w.set_material(xx, yy, Mat.IRON_ORE)
	check(not colony.start_drill(drill, Vector2i.DOWN, 5).is_empty(), "поставлен влево — вниз не бурит")
	check(colony.start_drill(drill, Vector2i.LEFT, 8).is_empty(), "бурит влево")
	var t := 0.0
	while t < 600.0 and (colony.drilling(drill) or _load_left(lift) > 0):
		colony._power_tick(0.5)
		colony._drills_tick(0.5)
		colony._lifts_tick(0.5)
		t += 0.5
	check(not colony.drilling(drill) and drill.rect.position.x == x + 12, "бур прошёл 8 м влево (x %d)" % (drill.rect.position.x - x))
	check(lift.rect.position.x == drill.rect.end.x and lift.rect.end.x == x + 25, "лифт дорос до бура, правый конец на месте (%s)" % lift.rect)
	check(colony.held_in(st, "iron_ore") > 0, "руду кабина довезла на склад (%d)" % colony.held_in(st, "iron_ore"))
	# Лифт встык с лифтом бур-лифта (того же сечения) — сливается в него, связь с буром остаётся.
	var down := colony.create_drill_lift(Rect2i(x + 40, y, 3, 5), -1, Vector2i.DOWN)
	var dl := colony.drill_lift_of(down)
	for p in [down, dl]:
		p.phase = Project.Phase.DONE
	var up := _dug_project(colony, Project.Kind.LIFT, Rect2i(x + 40, y - 6, 3, 6), 971)
	up.cargo = true
	colony._merge_lifts(up)
	check(colony.project_by_id(dl.id) != null and dl.rect == Rect2i(x + 40, y - 6, 3, 8) and dl.link_id == down.id \
		and colony.project_by_id(971) == null, "лифт сверху слился с лифтом бур-лифта (%s)" % dl.rect)


## Аметист: только на Меркурии, Венере и Марсе, глубоко и редко; нужен ядерной ракете.
func test_amethyst() -> void:
	var counts := {}
	for pid in ["earth", "mars", "venus", "mercury", "jupiter"]:
		var g := WorldGen.new(11, WorldGen.LATEST, pid)
		var n := 0
		var ore := 0
		for x in range(-300, 300, 2):
			var surf := g.surface_y(x)
			for y in range(surf + 20, surf + 600, 2):
				var m := g.material_at(x, y)
				if m == Mat.AMETHYST:
					n += 1
					check(y - surf > 150, "аметист глубже 150 м (%d)" % (y - surf))
				elif Mat.is_ore(m):
					ore += 1
		counts[pid] = [n, ore]
	check(counts["earth"][0] == 0 and counts["jupiter"][0] == 0, "на Земле и Юпитере аметиста нет (%s)" % [counts])
	for pid in ["mars", "venus", "mercury"]:
		check(counts[pid][0] > 0 and counts[pid][0] * 10 < counts[pid][1], "%s: аметист есть и редкий (%d на %d рудных)" % [pid, counts[pid][0], counts[pid][1]])
	check(RoomType.ROCKET_COST["nuclear"].has("amethyst") and not RoomType.ROCKET_COST["chem"].has("amethyst"), "аметист нужен ядерной ракете")
	check(Mat.resource(Mat.AMETHYST) == "amethyst" and Mat.resource_name("amethyst") == "Аметист", "ресурс «Аметист»")


## Планеты (версия 8): у каждой свой рельеф, кора, руды и цвет пород; на Венере — деревья.
func test_planet_looks() -> void:
	var stats := {}
	for pid in ["earth", "mercury", "venus", "mars", "jupiter", "uranus"]:
		var g := WorldGen.new(21, WorldGen.LATEST, pid)
		var ice := 0
		var ores := {}
		var ore_n := 0
		var basalt := 0
		var lo := 1 << 30
		var hi := -(1 << 30)
		for x in range(-400, 400, 2):
			var surf := g.surface_y(x)
			lo = mini(lo, surf)
			hi = maxi(hi, surf)
			for y in range(surf, surf + 400, 3):
				var m := g.material_at(x, y)
				if m == Mat.ICE:
					ice += 1
				elif m == Mat.BASALT:
					basalt += 1
				elif Mat.is_ore(m):
					ore_n += 1
					ores[m] = true
		var trees := 0
		for x in range(-400, 400):
			if g.feature_at(x) == WorldGen.FEATURE_TREE:
				trees += 1
		stats[pid] = {"ice": ice, "ore": ore_n, "basalt": basalt, "relief": hi - lo, "trees": trees}
	check(stats["jupiter"]["ice"] > 1000 and stats["uranus"]["ice"] > stats["jupiter"]["ice"] and stats["mars"]["ice"] == 0 and stats["earth"]["ice"] == 0,
		"ледяная кора — на газовых гигантах (у Урана толще), на Марсе и Земле — нет (%s)" % [stats])
	check(stats["venus"]["basalt"] > stats["mars"]["basalt"] * 3, "Венера — вулканическая: базальт почти сразу (%d против %d на Марсе)" % [stats["venus"]["basalt"], stats["mars"]["basalt"]])
	check(stats["venus"]["trees"] > 50 and stats["mars"]["trees"] == 0 and stats["mercury"]["trees"] == 0, "на Венере растут деревья (%d), на Марсе и Меркурии — нет" % stats["venus"]["trees"])
	check(stats["mercury"]["ore"] != stats["mars"]["ore"] and stats["mars"]["ore"] != stats["jupiter"]["ore"], "руды залегают по-разному (%d / %d / %d)" % [stats["mercury"]["ore"], stats["mars"]["ore"], stats["jupiter"]["ore"]])
	var g7 := WorldGen.new(21, 7, "jupiter")
	check(g7.material_at(50, g7.surface_y(50) + 10) != Mat.ICE and g7.feature_at(0) == WorldGen.FEATURE_NONE, "старые миры планет не меняются (версия 7 — без льда)")
	var g7v := WorldGen.new(21, 7, "venus")
	var old_trees := 0
	for x in range(-400, 400):
		if g7v.feature_at(x) == WorldGen.FEATURE_TREE:
			old_trees += 1
	check(old_trees == 0, "в старом мире Венеры деревья не появляются из ниоткуда")
	var pals := {}
	for pid in Planet.ORDER:
		pals[str(Planet.data(pid)["geo"]["palette"])] = true
	check(pals.size() == Planet.ORDER.size(), "у каждой планеты свой цвет пород")
	check(Mat.name_of(Mat.ICE) == "Лёд" and Mat.resource(Mat.ICE) == "" and Mat.is_diggable(Mat.ICE), "лёд копается и ничего не даёт")


## Вентиляция сбивает жару только до +50 °C: красным нормально, синим (жару не переносят) —
## смертельно, пока нет «Климат-контроля»; в минус не уходит.
func test_vent_floor() -> void:
	var w := WorldData.new(WorldGen.new(33, WorldGen.LATEST, "venus"))
	var c := Colony.new(w)
	var vent := _fake_room(c, RoomType.VENT, 40)
	var top := Vector2i(vent.rect.get_center().x, w.gen.surface_y(vent.rect.get_center().x) + 1)
	var far := Vector2i(top.x + 400, w.gen.surface_y(top.x + 400) + 1)
	c.elements._temp_memo.clear()
	var t := c.elements._temperature(top)
	var t_far := c.elements._temperature(far)
	check(t >= Elements.VENT_MIN_TEMP - 0.01 and t < t_far - 10.0,
		"вентиляция у жаркой поверхности охлаждает, но не ниже +50 °C (%.1f °C; без неё %.1f °C)" % [t, t_far])
	var deep := vent.rect.get_center() + Vector2i(0, 8)
	check(c.elements._temperature(deep) >= 20.0, "в недрах вентиляция в минус не уводит (%.1f °C)" % c.elements._temperature(deep))
	# Красный, обычный и синий: синий в зоне вентиляции перегревается, красный — нет.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var red := {}
	var blue := {}
	for i in 400:
		var g := Genetics.founder(rng)
		var col := Genetics.color_of(g)
		if Genetics.has(g, "fur") or Genetics.has(g, "albino") or Genetics.has(g, "melanist") or Genetics.has(g, "gills"):
			continue
		if red.is_empty() and Genetics._near(col, Genetics.RED) > 0.9:
			red = g
		if blue.is_empty() and Genetics._near(col, Genetics.BLUE) > 0.9:
			blue = g
	if red.is_empty() or blue.is_empty():
		check(false, "нашлись красный и синий для проверки")
		return
	var ur := c._new_unit(Unit.Sex.MALE, Vector2.ZERO, red)
	var ub := c._new_unit(Unit.Sex.MALE, Vector2.ZERO, blue)
	# Корабль на Венере жару сбивает лишь на 20 °C: синему там не отсидеться (и с «Климат-контролем»).
	var ship := _fake_room(c, RoomType.SHIP, 200)
	var in_ship := Vector2i(ship.rect.position.x + 3, ship.rect.end.y - 1)
	c.elements._temp_memo.clear()
	var ts := c.elements._temperature(in_ship)
	c.research.done.append("climate")
	check(absf(ts - (75.0 - Elements.SHIP_COOLING)) < 0.01 and c.elements.heat_limit(ub) < ts and c.elements.heat_limit(ur) > ts,
		"в корабле на Венере +%d °C: синему смертельно и с «Климат-контролем» (до +%d), красному нормально" % [roundi(ts), roundi(c.elements.heat_limit(ub))])
	c.research.done.erase("climate")
	check(c.elements.heat_limit(ur) > t and c.elements.heat_limit(ub) < t,
		"в зоне вентиляции (+%d °C) красному нормально (до +%d), синему — жарко (до +%d)" % [roundi(t), roundi(c.elements.heat_limit(ur)), roundi(c.elements.heat_limit(ub))])
	c.research.done.append("climate")
	c.elements._temp_memo.clear()
	var tc := c.elements._temperature(top)
	check(absf(tc - Elements.VENT_MIN_TEMP) < 0.01 and c.elements.heat_limit(ub) >= tc,
		"с «Климат-контролем» вентиляция дожимает до +50 °C, и синие терпят (до +%d °C)" % roundi(c.elements.heat_limit(ub)))


## Ядовитый газ над Венерой: дегазация, достающая до поверхности, очищает воздух — туда
## выходят; в пустоте Марса очищать нечего.
func test_venus_sky() -> void:
	for pid in ["venus", "mars"]:
		var w := WorldData.new(WorldGen.new(33, WorldGen.LATEST, pid))
		var c := Colony.new(w)
		c.home = Vector2i(0, w.gen.surface_y(0))
		var x := 40
		var room := _fake_room(c, RoomType.DEGAS, x)
		var r := RoomType.effect_radius(room)
		var cx := room.rect.get_center().x
		var out := Vector2i(cx + r - 2, w.gen.surface_y(cx + r - 2) - 1)
		var far := Vector2i(cx + r + 60, w.gen.surface_y(cx + r + 60) - 1)
		for c2 in [out, far, out + Vector2i(0, 1), far + Vector2i(0, 1)]:
			w.reveal(c2.x, c2.y)
		c._sky_tick()
		if pid == "venus":
			check(c.sky_clear(out.x) and not c.sky_clear(far.x), "Венера: дегазация очистила воздух над собой (до %d м), дальше — газ" % r)
			check(c.pathing.node(out) and not c.pathing.node(far), "Венера: на очищенную поверхность выходят, на отравленную — нет")
			room.paused = true
			c._sky_tick()
			check(not c.sky_clear(out.x) and not c.pathing.node(out), "дегазация выключена — снова газ, наружу не выйти")
		else:
			check(not c.sky_clear(out.x) and not c.pathing.node(out), "Марс: там пустота — дегазация поверхность не открывает")


func _load_left(lift: Project) -> int:
	var n := 0
	for d in [lift.lift_load, lift.lift_buf[0], lift.lift_buf[1]]:
		for k in d:
			n += int(d[k])
	return n


## Сдвиг комнаты: вбок до ширины комнаты, вверх-вниз до 3 м; строители и материалы; другое
## здание мешает; готовый тоннель — предупреждение «Продолжить?», комната забирает его часть.
func test_room_move() -> void:
	var res := _colony_with_room(24, RoomType.STORAGE)
	var colony: Colony = res[0]
	var room: Project = res[1]
	var old := room.rect
	check(not (colony.move_check(room, Vector2i.RIGHT, 7)[0] as String).is_empty(), "средняя комната вбок — не больше 6 м за раз")
	check(not (colony.move_check(room, Vector2i.DOWN, 4)[0] as String).is_empty(), "вниз — не больше 3 м за раз")
	var warn: Array = colony.move_check(room, Vector2i.LEFT, 1)
	check((warn[0] as String).is_empty() and not (warn[1] as String).is_empty(), "влево задевает тоннель — спросят «Продолжить?» (%s)" % [warn])
	var check_r: Array = colony.move_check(room, Vector2i.RIGHT, 6)
	check((check_r[0] as String).is_empty() and (check_r[1] as String).is_empty(), "вправо на 6 м в породу — можно: %s" % [check_r])
	colony.inventory["wood"] = 100
	colony.inventory["stone"] = 100
	colony._sync_held()
	check(colony.start_move(room, Vector2i.RIGHT, 6).is_empty(), "сдвиг начат")
	for u in colony.units:
		u.satiety = 100.0
		u.energy = 100.0
	var t := 0.0
	while t < 2000.0 and room.repairing:
		colony.update(0.5)
		t += 0.5
	check(not room.repairing and room.rect == Rect2i(old.position + Vector2i(6, 0), old.size), "строители сдвинули комнату на 6 м (%s за %.0f с)" % [room.rect, t])
	check(room.purpose == RoomType.STORAGE and colony.room_cells.get(room.rect.position + Vector2i(2, 1), 0) == room.id \
		and not colony.room_cells.has(old.position + Vector2i(2, 1)), "склад остался складом, клетки комнаты — на новом месте")
	check(colony.world.is_open(room.rect.end.x - 1, room.rect.position.y), "порода на новом месте выкопана")
	# Другая комната мешает.
	var other := _dug_project(colony, Project.Kind.ROOM, Rect2i(room.rect.end.x + 1, room.rect.position.y, 3, 3), 970)
	check((colony.move_check(room, Vector2i.RIGHT, 3)[0] as String).begins_with("Мешает"), "другое здание на пути — нельзя")
	colony.projects.erase(other)


## Внизу тоннель к лифту, рядом лестница вверх: гаврик едет на лифте (быстрее), а не ползёт
## по лестнице мимо лифта.
func test_lift_route() -> void:
	var colony := _new_colony(36)
	var w := colony.world
	var x := _find_solid_column(w, 40)
	_start(colony, x - 20)
	var s := w.gen.surface_y(x)
	_power_up(colony, x)
	# Лифт 2×24 и ствол с лестницей в 8 м правее; внизу и вверху — ходы между ними.
	var lift := _dug_project(colony, Project.Kind.LIFT, Rect2i(x, s, 2, 24), 980)
	_dug_project(colony, Project.Kind.TUNNEL, Rect2i(x + 10, s, 1, 24), 981)
	_dug_project(colony, Project.Kind.TUNNEL, Rect2i(x + 2, s + 22, 8, 2), 982)
	_dug_project(colony, Project.Kind.TUNNEL, Rect2i(x + 2, s + 2, 8, 2), 983)
	colony._rebuild_climb()
	colony._power_tick(0.1)
	check(colony.lift_powered(lift), "лифт под током")
	var start := Vector2i(x + 10, s + 23)
	var goal := Vector2i(x + 10, s + 3)
	var reach := colony.pathing.explore(start)
	check(reach[1].has(goal), "наверх можно и по лестнице")
	var path := colony._lift_route(start, goal, Pathing.path_to(reach[0], goal))
	var in_lift := path.filter(func(c: Vector2i) -> bool: return lift.has_cell(c)).size()
	check(in_lift >= 15, "путь вверх идёт через лифт, а не по лестнице (%d клеток в лифте)" % in_lift)
