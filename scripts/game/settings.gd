class_name Settings
extends RefCounted
## Общие настройки игры.
## Хранятся в user://settings.json и переживают любые миры.

const PATH := "user://settings.json"
const BACKGROUND_MINUTES := [0, 10, 20, 30]
## Значения по умолчанию.
const DEFAULTS := {
	"background_minutes": 0,
	"sound": true,
}


static func get_value(key: String) -> Variant:
	return _load().get(key, DEFAULTS.get(key))


static func background_minutes() -> int:
	var saved := _load()
	if not saved.has("background_minutes"):
		return 10 if saved.get("background", false) == true else 0
	var value = saved["background_minutes"]
	if not (value is int or value is float):
		return 0
	var minutes := int(value)
	return minutes if minutes in BACKGROUND_MINUTES else 0


static func set_value(key: String, value: Variant) -> void:
	var d := _load()
	d[key] = value
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d))


static func _load() -> Dictionary:
	if not FileAccess.file_exists(PATH):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return d if typeof(d) == TYPE_DICTIONARY else {}
