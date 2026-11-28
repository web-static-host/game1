extends SceneTree
## Модель формы для показа в игровой отрисовке (нужен дисплей, напр. xvfb-run):
##   xvfb-run godot --path . --resolution 1600x900 -s res://tests/shape_preview.gd -- <снимок.png> <модель.glb|-> [форма] [#цвет] [режим]
## Модель с диска ставится вместо модели формы (не в игре), лицо нового вида по её лицевой стороне;
## «-» — модель формы как в игре. Режим: overview (по умолчанию) — крупно и несколько поз и мутаций;
## muts — все мутации; poses — все позы (с инструментом, где он есть).

var _out := "user://shape.png"
var _mode := "overview"
var _models: ModelSprites
var _frame := 0
var _shot_at := -1
var _list := []
## Лицевая сторона квадратного нового вида (снята с модели, ошибка ~2 мм): почти плоская.
const SQUARE_Z := [0.3285, 0.0195, 0.17324, -0.05925, -0.00787, -0.12696, 0.00163]
## Лицевая сторона круглого нового вида (снята с модели лучами, ошибка ~3 мм).
const ROUND_Z := [0.28267, -0.38527, 0.40852, -0.13265, 0.0095, -0.31832, 0.00925]
const MUTS := [["обычный", {}], ["2 глаза", {"eyes": 2}], ["3 глаза", {"eyes": 3}], ["5 глаз", {"eyes": 5}],
	["без глаз", {"eyes": 0}], ["полосы", {"pattern": 1}], ["пятна", {"pattern": 2}], ["жабры", {"gills": true}],
	["волосы", {"hair": true}], ["рог", {"horn": true}], ["усики", {"antennae": true}], ["панцирь", {"shell": true}],
	["шерсть", {"fur": true}], ["длин. руки", {"long_arms": true}], ["3 пальца", {"fingers": 3}], ["6 пальцев", {"fingers": 6}],
	["светится", {"glow": true}], ["альбинос", {"albino": true}], ["меланист", {"melanist": true}],
	["самка", {"female": true}], ["самка, 2 глаза", {"female": true, "eyes": 2}], ["грустный", {"sad": true}],
	["всё сразу", {"eyes": 2, "pattern": 2, "hair": true, "horn": true, "fur": true, "gills": true}]]
## Инструмент для поз (как в игре: работа — молоток).
const POSE_TOOL := {"work": "hammer", "water": "can", "study": "flask", "fish": "rod", "shovel": "shovel",
	"turn": "wrench", "scan": "geiger"}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0]
	var shape := int(args[2]) if args.size() > 2 else CreatureArt.Shape.SQUARE
	var col := Color(args[3]) if args.size() > 3 else Color(0.92, 0.22, 0.2)
	if args.size() > 4:
		_mode = args[4]
	if args[1] != "-":
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		if doc.append_from_file(args[1], st) != OK:
			push_error("не открыть " + args[1])
			quit(1)
			return
		var scene := PackedScene.new()
		var gen := doc.generate_scene(st)
		for n in gen.find_children("*", "", true, false):
			n.owner = gen
		scene.pack(gen)
		ModelSprites.test_models[shape] = {"scene": scene, "path": "test://" + args[1].get_file(),
			"z": ROUND_Z if shape == CreatureArt.Shape.ROUND else SQUARE_Z, "tune": ModelSprites.FACE1_FIXED}
	ModelSprites.detail = 1.5
	var base := {"color": col, "shape": shape, "eyes": 1, "fingers": 4, "size": 0, "pattern": 0,
		"hair_color": Genetics.HAIR_COLORS[2]}
	match _mode:
		"muts":
			for m in MUTS:
				var g := base.duplicate()
				g.merge(m[1], true)
				_list.append([g, "idle", m[0]])
		"poses":
			for p: String in ModelSprites.POSES.keys():
				var pose := p
				for k: String in POSE_TOOL:
					if p.begins_with(k):
						pose = p + "@" + POSE_TOOL[k]
				_list.append([base.duplicate(), pose, p])
		_ when _mode.begins_with("big:"):
			_list.append([base.duplicate(), _mode.substr(4), ""])
		_:
			for m in [[{}, "idle"], [{}, "walk0"], [{}, "work0@hammer"], [{}, "blink"], [{"eyes": 2}, "idle"],
					[{"female": true}, "idle"], [{"sad": true}, "idle"], [{"eyes": 3}, "idle"]]:
				var g := base.duplicate()
				g.merge(m[0], true)
				_list.append([g, m[1], ""])
	_models = ModelSprites.new()
	root.add_child(_models)


func _process(_delta: float) -> bool:
	_frame += 1
	if _shot_at < 0 and _models.is_baked:
		var ready := true
		for it in _list:
			ready = ModelSprites.fits(it[0]) and ready
			for l in ModelSprites.layers_of(it[0], it[0].get("sad", false)):
				if not _models.sheets.has(l[0]):
					_models._want(l[0])
					ready = false
			var p: String = it[1]
			if p.contains("@"):
				ready = _models.tool_ready(it[0], ModelSprites.tool_of(p), p) and ready
		if ready:
			_build()
			_shot_at = _frame + 4
	if _shot_at > 0 and _frame == _shot_at:
		root.get_texture().get_image().save_png(_out)
		print("saved ", _out, " — ", ModelSprites.status)
		return true
	if _frame > 12000:
		print("не дождались: ", ModelSprites.status)
		return true
	return false


func _build() -> void:
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color(0.55, 0.7, 0.85)
	bg.size = Vector2(1280, 720)
	layer.add_child(bg)
	var node := Node2D.new()
	layer.add_child(node)
	var font: Font = load("res://assets/fonts/Inter-Bold.otf")
	node.draw.connect(func() -> void:
		if _mode.begins_with("big:"):
			ModelSprites.draw_creature(node, _list[0][1], Vector2(640, 690), 330.0, _list[0][0])
			return
		if _mode == "overview":
			# Крупно — стоит; справа — в игровом размере позы и мутации.
			ModelSprites.draw_creature(node, "idle", Vector2(260, 690), 330.0, _list[0][0])
			for i in _list.size():
				var g: Dictionary = _list[i][0]
				var pose: String = _list[i][1] + ("|sad" if g.get("sad", false) else "")
				ModelSprites.draw_creature(node, pose, Vector2(620 + (i % 4) * 160, 330 + (i / 4) * 330), 102.0, g)
			return
		# Сетка: 8 в ряд, подпись под каждым.
		var cols := 8
		var rows := ceili(_list.size() / float(cols))
		var ch := 720.0 / rows
		var w := minf(70.0, ch * 0.42)
		for i in _list.size():
			var g: Dictionary = _list[i][0]
			var pose: String = _list[i][1] + ("|sad" if g.get("sad", false) else "")
			var at := Vector2(80 + (i % cols) * 160, (i / cols) * ch + ch - 26)
			ModelSprites.draw_creature(node, pose, at, w, g, 0.7))
	# Подписи — своим узлом (у узла гавриков свой шейдер).
	var labels := Node2D.new()
	layer.add_child(labels)
	labels.draw.connect(func() -> void:
		if _mode == "overview" or _mode.begins_with("big:"):
			return
		var rows := ceili(_list.size() / 8.0)
		var ch := 720.0 / rows
		for i in _list.size():
			var at := Vector2(80 + (i % 8) * 160, (i / 8) * ch + ch - 26)
			labels.draw_string(font, at + Vector2(-70, 20), _list[i][2], HORIZONTAL_ALIGNMENT_CENTER, 140, 13, Color.WHITE))
	labels.queue_redraw()
	node.queue_redraw()
