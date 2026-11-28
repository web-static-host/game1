extends SceneTree
## Гаврик-модель как в игре: на фоне (снимок комнаты из игры), в игровом размере тела (BODY_W) при
## двух приближениях камеры — стоит, идёт, работает молотком (нужен дисплей, напр. xvfb-run):
##   xvfb-run godot --path . --resolution 1280x720 -s res://tests/model_ingame.gd -- <снимок.png> <фон.png> [#цвет] [форма] [вариант лица]
## Вариант лица — ключ VARIANTS из tests/model_closeup.gd (если его там нет — как в игре).

var _out := "user://ingame.png"
var _bg := ""
var _looks := {"color": Color(1.0, 0.8, 0.1), "shape": CreatureArt.Shape.TRIANGLE, "eyes": 1, "fingers": 4, "size": 0, "pattern": 0}
var _models: ModelSprites
var _frame := 0
var _shot_at := -1
const POSES := ["idle", "walk0", "walk2", "work0@hammer", "work2@hammer"]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	if args.size() > 1:
		_bg = args[1]
	if args.size() > 2:
		_looks["color"] = Color(args[2])
	if args.size() > 3:
		_looks["shape"] = int(args[3])
	if args.size() > 4 and ResourceLoader.exists("res://tests/model_closeup.gd"):
		var v: Dictionary = (load("res://tests/model_closeup.gd") as GDScript).get_script_constant_map().get("VARIANTS", {})
		ModelSprites.face1_tune = v.get(args[4], {})
	_models = ModelSprites.new()
	root.add_child(_models)


func _process(_delta: float) -> bool:
	_frame += 1
	if _shot_at < 0 and _models.is_baked:
		var ready := ModelSprites.fits(_looks)
		for p: String in POSES:
			if p.contains("@"):
				ready = _models.tool_ready(_looks, ModelSprites.tool_of(p), p) and ready
		if ready:
			_build()
			_shot_at = _frame + 4
	if _shot_at > 0 and _frame == _shot_at:
		root.get_texture().get_image().save_png(_out)
		print("saved ", _out, " — ", ModelSprites.status)
		return true
	if _frame > 6000:
		print("не дождались: ", ModelSprites.status)
		return true
	return false


func _build() -> void:
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var bg := TextureRect.new()
	bg.size = Vector2(1280, 720)
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	if not _bg.is_empty():
		bg.texture = ImageTexture.create_from_image(Image.load_from_file(_bg))
	layer.add_child(bg)
	var node := Node2D.new()
	layer.add_child(node)
	node.draw.connect(func() -> void:
		# Два приближения камеры: обычное и крупное (как если приблизить пальцами).
		for row in 2:
			var zoom := 1.6 if row == 0 else 3.2
			var floor_y := 300.0 if row == 0 else 690.0
			for i in POSES.size():
				var x := 130.0 + i * 250.0
				var at := Vector2(x, floor_y)
				var w := 34.0 * zoom
				ModelSprites.draw_creature(node, POSES[i], at, w, _looks))
	node.queue_redraw()
