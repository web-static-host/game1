class_name UnitLayer
extends Node2D
## Рисует гавриков — мультяшных существ (CreatureArt) по их генам.
## Каждого гаврика в каждой позе собираем один раз и кэшируем (DrawRecorder), а дальше
## только двигаем узел: так дёшево даже для десятков гавриков на телефоне.
## Поверх — значки нужд, имя выбранного, инструмент в руке, груз, «z» у спящих.

const TILE := ChunkView.TILE
## Ширина туловища взрослого гаврика в пикселях.
const BODY_W := 34.0
const TOOL := Color(0.45, 0.45, 0.5)
const HANDLE := Color(0.5, 0.35, 0.2)

## Позы: сдвиг кистей [левая, правая] в долях ширины, шаг ноги, закрыты ли глаза.
const POSES := {
	"idle": {},
	"blink": {"closed": true},
	"walk0": {"arms": [Vector2(0.0, -0.06), Vector2(0.0, 0.05)], "leg": 1.0},
	"walk1": {"arms": [Vector2.ZERO, Vector2.ZERO], "leg": 0.0},
	"walk2": {"arms": [Vector2(0.0, 0.05), Vector2(0.0, -0.06)], "leg": -1.0},
	"walk3": {"arms": [Vector2.ZERO, Vector2.ZERO], "leg": 0.0},
	"work0": {"arms": [Vector2.ZERO, Vector2(-0.2, -0.75)]},
	"work1": {"arms": [Vector2.ZERO, Vector2(0.05, -0.4)]},
	"work2": {"arms": [Vector2.ZERO, Vector2(0.15, 0.0)]},
	"work3": {"arms": [Vector2.ZERO, Vector2(0.05, -0.4)]},
	"climb0": {"arms": [Vector2(-0.25, -0.95), Vector2(-0.25, -0.7)], "leg": 1.0},
	"climb1": {"arms": [Vector2(-0.25, -0.7), Vector2(-0.25, -0.95)], "leg": -1.0},
	"carry0": {"arms": [Vector2(-0.35, -0.95), Vector2(-0.35, -0.95)], "leg": 1.0},
	"carry1": {"arms": [Vector2(-0.35, -0.95), Vector2(-0.35, -0.95)], "leg": 0.0},
	"carry2": {"arms": [Vector2(-0.35, -0.95), Vector2(-0.35, -0.95)], "leg": -1.0},
	"carry3": {"arms": [Vector2(-0.35, -0.95), Vector2(-0.35, -0.95)], "leg": 0.0},
	"eat": {"arms": [Vector2.ZERO, Vector2(-0.4, -0.45)]},
	"fish": {"arms": [Vector2.ZERO, Vector2(0.25, -0.35)]},
	"swim": {"arms": [Vector2(0.2, -0.45), Vector2(0.2, -0.45)]},
	"fall": {"arms": [Vector2(0.1, -0.9), Vector2(0.1, -0.9)]},
	"sleep": {"closed": true},
	"water0": {"arms": [Vector2.ZERO, Vector2(0.3, 0.02)]},
	"water1": {"arms": [Vector2.ZERO, Vector2(0.32, 0.08)]},
	"study0": {"arms": [Vector2.ZERO, Vector2(-0.3, -0.55)]},
	"study1": {"arms": [Vector2.ZERO, Vector2(-0.27, -0.6)]},
	"shovel0": {"arms": [Vector2.ZERO, Vector2(0.3, 0.05)]},
	"shovel1": {"arms": [Vector2.ZERO, Vector2(0.25, -0.55)]},
	"turn0": {"arms": [Vector2.ZERO, Vector2(0.3, -0.3)]},
	"turn1": {"arms": [Vector2.ZERO, Vector2(0.3, -0.18)]},
	"scan0": {"arms": [Vector2.ZERO, Vector2(0.3, -0.15)]},
	"scan1": {"arms": [Vector2.ZERO, Vector2(0.32, -0.05)]},
}
## Мастерская -> [инструмент, позы]: у каждой своё движение (кузница — молот, как у строителя).
const CRAFT_LOOK := {
	RoomType.KILN: ["shovel", "shovel"], RoomType.REFINERY: ["wrench", "turn"], RoomType.ENRICHMENT: ["geiger", "scan"],
}
## Инструмент в руке по делу: кирка, молоток, топор, лейка, колба, удочка.
const TOOLS := {
	Unit.Task.DIG: "pickaxe", Unit.Task.BUILD: "hammer", Unit.Task.EQUIP: "hammer", Unit.Task.REPAIR: "hammer",
	Unit.Task.SUPPORT: "hammer", Unit.Task.CRAFT: "hammer", Unit.Task.HARVEST: "axe", Unit.Task.FARM: "can",
	Unit.Task.RESEARCH: "flask", Unit.Task.FISH: "rod",
}
const STRIKE_TASKS := [Unit.Task.DIG, Unit.Task.BUILD, Unit.Task.SUPPORT, Unit.Task.EQUIP, Unit.Task.REPAIR, Unit.Task.HARVEST]
# Поза контакта и начало разлёта щепок/крошки.
const STRIKE_CONTACT := 0.45
const STRIKE_RELEASE := 0.65
signal tool_contact(task: int, cell: Vector2i)

var view: WorldView
var colony: Colony
var selected_unit := 0
var model_pack: Resource
var _nodes := {}
var _overlay: Node2D
var _models: ModelSprites
## Стоящие в одной комнате не стоят в одной точке: каждому — своё место по ширине комнаты
## (только на рисунке, игра о нём не знает). id -> сдвиг по x (пиксели), куда сдвиг стремится,
## и id -> куда смотрит, пока идёт к месту (0 — уже стоит).
var _spread := {}
var _spread_to := {}
var _spread_face := {}
var _restored_gait := {}
const SPREAD_SPEED := TILE * 1.6
## Ждущие лифт — очередью от шахты (а не толпой в одной точке), едущие — рядом в кабине:
## id -> сдвиг (пиксели) и куда смотрит.
var _lift_off := {}
var _lift_face := {}
## Остановки, где ждут кабину: [клетка шахты, сторона (-1 — шахта слева от ждущих), вверх?].
var _lift_calls: Array = []
## Где макушка гаврика (по последнему кадру) — кнопку вызова лифта рисуем над ней.
var _heads := {}
const QUEUE_STEP := 0.45


## Узел одного гаврика. Модель рисуется куском атласа (дёшево). Рисованный гаврик — много
## фигур: каждую позу рисуем один раз в свой дочерний узел, а при смене позы только
## переключаем, какой узел виден, — без перерисовки.
class CreatureSprite:
	extends Node2D
	var looks := {}
	var pose := ""
	var cache := {}
	var _drawn := {}
	var _shown: Node2D
	var _walk_x := 0.0
	var _walk_face := 0.0
	var _walk_phase := 0.0
	var _foot := Vector2.ZERO
	var _lift_x := NAN
	var _lift_sliding := false
	var _strike_task := Unit.Task.NONE
	var _strike_target := Vector2i.ZERO
	var _strike_cycle := -1

	func crossed_strike(u: Unit, swinging: bool) -> bool:
		if not swinging:
			_strike_task = Unit.Task.NONE
			return false
		var cycle := floori(UnitLayer.strike_clock(u) - UnitLayer.STRIKE_CONTACT)
		var crossed := _strike_task == u.task and _strike_target == u.target and cycle > _strike_cycle
		_strike_task = u.task
		_strike_target = u.target
		_strike_cycle = cycle
		return crossed

	func walk_frame(x: float, face: float, stride: float) -> int:
		var travel := (x - _walk_x) * face
		if face != _walk_face or travel > TILE * 4.0:
			_walk_phase = 0.0
		else:
			_walk_phase = fposmod(_walk_phase + maxf(0.0, travel) / stride, 1.0)
		_walk_x = x
		_walk_face = face
		return roundi(_walk_phase * ModelSprites.WALK_FRAMES) % ModelSprites.WALK_FRAMES

	func stop_walk() -> void:
		_walk_face = 0.0

	func set_pose(p: String) -> void:
		if p == pose:
			return
		pose = p
		if _is_model():
			queue_redraw()
			return
		var n: Node2D = _drawn.get(p)
		if n == null:
			n = Node2D.new()
			add_child(n)
			n.draw.connect(_draw_pose.bind(n, p))
			_drawn[p] = n
		# Видимость — прямо на сервере отрисовки: смена .visible заставила бы узел перерисоваться.
		if _shown != null and _shown != n:
			RenderingServer.canvas_item_set_visible(_shown.get_canvas_item(), false)
		RenderingServer.canvas_item_set_visible(n.get_canvas_item(), true)
		_shown = n

	func _is_model() -> bool:
		return ModelSprites.shared != null and ModelSprites.shared.is_baked and ModelSprites.enabled \
			and ModelSprites.fits(looks)

	## Модель запеклась или её включили/выключили — рисуем заново.
	func reset() -> void:
		for k in _drawn:
			(_drawn[k] as Node2D).queue_free()
		_drawn.clear()
		_shown = null
		var p := pose
		pose = ""
		queue_redraw()
		set_pose(p)

	func _draw() -> void:
		if pose.is_empty() or not _is_model():
			return
		ModelSprites.draw_creature(self, pose, Vector2.ZERO, BODY_W, looks)

	func _draw_pose(n: Node2D, p: String) -> void:
		if not cache.has(p):
			var g := looks.duplicate()
			var key := ModelSprites.base_pose(p)
			g["pose"] = UnitLayer._paint_pose(key)
			g["mood"] = -0.6 if p.ends_with("|sad") else 1.0
			cache[p] = CreatureArt.record(BODY_W, g)
		(cache[p] as DrawRecorder).replay(n)


func _ready() -> void:
	_models = ModelSprites.new()
	_models.prepared = model_pack
	_models.baked.connect(refresh)
	add_child(_models)
	_overlay = Node2D.new()
	_overlay.z_index = 1
	add_child(_overlay)
	_overlay.draw.connect(_draw_overlay)


func set_model_loading(loading: bool) -> void:
	_models.loading = loading


func model_load_progress() -> float:
	if not ModelSprites.enabled:
		return 1.0
	var camera := view.camera
	var half := get_viewport_rect().size * 0.5 / camera.zoom
	var center := view.to_local(camera.get_screen_center_position())
	# Небольшой запас вокруг экрана: гаврики у края могут войти в кадр со следующего шага.
	var region := Rect2(center - half, half * 2.0).grow(TILE * 3.0)
	var looks := []
	var poses: Array[String] = []
	for u in colony.units:
		if u.genome.is_empty() or not region.has_point(view.cell_to_local(u.cell())):
			continue
		var node: CreatureSprite = _nodes.get(u.id)
		looks.append(node.looks if node != null else Genetics.looks(u.genome))
		poses.append(node.pose if node != null else "")
	return ModelSprites.load_progress(looks, poses)


func _process(delta: float) -> void:
	if colony == null:
		return
	_update_spread(delta)
	_update_lift_queue()
	var alive := {}
	for u in colony.units:
		alive[u.id] = true
		var node: CreatureSprite = _nodes.get(u.id)
		if node == null or not is_same(node.looks.get("_gen", null), u.genome):
			if node != null:
				node.queue_free()
			node = CreatureSprite.new()
			node.looks = Genetics.looks(u.genome) if not u.genome.is_empty() else {}
			node.looks["_gen"] = u.genome
			if _restored_gait.has(u.id):
				var saved: Dictionary = _restored_gait[u.id]
				var gait: Array = saved["gait"]
				node._walk_x = gait[0]
				node._walk_face = gait[1]
				node._walk_phase = gait[2]
				node._lift_x = saved.get("lift_x", NAN)
				node._lift_sliding = saved.get("lift_sliding", false)
				_restored_gait.erase(u.id)
			add_child(node)
			move_child(_overlay, -1)
			_nodes[u.id] = node
		_place(u, node, delta)
	for id in _nodes.keys():
		if not alive.has(id):
			_nodes[id].queue_free()
			_nodes.erase(id)
	_overlay.queue_redraw()


func capture_menu_pose(id: int) -> Dictionary:
	var node: CreatureSprite = _nodes.get(id)
	if node == null:
		return {}
	return {"gait": [node._walk_x, node._walk_face, node._walk_phase],
		"spread": _spread.get(id, 0.0), "face": _spread_face.get(id, 0.0),
		"lift_x": node._lift_x, "lift_sliding": node._lift_sliding}


func restore_menu_pose(id: int, state: Dictionary) -> void:
	if not state.is_empty():
		_restored_gait[id] = state
		_spread[id] = state["spread"]
		_spread_face[id] = state["face"]


## Кто стоит на месте (работает, ест, греется, ждёт) — его можно отодвинуть от соседа.
func _stationary(u: Unit) -> bool:
	return u.state in [Unit.State.WORK, Unit.State.IDLE] and u.task != Unit.Task.SLEEP and u.task != Unit.Task.FISH \
		and u.lift_id == 0


## Стоящие на полу одной комнаты не стоят друг в друге: наложившихся раздвигаем на SPREAD_GAP
## (кто стоит отдельно — на месте; на лестнице у стены — не трогаем). Сдвиг дорастает шагом.
const SPREAD_GAP := 0.85


func _update_spread(delta: float) -> void:
	var rooms := {}
	for u in colony.units:
		if not _stationary(u):
			continue
		var c := u.cell()
		var room := colony.project_at(c)
		if room == null or room.kind != Project.Kind.ROOM or room.phase != Project.Phase.DONE:
			continue
		# Только на полу комнаты (не на лестнице посреди стены).
		if c.y != room.rect.end.y - 1 or absf(u.pos.y - c.y) > 0.05 or colony.pathing.climbable(c):
			continue
		if not rooms.has(room.id):
			rooms[room.id] = [room]
		rooms[room.id].append(u)
	_spread_to.clear()
	for id in rooms:
		var room: Project = rooms[id][0]
		var us: Array = rooms[id].slice(1)
		if us.size() < 2:
			continue
		us.sort_custom(func(a: Unit, b: Unit) -> bool: return a.pos.x < b.pos.x or (a.pos.x == b.pos.x and a.id < b.id))
		var lo := float(RoomType.floor_start(room)) + 0.1
		var hi := float(room.rect.end.x) - 1.1
		# Раздвигаем слева направо, потом прижимаем к стенам обратно справа налево.
		var xs: Array[float] = []
		for u in us:
			xs.append(clampf(u.pos.x, lo, hi))
		for i in range(1, xs.size()):
			xs[i] = maxf(xs[i], xs[i - 1] + SPREAD_GAP)
		if xs[xs.size() - 1] > hi:
			xs[xs.size() - 1] = hi
			for i in range(xs.size() - 2, -1, -1):
				xs[i] = minf(xs[i], xs[i + 1] - SPREAD_GAP)
		for i in us.size():
			var u: Unit = us[i]
			var off := (xs[i] - u.pos.x) * TILE
			if absf(off) > 0.5:
				_spread_to[u.id] = off
	for u in colony.units:
		var cur: float = _spread.get(u.id, 0.0)
		var to: float = _spread_to.get(u.id, 0.0)
		cur = move_toward(cur, to, SPREAD_SPEED * delta * (1.0 if _stationary(u) else 3.0))
		_spread_face[u.id] = signf(to - cur) if absf(to - cur) > 2.0 and _stationary(u) else 0.0
		if absf(cur) < 0.01 and to == 0.0:
			_spread.erase(u.id)
		else:
			_spread[u.id] = cur


## Очереди у лифтов и места в кабине.
func _update_lift_queue() -> void:
	_lift_off.clear()
	_lift_face.clear()
	_lift_calls.clear()
	if _heads.size() > colony.units.size() + 64:
		_heads.clear()
	var queues := {}
	var cabins := {}
	for u in colony.units:
		if u.lift_id == 0 or u.lift_board >= u.path.size():
			continue
		if u.riding:
			if not cabins.has(u.lift_id):
				cabins[u.lift_id] = []
			cabins[u.lift_id].append(u)
			continue
		var board: Vector2i = u.path[u.lift_board]
		var key := "%d:%d,%d" % [u.lift_id, board.x, board.y]
		if not queues.has(key):
			queues[key] = []
		queues[key].append(u)
	for key in queues:
		var q: Array = queues[key]
		q.sort_custom(func(a: Unit, b: Unit) -> bool: return a.lift_wait > b.lift_wait or (a.lift_wait == b.lift_wait and a.id < b.id))
		var first: Unit = q[0]
		var board: Vector2i = first.path[first.lift_board]
		var exit: Vector2i = first.path[mini(first.lift_exit, first.path.size() - 1)]
		var lift := colony.project_by_id(first.lift_id)
		# Шахта — с той стороны, где клетка посадки; очередь тянется от неё назад.
		var side := signf(float(board.x) - first.pos.x)
		if side == 0.0:
			side = 1.0
		var up := (exit.y < board.y) if lift != null and lift.lift_vertical() else (exit.x > board.x)
		_lift_calls.append([board, side, up, lift != null and lift.lift_vertical(), first.id])
		for i in q.size():
			var u: Unit = q[i]
			# Первый — у самой шахты, остальные — по шагу назад; стоят лицом к лифту.
			var want := float(board.x) - side * (0.62 + QUEUE_STEP * i)
			_lift_off[u.id] = Vector2((want - u.pos.x) * TILE, 0.0)
			_lift_face[u.id] = side
	for id in cabins:
		var cab: Array = cabins[id]
		var lift := colony.project_by_id(id)
		if lift == null or not lift.lift_vertical():
			continue
		cab.sort_custom(func(a: Unit, b: Unit) -> bool: return a.id < b.id)
		var w := float(lift.rect.size.x) - 0.5
		for i in cab.size():
			var u: Unit = cab[i]
			var want := float(lift.rect.position.x) + 0.25 + w * (i + 0.5) / cab.size() - 0.5
			_lift_off[u.id] = Vector2((want - u.pos.x) * TILE, 0.0)
			_lift_face[u.id] = 1.0 if i % 2 == 0 else -1.0


## Перерисовать всех (модель готова или переключили 3D / рисованных).
func refresh() -> void:
	for id in _nodes:
		(_nodes[id] as CreatureSprite).reset()


## Гаврик нарисован 3D-моделью.
func _is_model(node: CreatureSprite) -> bool:
	return _models != null and _models.is_baked and ModelSprites.enabled and ModelSprites.fits(node.looks)


## Точка ступней гаврика в координатах слоя.
func foot_of(u: Unit) -> Vector2:
	var foot := view.cell_to_local(Vector2i.ZERO) + (u.pos + Vector2(0.5, 1.0)) * TILE
	# На естественном рельефе ноги ставим на сглаженную линию поверхности.
	var gen := colony.world.gen
	var cx := roundi(u.pos.x)
	var below := roundi(u.pos.y) + 1
	if u.state != Unit.State.FALL:
		var left := floori(u.pos.x)
		var t := u.pos.x - left
		var deck_left := colony.deck.has(Vector2i(left, below - 1))
		var deck_right := colony.deck.has(Vector2i(left + 1, below - 1))
		if deck_left or deck_right:
			# Между берегом и настилом опираемся на уровни прохода, без сглаживания по дну озера.
			foot.y -= lerpf(StructureLayer.DECK_RISE if deck_left else 0.0,
				StructureLayer.DECK_RISE if deck_right else 0.0, t)
		elif below == gen.surface_y(cx) and not colony.world.is_dug(cx, below) \
				and not colony.pathing.has_structure(Vector2i(cx, below - 1)):
			# Край суши не опускается к дну, даже если на соседней клетке уже вода.
			var y := lerpf(mini(gen.surface_y(left), gen.water_level(left)),
				mini(gen.surface_y(left + 1), gen.water_level(left + 1)), t)
			foot.y = view.cell_to_local(Vector2i.ZERO).y + y * TILE
	if not _climbing(u):
		foot.x += _spread.get(u.id, 0.0)
	foot += _lift_off.get(u.id, Vector2.ZERO)
	return foot


## Кровать, в которой спит гаврик (как её рисует StructureLayer), или пустой прямоугольник.
func bed_rect(u: Unit) -> Rect2:
	if u.task != Unit.Task.SLEEP or u.state != Unit.State.WORK or u.project_id == 0 or u.bed_index < 1:
		return Rect2()
	var room := colony.project_by_id(u.project_id)
	if room == null or room.purpose != RoomType.HOME:
		return Rect2()
	var x0 := view.cell_to_local(Vector2i(RoomType.floor_start(room), 0)).x
	var floor_y := view.cell_to_local(Vector2i(0, room.rect.end.y)).y - 6
	var bx := x0 + (u.bed_index - 1) * TILE * 2 + 4
	return Rect2(bx, floor_y - 26, TILE * 2 - 8, 26)


func _scale(u: Unit) -> float:
	return lerpf(0.5, 0.9, u.growth()) if u.child else 1.0


func _place(u: Unit, node: CreatureSprite, delta: float) -> void:
	var foot := foot_of(u)
	if model_pack != null:
		var world_x := foot.x + view.origin.x * TILE
		var lift_x := world_x
		if (u.lift_id != 0 or node._lift_sliding) and is_finite(node._lift_x):
			# Переход на место в кабине или в очереди остаётся видимым шагом.
			lift_x = move_toward(node._lift_x, world_x, TILE * 4.5 * minf(delta, 0.1))
		foot.x += lift_x - world_x
		node._lift_x = lift_x
		node._lift_sliding = u.lift_id != 0 or not is_equal_approx(lift_x, world_x)
	node._foot = foot
	var sc := _scale(u)
	var face := _facing(u)
	var to_spot := float(_spread_face.get(u.id, 0.0)) != 0.0
	var tool: String = TOOLS.get(u.task, "") if u.state == Unit.State.WORK and not to_spot else ""
	if not tool.is_empty() and u.task == Unit.Task.HARVEST:
		tool = _harvest_tool(u)
	var pose := _pose(u, tool)
	if to_spot:
		# Идёт к своему месту в комнате.
		pose = "walk"
	if u.lift_id != 0:
		# Ждёт кабину или едет — стоит, а не шагает на месте.
		pose = "blink" if fmod(u.anim + u.id * 0.37, 4.0) < 0.15 else "idle"
	if pose == "walk" or pose == "carry":
		var stride := 4.0 * ModelSprites.WALK_SCREEN_REACH * CreatureArt.height_of(BODY_W, node.looks) * sc / ModelSprites.HEIGHT
		# Считаем пройденные пиксели в координатах мира: сдвиг камеры не делает шаг.
		var x := u.pos.x * TILE + float(_spread.get(u.id, 0.0))
		pose += str(node.walk_frame(x, face, stride))
	else:
		node.stop_walk()
	var sad := u.satiety < 25.0 or u.energy < 15.0 or u.health < 40.0
	var craft := _craft_look(u)
	if not craft.is_empty() and not tool.is_empty():
		tool = craft[0]
	node.set_pose(pose + ("@" + tool if not tool.is_empty() else "") + ("|sad" if sad else ""))
	var swinging := pose.begins_with("work") and not tool.is_empty() and u.task in STRIKE_TASKS
	if node.crossed_strike(u, swinging) and pose == "work2":
		tool_contact.emit(u.task, u.target)
	node.rotation = 0.0
	node.position = foot
	if pose == "sleep":
		var bed := bed_rect(u)
		if bed.size.x > 0.0:
			# В кровати: у подушки, укрыт одеялом по пояс (одеяло — в оверлее).
			node.position = Vector2(bed.position.x + 22, bed.end.y - 7)
			node.scale = Vector2(sc * 0.9, sc * 0.9)
			return
		# На полу — лежит на боку, серединой тела там, где стоял.
		var h := CreatureArt.height_of(BODY_W, node.looks) * sc
		node.rotation = -PI * 0.5 * u.facing
		node.position = foot + Vector2(u.facing * h * 0.5, -BODY_W * 0.3 * sc)
	node.scale = Vector2(sc * face, sc)


static func _paint_pose(key: String) -> Dictionary:
	var gait: Dictionary = ModelSprites.POSES.get(key, {})
	if not gait.has("gait"):
		return POSES.get(key, {})
	var phase: float = gait["gait"]
	var left := ModelSprites.walk_foot(phase + 0.5)
	var right := ModelSprites.walk_foot(phase)
	var swing := cos(TAU * phase) * 0.08
	return {
		"feet": [left * Vector2(0.12, -0.07), right * Vector2(0.12, -0.07)],
		"arms": POSES["carry0"]["arms"] if key.begins_with("carry") else [Vector2(swing, 0.0), Vector2(swing, 0.0)],
	}


## Инструмент и движение мастера по его мастерской ([] — как у строителя).
func _craft_look(u: Unit) -> Array:
	if u.task != Unit.Task.CRAFT:
		return []
	var room := colony.project_by_id(u.project_id)
	if room == null:
		room = colony.project_by_id(u.workplace)
	return CRAFT_LOOK.get(room.purpose, []) if room != null else []


## Куда смотрит на рисунке: идёт к своему месту в комнате — туда, иначе как в игре.
func _facing(u: Unit) -> float:
	if _lift_face.has(u.id):
		return _lift_face[u.id]
	if u.task == Unit.Task.DIG and u.state == Unit.State.WORK and absf(u.target.x - u.pos.x) > 0.1:
		return signf(u.target.x - u.pos.x)
	var f: float = _spread_face.get(u.id, 0.0)
	return f if f != 0.0 else float(u.facing)


## Замах дольше удара. Один ритм для рук, инструмента и частиц в точке контакта.
static func strike_phase(u: Unit) -> float:
	return fposmod(strike_clock(u), 1.0)


static func strike_clock(u: Unit) -> float:
	var period := 0.55 if u.task == Unit.Task.DIG else 0.66
	return u.anim / period + u.id * 0.173


func _harvest_tool(u: Unit) -> String:
	match colony.world.feature_at(u.target.x):
		WorldGen.FEATURE_TREE:
			return "axe"
		WorldGen.FEATURE_BOULDER:
			return "pickaxe"
	return ""


static func _climbing(u: Unit) -> bool:
	if u.state != Unit.State.MOVE or u.path_i >= u.path.size():
		return false
	var next: Vector2i = u.path[u.path_i]
	return absf(u.pos.x - next.x) < 0.05 and absf(u.pos.y - next.y) > 0.01 \
		and (u.path_i == 0 or next.x == u.path[u.path_i - 1].x)


func _pose(u: Unit, tool: String) -> String:
	var frame := int(u.anim * 8.0) % 4
	match u.state:
		Unit.State.FALL:
			return "fall"
		Unit.State.SWIM:
			return "swim"
		Unit.State.MOVE:
			# Лезет — только если участок пути строго вертикальный (лестница, шахта),
			# а не шаг по склону.
			if _climbing(u):
				return "climb%d" % (frame % 2)
			if u.task == Unit.Task.HAUL and u.haul_stage == 1 and u.carry_amount > 0:
				return "carry"
			return "walk"
		Unit.State.WORK:
			match u.task:
				Unit.Task.SLEEP:
					return "sleep"
				Unit.Task.EAT:
					return "eat"
				Unit.Task.FISH:
					return "fish"
				Unit.Task.GOTO, Unit.Task.NONE, Unit.Task.STROLL, Unit.Task.WARM:
					return "idle"
				Unit.Task.FARM:
					return "water%d" % (int(u.anim * 2.0) % 2)
				Unit.Task.RESEARCH:
					return "study%d" % (int(u.anim * 1.5) % 2)
				Unit.Task.DIG, Unit.Task.BUILD, Unit.Task.SUPPORT, Unit.Task.EQUIP, Unit.Task.REPAIR, Unit.Task.HARVEST:
					if u.task == Unit.Task.HARVEST and tool.is_empty():
						return "work%d" % frame
					var swing := strike_phase(u)
					if swing < 0.36:
						return "work0"
					if swing < STRIKE_CONTACT:
						return "work1"
					if swing < STRIKE_RELEASE:
						return "work2"
					return "work3"
				Unit.Task.CRAFT:
					var look := _craft_look(u)
					if not look.is_empty():
						return "%s%d" % [look[1], int(u.anim * 2.0) % 2]
			return "work%d" % frame
	return "blink" if fmod(u.anim + u.id * 0.37, 4.0) < 0.15 else "idle"


func _draw_overlay() -> void:
	if colony == null:
		return
	var font := ThemeDB.fallback_font
	_draw_lift_calls()
	for u in colony.units:
		var node: CreatureSprite = _nodes.get(u.id)
		if node == null:
			continue
		var foot := node._foot
		var sc := _scale(u)
		var h := CreatureArt.height_of(BODY_W, node.looks) * sc
		var pose := ModelSprites.base_pose(node.pose)
		if pose == "sleep":
			var bob := sin(u.anim * 2.0) * 3.0
			var bed := bed_rect(u)
			var zp := foot
			if bed.size.x > 0.0:
				# Одеяло поверх: видно голову и плечи.
				var room := colony.project_by_id(u.project_id)
				var col: Color = StructureLayer.BLANKETS[(room.id + u.bed_index - 1) % StructureLayer.BLANKETS.size()]
				var sb := StyleBoxFlat.new()
				sb.bg_color = col
				sb.set_corner_radius_all(7)
				sb.border_color = col.darkened(0.25)
				sb.set_border_width_all(1)
				_overlay.draw_style_box(sb, Rect2(bed.position.x + 8, bed.position.y + 9, bed.size.x - 8, 15))
				_overlay.draw_line(Vector2(bed.position.x + 13, bed.position.y + 13), Vector2(bed.end.x - 5, bed.position.y + 13), Color(1, 1, 1, 0.35), 2.0)
				zp = Vector2(bed.position.x + 30, bed.position.y + 6)
			_overlay.draw_string(font, Vector2(zp.x + 14, zp.y - 26 + bob), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.8))
			_overlay.draw_string(font, Vector2(zp.x + 22, zp.y - 36 + bob), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, 0.6))
		elif node.pose.begins_with("carry") and u.carry_amount > 0:
			# Груз над головой в поднятых руках.
			var top := -h - 8 * sc
			if _is_model(node):
				top = _models.hand_pos(pose, h / sc, node.looks).y * sc - 4 * sc
			ResIcon.draw(_overlay, u.carry_key, foot + Vector2(0, top), 10)
		elif u.state == Unit.State.WORK and _is_model(node) and _models.tool_ready(node.looks, ModelSprites.tool_of(node.pose), pose):
			# Инструмент модели — в её листе; у удочки здесь только леска от кончика.
			var tip = _models.tool_tip(pose, h / sc, node.looks, "rod") if u.task == Unit.Task.FISH else null
			if tip != null:
				var t: Vector2 = tip * sc
				t.x *= u.facing
				_overlay.draw_line(foot + t, foot + t + Vector2(u.facing * 6, 40 + sin(u.anim * 2.0) * 2), Color(0.9, 0.9, 0.9, 0.7), 1.0)
		elif u.state == Unit.State.WORK and u.task != Unit.Task.EAT:
			var g := node.looks.duplicate()
			g["pose"] = POSES.get(pose, {})
			var hand := CreatureArt.hand_pos(BODY_W, g, 1.0) * sc
			if _is_model(node):
				hand = _models.hand_pos(pose, h / sc, node.looks) * sc
			hand.x *= _facing(u)
			_draw_tool(u, foot + hand, _facing(u), ModelSprites.tool_of(node.pose))
		_heads[u.id] = foot + Vector2(0, -h)
		_draw_needs(u, foot + Vector2(0, -h - 14 * sc))
		_draw_temp_sign(u, foot + Vector2(0, -h - 30 * sc))
		if u.id == selected_unit:
			_overlay.draw_arc(foot + Vector2(0, -h * 0.5), maxf(26.0, h * 0.75), 0, TAU, 32, Color.WHITE, 2.0)
			var w := font.get_string_size(u.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
			var p := foot + Vector2(-w * 0.5, -h - 26)
			_overlay.draw_string_outline(font, p, u.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 5, Color(0, 0, 0, 0.85))
			_overlay.draw_string(font, p, u.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)


## Кнопка вызова у шахты, где ждут кабину: стрелка куда ехать, мигает.
func _draw_lift_calls() -> void:
	var t := Time.get_ticks_msec() / 1000.0 if model_pack == null else colony.game_time
	var lit := int(t * 2.0) % 2 == 0
	for c in _lift_calls:
		var board: Vector2i = c[0]
		var side: float = c[1]
		var up: bool = c[2]
		var cell := view.cell_to_local(board)
		# Панель — на стене у шахты, на уровне груди (вертикальный лифт), иначе — над проходом.
		var at := Vector2(cell.x + (TILE * 0.5 - side * TILE * 0.62), cell.y + TILE * 0.05) if c[3] \
			else Vector2(cell.x + TILE * 0.5, cell.y - TILE * 0.15)
		# Над головой первого в очереди (выше значков нужд), а не на нём самом.
		if _heads.has(c[4]):
			at = _heads[c[4]] + Vector2(0, -34)
		_overlay.draw_rect(Rect2(at - Vector2(5, 8), Vector2(10, 16)), Color(0.2, 0.21, 0.25))
		_overlay.draw_rect(Rect2(at - Vector2(5, 8), Vector2(10, 16)), Color(0.08, 0.08, 0.1), false, 1.0)
		var col := Color(1.0, 0.78, 0.25) if lit else Color(0.85, 0.55, 0.15)
		var d := -1.0 if up else 1.0
		_overlay.draw_colored_polygon(PackedVector2Array([at + Vector2(0, d * 5), at + Vector2(-4, -d * 2), at + Vector2(4, -d * 2)]), col)
		if lit:
			_overlay.draw_circle(at, 9, Color(1.0, 0.8, 0.3, 0.18))


func draw_string_on(font: Font, p: Vector2, text: String, size: int, col: Color) -> void:
	_overlay.draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


## Значки нужд над головой: голод (красный), усталость (синий), беременность, ранен.
func _draw_needs(u: Unit, p: Vector2) -> void:
	var icons: Array[Color] = []
	if u.satiety < 25.0:
		icons.append(Color(0.95, 0.35, 0.3))
	if u.energy < 20.0:
		icons.append(Color(0.4, 0.55, 0.95))
	if u.pregnancy >= 0.0:
		icons.append(Color(1.0, 0.6, 0.75))
	if u.health < 50.0:
		icons.append(Color(1.0, 1.0, 1.0))
	for i in icons.size():
		var c := p + Vector2((i - (icons.size() - 1) * 0.5) * 14, 0)
		_overlay.draw_circle(c, 6, Color(0, 0, 0, 0.5))
		_overlay.draw_circle(c, 4.5, icons[i])


## Над замёрзшим (ушёл греться или уже мёрзнет и слаб) — снежинка, над перегретым — солнце:
## сразу видно, почему гаврик стоит.
const SNOW := Color(0.72, 0.9, 1.0)
const HEAT_SIGN := Color(1.0, 0.55, 0.2)


func _draw_temp_sign(u: Unit, p: Vector2) -> void:
	var warming := u.task == Unit.Task.WARM
	if not warming and not colony.needs_warmth(u):
		return
	var hot := u.too_hot if warming else colony.elements.temperature(u.cell()) > colony.elements.heat_limit(u)
	var pulse := 1.0 + 0.08 * sin(u.anim * 3.0)
	var r := 9.0 * pulse
	_overlay.draw_circle(p, r + 4.0, Color(0, 0, 0, 0.45))
	if hot:
		_overlay.draw_circle(p, r * 0.5, HEAT_SIGN)
		for i in 8:
			var d := Vector2.from_angle(TAU * i / 8.0)
			_overlay.draw_line(p + d * r * 0.65, p + d * r, HEAT_SIGN, 2.0)
		return
	# Снежинка: три линии через центр и по паре веточек на каждом луче.
	for i in 6:
		var d := Vector2.from_angle(TAU * i / 6.0 - PI / 2.0)
		_overlay.draw_line(p, p + d * r, SNOW, 2.0)
		var m := p + d * r * 0.6
		_overlay.draw_line(m, m + d.rotated(0.8) * r * 0.35, SNOW, 1.5)
		_overlay.draw_line(m, m + d.rotated(-0.8) * r * 0.35, SNOW, 1.5)


## Инструмент в правой руке: кирка, молоток, лейка, удочка, топор.
func _draw_tool(u: Unit, hand: Vector2, f: float, tool: String) -> void:
	var a := -0.6 + sin(u.anim * 7.0) * 0.9
	var dir := Vector2(f * cos(a - 1.2), sin(a - 1.2))
	if not tool.is_empty() and u.task in STRIKE_TASKS:
		var phase := strike_phase(u)
		var at := smoothstep(0.31, STRIKE_CONTACT, phase) * (1.0 - smoothstep(0.57, 0.98, phase))
		var angle := lerpf(-2.10, 0.44 if tool == "pickaxe" else 0.71, at)
		dir = Vector2(f * cos(angle), sin(angle))
	var tip := hand + dir * 12.0
	var across := Vector2(-dir.y, dir.x)
	match tool:
		"pickaxe":
			_overlay.draw_line(hand, tip, HANDLE, 3.0)
			_overlay.draw_colored_polygon(PackedVector2Array([tip - across * 8 + dir * 3,
				tip - across * 4 - dir * 2, tip + across * 5 - dir * 2, tip + across * 9 + dir * 4,
				tip + across * 4 + dir * 2, tip - across * 4 + dir * 2]), TOOL.lightened(0.28))
		"hammer":
			_overlay.draw_line(hand, tip, HANDLE, 3.0)
			_overlay.draw_rect(Rect2(tip - Vector2(4, 4), Vector2(8, 8)), TOOL)
		"axe":
			_overlay.draw_line(hand, tip, HANDLE, 3.0)
			_overlay.draw_colored_polygon(PackedVector2Array([tip, tip + across * 7, tip + across * 5 - dir * 6]), TOOL)
		"rod":
			var end := hand + Vector2(f * 26, -16)
			_overlay.draw_line(hand, end, HANDLE, 2.0)
			_overlay.draw_line(end, end + Vector2(f * 4, 36 + sin(hand.x) * 2), Color(0.9, 0.9, 0.9, 0.7), 1.0)
