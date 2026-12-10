class_name SettingsView
extends VBoxContainer
## Общие настройки главного меню и меню мира.

signal changed(key: String, value: Variant)

const HINT_W := 460.0


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	add_child(Hud._label("Прогресс в отсутствие", 22, Color.WHITE))
	var durations := HBoxContainer.new()
	durations.add_theme_constant_override("separation", 8)
	add_child(durations)
	var group := ButtonGroup.new()
	var selected := Settings.background_minutes()
	for minutes in Settings.BACKGROUND_MINUTES:
		var button := Button.new()
		button.text = "Выкл." if minutes == 0 else "%d мин" % minutes
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = minutes == selected
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size.y = 48
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_apply.bind("background_minutes", minutes))
		durations.add_child(button)
	_hint("10, 20 и 30 минут — это примерно 1, 2 и 3 игровых месяца соответственно. Позаботьтесь, чтобы у гавриков хватило еды на это время.")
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
