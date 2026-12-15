## Настройки игрока (Бережный режим, громкость) + регистрация управления и шрифта.
extends Node

signal changed

const PATH := "user://settings.cfg"

var care_mode := false
var master_volume := 0.8
var fullscreen := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	_setup_font()
	load_settings()
	apply()
	apply_window()
	# На macOS имя проекта латинское (кириллица в именах файлов ломает подпись .app) —
	# русское название окна выставляем сами.
	DisplayServer.window_set_title("Тихий час — демо")


func set_care_mode(on: bool) -> void:
	care_mode = on
	save_settings()
	changed.emit()


func set_fullscreen(on: bool) -> void:
	fullscreen = on
	apply_window()
	save_settings()
	changed.emit()


## Тестовые прогоны (-s script) окно не трогают — иначе скриншот-тест разворачивает экран.
func apply_window() -> void:
	var args := OS.get_cmdline_args()
	if DisplayServer.get_name() == "headless" or "-s" in args or "--script" in args:
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)


## Нормальный выход: сохранить настройки и закрыть игру.
func quit_game() -> void:
	save_settings()
	get_tree().quit()


## F11 или Alt/Cmd+Enter — переключить полноэкранный режим из любого места.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k: Key = event.physical_keycode
		if k == KEY_F11 or (k == KEY_ENTER and (event.alt_pressed or event.meta_pressed)):
			set_fullscreen(not fullscreen)
			get_viewport().set_input_as_handled()


func set_volume(v: float) -> void:
	master_volume = clampf(v, 0.0, 1.0)
	apply()
	save_settings()


func apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(master_volume, 0.0001)))
	changed.emit()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		care_mode = cfg.get_value("audio", "care_mode", false)
		master_volume = cfg.get_value("audio", "volume", 0.8)
		fullscreen = cfg.get_value("video", "fullscreen", true)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "care_mode", care_mode)
	cfg.set_value("audio", "volume", master_volume)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.save(PATH)


func _setup_input() -> void:
	_action("mask", [_key(KEY_SPACE), _mouse(MOUSE_BUTTON_RIGHT)])
	_action("cassette", [_key(KEY_E)])       # плеер с белым шумом
	_action("notebook", [_key(KEY_TAB)])
	_action("inventory", [_key(KEY_Q)])
	_action("pause", [_key(KEY_ESCAPE)])


func _action(name: String, events: Array) -> void:
	if not InputMap.has_action(name):
		InputMap.add_action(name)
	for e in events:
		InputMap.action_add_event(name, e)


func _key(k: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = k
	return e


func _mouse(b: MouseButton) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = b
	return e


func _setup_font() -> void:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["PT Serif", "Georgia", "Times New Roman", "serif"])
	ThemeDB.fallback_font = f
	ThemeDB.fallback_font_size = 26
