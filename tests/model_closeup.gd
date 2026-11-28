extends SceneTree
## Крупно несколько 3D-гавриков (как в игре, слоями ModelSprites) — разглядеть лицо и тело
## (нужен дисплей, напр. xvfb-run):
##   xvfb-run godot --path . --resolution 1600x900 -s res://tests/model_closeup.gd -- <снимок.png> [форма] [поза] [solo]
## solo — один жёлтый, очень крупно; после solo — вариант лица (ключ VARIANTS).

var _out := "user://closeup.png"
var _shape := CreatureArt.Shape.TRIANGLE
var _pose := "idle"
var _models: ModelSprites
var _list := []
var _frame := 0
var _shot_at := -1
var _solo := false
## Варианты лица нового вида для выбора (ModelSprites.face1_tune).
const VARIANTS := {
	"A": {"er": 0.27},
	"B": {"er": 0.31, "eye_y": 1.88, "brow": 1.3, "gap": 0.04, "blush_x": 1.25, "blush_drop": 0.75},
	"C": {"er": 0.29, "eye_y": 1.87, "brow": 1.33, "gap": 0.045, "blush_x": 1.28, "blush_drop": 0.78, "shift": 0.08},
	"D": {"er": 0.31, "eye_v": 1.16, "eye_y": 1.75, "shift": 0.08, "eye_dx": 0.08, "brow": 1.74, "brow_dx": -0.055,
		"brow_w": 0.85, "gap": 0.08, "blush_x": 1.18, "blush_drop": 1.23, "blush_dx": 0.04, "blush_v": 1.2,
		"mouth_dx": 0.06, "mouth_hw": 0.241, "mouth_h": 0.28, "brow_arch": 0.32, "brow_r": 0.27},
}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	if args.size() > 1:
		_shape = int(args[1])
	if args.size() > 2:
		_pose = args[2]
	_solo = args.size() > 3 and args[3] == "solo"
	if args.size() > 4:
		ModelSprites.face1_tune = VARIANTS.get(args[4], {})
	# Листы чётче обычного: смотрим крупно.
	ModelSprites.detail = 2.0
	var base := {"color": Color(1.0, 0.8, 0.1), "shape": _shape, "eyes": 1, "fingers": 4, "size": 0, "pattern": 0}
	for m in [{}, {"color": Color(0.2, 0.45, 1.0)}, {"eyes": 2, "color": Color(0.3, 0.85, 0.4)},
			{"female": true, "color": Color(0.85, 0.35, 0.9)}, {"sad": true, "color": Color(1.0, 0.5, 0.3)},
			{"eyes": 3, "color": Color(0.95, 0.3, 0.35)}, {"eyes": 0, "color": Color(0.35, 0.8, 0.85)},
			{"eyes": 2, "pattern": 2, "hair": true, "horn": true, "fur": true, "gills": true, "color": Color(0.5, 0.45, 0.95)}]:
		var g := base.duplicate()
		g.merge(m, true)
		_list.append(g)
	if _solo:
		_list = [_list[0]]
		ModelSprites.detail = 6.0
	_models = ModelSprites.new()
	root.add_child(_models)


func _process(_delta: float) -> bool:
	_frame += 1
	if _shot_at < 0 and _models.is_baked:
		var ready := true
		for g in _list:
			ready = ModelSprites.fits(g) and ready
			for l in ModelSprites.layers_of(g, g.get("sad", false)):
				if not _models.sheets.has(l[0]):
					_models._want(l[0])
					ready = false
		if ready:
			_build()
			_shot_at = _frame + 4
	if _shot_at > 0 and _frame == _shot_at:
		root.get_texture().get_image().save_png(_out)
		if _solo:
			for key: String in _models.sheets:
				(_models.sheets[key]["tex"] as Texture2D).get_image().save_png(_out.get_basename() + "_" + key.replace("/", "_") + ".png")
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
	bg.size = Vector2(1600, 900)
	layer.add_child(bg)
	var node := Node2D.new()
	layer.add_child(node)
	node.draw.connect(func() -> void:
		for i in _list.size():
			var g: Dictionary = _list[i]
			var pose: String = _pose + ("|sad" if g.get("sad", false) else "")
			if _solo:
				ModelSprites.draw_creature(node, pose, Vector2(640, 712), 470.0, g)
			else:
				ModelSprites.draw_creature(node, pose, Vector2(85 + i * 158, 690), 105.0, g))
	node.queue_redraw()
