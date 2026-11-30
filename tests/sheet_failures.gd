extends SceneTree
## Какие листы гавриков не снимаются (тогда гаврик остаётся рисованным): все виды лица и тела.
##   xvfb-run godot --path . -s res://tests/sheet_failures.gd

var _models: ModelSprites
var _keys := []
var _frame := 0


func _initialize() -> void:
	for s in 3:
		for eyes in range(0, 10):
			for iris in 3:
				for fem in 2:
					for sad in 2:
						_keys.append("face/%d/%d/%d/%d/%d" % [eyes, iris, fem, ModelSprites.face_style_of(s), sad])
		for long in 2:
			for fing in range(2, ModelSprites.MAX_FINGERS + 1):
				for fur in 2:
					_keys.append("body/%d/%d/%d/%d" % [s, long, fing, fur])
		for pat in [1, 2]:
			_keys.append("pattern/%d/%d" % [s, pat])
		_keys.append("gills/%d" % s)
	for k in ["hair", "horn", "antennae", "shell"]:
		_keys.append(k)
	ModelSprites.detail = 0.5
	_models = ModelSprites.new()
	root.add_child(_models)


func _process(_d: float) -> bool:
	_frame += 1
	if not _models.is_baked:
		return _frame > 20000
	var left := 0
	for k in _keys:
		if not _models.sheets.has(k) and not _models._failed.has(k):
			_models._want(k)
			left += 1
	if left == 0:
		print("листов: ", _keys.size(), " не снялись: ", _models._failed.keys())
		return true
	return _frame > 200000
