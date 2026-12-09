class_name SettingsView
extends VBoxContainer
## Общие настройки главного меню и меню мира.

signal changed(key: String, value: Variant)

const HINT_W := 460.0


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	_check("background", "Игра в фоне",
		"Включено — пока вас нет, гаврики работают (до 1 часа). Выключено — игра на паузе, пока вы не вернётесь.")
	_check("sound", "Звуки игры", "Работа гавриков и события колонии.")


func _check(key: String, text: String, hint: String) -> void:
	var c := CheckButton.new()
	c.text = text
	UiIcon.set_switch(c)
	c.button_pressed = bool(Settings.get_value(key))
	c.focus_mode = Control.FOCUS_NONE
	c.add_theme_font_size_override("font_size", 22)
	c.toggled.connect(func(on: bool) -> void: _apply(key, on))
	add_child(c)
	_hint(hint)


func _hint(text: String) -> void:
	var l := Hud._label(text, 16, Hud.MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(HINT_W, 0)
	add_child(l)


func _apply(key: String, value: Variant) -> void:
	Settings.set_value(key, value)
	changed.emit(key, value)
