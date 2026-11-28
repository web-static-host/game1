extends SceneTree
## Новая модель формы для показа (не в игре): glb с диска ставится вместо модели формы, лицо нового вида
## по её лицевой стороне. Крупно — стоит, и в игровом размере — позы и мутации (нужен дисплей):
##   xvfb-run godot --path . --resolution 1600x900 -s res://tests/shape_preview.gd -- <снимок.png> <модель.glb> [форма] [#цвет]

var _out := "user://shape.png"
var _models: ModelSprites
var _frame := 0
var _shot_at := -1
var _list := []
## Лицевая сторона квадратного нового вида (снята с модели, ошибка ~2 мм): почти плоская.
const SQUARE_Z := [0.3285, 0.0195, 0.17324, -0.05925, -0.00787, -0.12696, 0.00163]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0]
	var shape := int(args[2]) if args.size() > 2 else CreatureArt.Shape.SQUARE
	var col := Color(args[3]) if args.size() > 3 else Color(0.92, 0.22, 0.2)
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
		"z": SQUARE_Z, "tune": ModelSprites.FACE1_FIXED}
	ModelSprites.detail = 2.0
	var base := {"color": col, "shape": shape, "eyes": 1, "fingers": 4, "size": 0, "pattern": 0}
	for m in [[{}, "idle"], [{}, "walk0"], [{}, "work0@hammer"], [{}, "blink"], [{"eyes": 2}, "idle"],
			[{"female": true}, "idle"], [{"sad": true}, "idle"], [{"eyes": 3}, "idle"]]:
		var g := base.duplicate()
		g.merge(m[0], true)
		_list.append([g, m[1]])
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
	if _frame > 8000:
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
	node.draw.connect(func() -> void:
		# Крупно — стоит; справа — в игровом размере (тело 34 при приближении 1.6) позы и мутации.
		var g0: Dictionary = _list[0][0]
		ModelSprites.draw_creature(node, "idle", Vector2(260, 690), 330.0, g0)
		for i in _list.size():
			var g: Dictionary = _list[i][0]
			var pose: String = _list[i][1] + ("|sad" if g.get("sad", false) else "")
			var at := Vector2(620 + (i % 4) * 160, 330 + (i / 4) * 330)
			ModelSprites.draw_creature(node, pose, at, 34.0 * 3.0, g))
	node.queue_redraw()
