class_name Settings
extends RefCounted
## Общие настройки игры.
## Хранятся в user://settings.json и переживают любые миры.

const PATH := "user://settings.json"
## Значения по умолчанию.
const DEFAULTS := {
	"background": false,
	"sound": true,
}


static func get_value(key: String) -> Variant:
	return _load().get(key, DEFAULTS.get(key))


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
