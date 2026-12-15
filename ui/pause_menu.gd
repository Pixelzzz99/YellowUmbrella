## Пауза (Esc): продолжить, Бережный режим, громкость, полный экран, выход в меню / из игры.
extends CanvasLayer

var _root: Control
var _care_btn: Button
var _fs_btn: Button
var _vol: HSlider


func _ready() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = ColorRect.new()
	(_root as ColorRect).color = Color(0, 0, 0, 0.7)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(520, 0)
	box.position = Vector2(960 - 260, 300)
	box.add_theme_constant_override("separation", 18)
	_root.add_child(box)
	var title := Label.new()
	title.text = "Пауза"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 48)
	box.add_child(title)
	box.add_child(_button("Продолжить", close))
	_care_btn = _button("", _toggle_care)
	box.add_child(_care_btn)
	var vl := Label.new()
	vl.text = "Громкость"
	box.add_child(vl)
	_vol = HSlider.new()
	_vol.min_value = 0.0
	_vol.max_value = 1.0
	_vol.step = 0.05
	_vol.value_changed.connect(Settings.set_volume)
	box.add_child(_vol)
	_fs_btn = _button("", func(): Settings.set_fullscreen(not Settings.fullscreen); _refresh())
	box.add_child(_fs_btn)
	box.add_child(_button("В главное меню", _to_menu))
	box.add_child(_button("Выйти из игры", Settings.quit_game))
	_root.visible = false


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 64)
	b.add_theme_font_size_override("font_size", 28)
	b.pressed.connect(cb)
	return b


func is_open() -> bool:
	return _root.visible


func open() -> void:
	_refresh()
	_vol.set_value_no_signal(Settings.master_volume)
	_root.visible = true
	get_tree().paused = true


func close() -> void:
	_root.visible = false
	get_tree().paused = false


func _refresh() -> void:
	_care_btn.text = "Бережный режим: " + ("ВКЛ" if Settings.care_mode else "выкл")
	_fs_btn.text = "Полный экран: " + ("ВКЛ" if Settings.fullscreen else "выкл") + "  (F11)"


func _toggle_care() -> void:
	Settings.set_care_mode(not Settings.care_mode)
	_refresh()


func _to_menu() -> void:
	close()
	SceneRouter.goto("start_menu")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and Overlay.gameplay and not SceneRouter.busy:
		if is_open():
			close()
		else:
			open()
		get_viewport().set_input_as_handled()
