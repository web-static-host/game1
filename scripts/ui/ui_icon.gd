class_name UiIcon
extends RefCounted
## Рисованные пиктограммы интерфейса. Текстуры разделяются всеми кнопками.

const ACTIONS := {
	"Миры": "planet", "Настройки": "settings", "Ресурсы: где искать": "look",
	"Родословная": "people", "Гаврики": "people", "Работа": "assign",
	"Новое сохранение": "save", "Перезаписать": "save", "Сохранение в файл": "export",
	"Новое назначение": "blueprint", "Описание": "info",
	"Взять": "plus", "Убрать": "minus", "Снять": "unassign", "Забрать": "unassign",
	"Отправить": "map_pin", "Сюда": "map_pin", "Перейти": "map_pin", "Выбрать на карте": "map_pin",
	"Отлично": "confirm", "Готово": "confirm", "Выбрать": "confirm", "Старт!": "rocket",
	"Изучать": "flask", "Изучено": "confirm", "Изучается": "hourglass", "Недоступно": "lock",
	"Имя": "rename", "Назад": "back", "Закрыть": "close", "Отмена": "close",
	"Без сохранения": "logout", "Пауза": "pause", "Свет": "lamp",
	"Играть": "play", "Новая игра": "play", "Создать и начать": "play",
	"Строитель": "helmet", "Шахтёр": "mine", "Подсобный": "storage",
	"Влево": "arrow_left", "Вправо": "arrow_right", "Вверх": "arrow_up", "Вниз": "arrow_down",
	"К продолжению": "map_pin", "Места посадки": "map_pin", "Скрыть места посадки": "map_pin",
	"Ядерная ракета": "rocket",
}
const ACTION_PREFIXES := [
	["Остановить", "stop"], ["Отменить", "close"], ["Снять с работы", "unassign"],
	["Продолжить", "play"], ["Выход", "logout"], ["Выйти", "logout"],
	["Сохранить имя", "rename"], ["Сохранить", "save"], ["Загрузить", "load"],
	["Новый мир", "plus"], ["Удалить", "trash"], ["Снести", "trash"],
	["Снять приоритет", "warning"], ["Приоритет", "warning"], ["Разобрать завал", "mine"],
	["Изменить", "blueprint"], ["Перестроить", "blueprint"], ["Обустроить", "blueprint"],
	["Построить", "build"], ["Чинить", "repair"], ["Ремонт", "repair"], ["Отремонтировать", "repair"],
	["Назначить", "assign"], ["Сдвинуть", "arrow_right"], ["Продлить", "arrow_right"],
	["Сверлить", "drill"], ["Свет:", "lamp"], ["Включить свет", "lamp"], ["Выключить свет", "lamp"],
	["Собрать ракету", "rocket"], ["Запустить", "rocket"], ["Дальше", "arrow_right"],
	["Срубить", "harvest"], ["Разбить", "mine"], ["Собрать", "harvest"], ["Поставить лестницу", "ladder"],
	["Точно", "warning"],
]
const DIRECTIONS := {Vector2i.UP: "arrow_up", Vector2i.LEFT: "arrow_left", Vector2i.RIGHT: "arrow_right", Vector2i.DOWN: "arrow_down"}
const DIRECTION_TIPS := {Vector2i.UP: "Вверх", Vector2i.LEFT: "Влево", Vector2i.RIGHT: "Вправо", Vector2i.DOWN: "Вниз"}

static var _textures := {}


static func texture(key: String) -> Texture2D:
	if key.is_empty():
		return null
	if not _textures.has(key):
		var path := "res://assets/icons/ui/%s.png" % key
		_textures[key] = load(path) if ResourceLoader.exists(path, "Texture2D") else null
	return _textures[key]


static func draw(canvas: CanvasItem, key: String, center: Vector2, width: float, opacity := 1.0) -> void:
	var icon := texture(key)
	if icon != null:
		var extent := Vector2.ONE * width
		canvas.draw_texture_rect(icon, Rect2(center - extent * 0.5, extent), false, Color(1.0, 1.0, 1.0, opacity))


static func action(text: String) -> String:
	if ACTIONS.has(text):
		return ACTIONS[text]
	for item in ACTION_PREFIXES:
		if text.begins_with(item[0]):
			return item[1]
	return ""


static func set_button(button: Button, key: String, width := 28, trailing := false) -> void:
	button.icon = texture(key)
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER if button.text.is_empty() else (
		HORIZONTAL_ALIGNMENT_RIGHT if trailing else HORIZONTAL_ALIGNMENT_LEFT)
	button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	button.add_theme_constant_override("icon_max_width", width)
	button.add_theme_constant_override("h_separation", 6)
	button.add_theme_color_override("icon_disabled_color", Color(1.0, 1.0, 1.0, 0.42))


static func icon_button(key: String, tip: String, w: float, h: float, width := 30) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(w, h)
	button.focus_mode = Control.FOCUS_NONE
	button.tooltip_text = tip
	set_button(button, key, width)
	return button


static func set_toggle(button: Button, width := 22) -> void:
	set_button(button, "check" if button.button_pressed else "check_off", width)
	button.toggled.connect(func(on: bool) -> void: button.icon = texture("check" if on else "check_off"))


static func set_switch(button: CheckButton) -> void:
	button.add_theme_icon_override("checked", texture("switch_on"))
	button.add_theme_icon_override("unchecked", texture("switch_off"))
	button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
