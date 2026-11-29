extends SceneTree
## Время подготовки 3D-гавриков (как при загрузке игры): базовые листы и листы пяти разных гавриков.
##   xvfb-run godot --path . -s res://tests/bake_timing.gd

var _models: ModelSprites
var _t0 := 0
var _t_base := -1
var _frame := 0
var _looks := []


func _initialize() -> void:
	for s in 3:
		_looks.append({"color": Color(0.9, 0.4, 0.3), "shape": s, "eyes": 1, "fingers": 4, "size": 0, "pattern": 0})
	_looks.append({"color": Color(0.3, 0.6, 0.9), "shape": 0, "eyes": 2, "fingers": 4, "size": 0, "pattern": 1, "female": true})
	_looks.append({"color": Color(0.3, 0.9, 0.4), "shape": 1, "eyes": 1, "fingers": 4, "size": 0, "pattern": 0, "hair": true})
	_models = ModelSprites.new()
	root.add_child(_models)
	_t0 = Time.get_ticks_msec()


func _process(_d: float) -> bool:
	_frame += 1
	if _t_base < 0 and _models.is_baked:
		_t_base = Time.get_ticks_msec() - _t0
		print("базовые листы: %d мс, кадров %d" % [_t_base, _frame])
	if _t_base >= 0:
		var p := ModelSprites.load_progress(_looks)
		if p >= 1.0:
			print("все листы гавриков: %d мс, кадров %d, листов %d" % [Time.get_ticks_msec() - _t0, _frame, _models.sheets.size()])
			return true
	if Time.get_ticks_msec() - _t0 > 300000:
		print("не дождались: ", ModelSprites.status)
		return true
	return false
