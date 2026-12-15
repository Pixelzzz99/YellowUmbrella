## Стартовый экран: обязательный выбор звукового режима (Бережный / обычный), громкость, интро.
extends Control

var _start_btn: Button
var _care_btn: Button
var _normal_btn: Button
var _chosen := false
var _menu: Control
var _intro: Label
var _intro_lines := [
	"Мне четырнадцать. Я живу у тёти Леры и дяди Олега.",
	"Некоторые звуки для меня — как гвоздь по стеклу. Чавканье. Прихлёбывание. Щелчки.",
	"Тётя говорит, это придурь. Я не знаю, как это называется.",
	"Знала только Алиса. А Алиса второй день не отвечает.",
]
var _intro_i := -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Overlay.set_gameplay(false)
	AudioDirector.stop_loops()
	AudioDirector.play_music("music_drone")
	GameState.current_location = null
	var bg := ColorRect.new()
	bg.color = Color("17141a")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var art := TextureRect.new()
	art.texture = AssetLoader.texture("portraits/mira_panic_closeup.png")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.position = Vector2(1080, 60)
	art.size = Vector2(760, 1020)
	art.modulate = Color(1, 1, 1, 0.85)
	var soft := ShaderMaterial.new()   # картинка нарисована «в обрез» — растворяем края в фон
	soft.shader = preload("res://fx/soft_edges.gdshader")
	art.material = soft
	add_child(art)
	_build_menu()
	_intro = Label.new()
	_intro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intro.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_intro.add_theme_font_size_override("font_size", 38)
	_intro.visible = false
	add_child(_intro)
	var more := Label.new()
	more.text = "клик — дальше"
	more.add_theme_font_size_override("font_size", 22)
	more.add_theme_color_override("font_color", Color(1, 1, 1, 0.35))
	more.position = Vector2(1680, 1010)
	_intro.add_child(more)


func _build_menu() -> void:
	_menu = VBoxContainer.new()
	_menu.position = Vector2(140, 150)
	_menu.custom_minimum_size = Vector2(820, 0)
	_menu.add_theme_constant_override("separation", 16)
	add_child(_menu)
	var title := Label.new()
	title.text = "ТИХИЙ ЧАС"
	title.add_theme_font_size_override("font_size", 96)
	title.add_theme_color_override("font_color", Color("e0b13a"))
	_menu.add_child(title)
	var sub := Label.new()
	sub.text = "демо · вертикальный срез"
	sub.add_theme_font_size_override("font_size", 28)
	sub.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	_menu.add_child(sub)
	_menu.add_child(_spacer(30))
	var q := Label.new()
	q.text = "Игра про мизофонию — непереносимость бытовых звуков (чавканье, шмыганье, щелчки). Если такие звуки неприятны вам самим, выберите Бережный режим: они заменятся мягкими синтезаторными импульсами и визуальными волнами."
	q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	q.custom_minimum_size = Vector2(820, 0)
	q.add_theme_font_size_override("font_size", 24)
	_menu.add_child(q)
	_care_btn = _button("Бережный режим", func(): _choose(true))
	_normal_btn = _button("Натуралистичный звук", func(): _choose(false))
	_menu.add_child(_care_btn)
	_menu.add_child(_normal_btn)
	var vl := Label.new()
	vl.text = "Громкость"
	_menu.add_child(vl)
	var vol := HSlider.new()
	vol.min_value = 0.0
	vol.max_value = 1.0
	vol.step = 0.05
	vol.value = Settings.master_volume
	vol.focus_mode = Control.FOCUS_NONE
	vol.value_changed.connect(Settings.set_volume)
	_menu.add_child(vol)
	_menu.add_child(_spacer(20))
	_start_btn = _button("Начать", _begin)
	_start_btn.disabled = true
	_menu.add_child(_start_btn)
	_menu.add_child(_button("Выйти из игры", Settings.quit_game))
	var hint := Label.new()
	hint.text = "ЛКМ — идти/действовать · ПРОБЕЛ/ПКМ (держать) — Маска · E — плеер · Q — инвентарь · TAB — блокнот · ESC — пауза · F11 — полный экран"
	hint.add_theme_font_size_override("font_size", 20)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
	_menu.add_child(hint)


func _spacer(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.toggle_mode = false
	b.custom_minimum_size = Vector2(0, 64)
	b.add_theme_font_size_override("font_size", 28)
	b.pressed.connect(cb)
	return b


func _choose(care: bool) -> void:
	Settings.set_care_mode(care)
	_chosen = true
	_start_btn.disabled = false
	_care_btn.text = ("● " if care else "") + "Бережный режим"
	_normal_btn.text = ("" if care else "● ") + "Натуралистичный звук"


func _begin() -> void:
	if not _chosen:
		return
	GameState.reset()
	Meltdown.reset(Chapter1Rules.START_OVERLOAD)
	_menu.visible = false
	_intro.visible = true
	_next_intro()


func _next_intro() -> void:
	_intro_i += 1
	if _intro_i >= _intro_lines.size():
		SceneRouter.goto("room")
		return
	_intro.text = _intro_lines[_intro_i]
	_intro.modulate.a = 0.0
	create_tween().tween_property(_intro, "modulate:a", 1.0, 0.8)


## _input, а не _unhandled_input: фон и меню — Control-узлы, они «съедают» клики раньше.
func _input(event: InputEvent) -> void:
	if not _intro.visible or _intro_i >= _intro_lines.size():
		return
	var mouse: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	var key: bool = event is InputEventKey and event.pressed and not event.echo \
		and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_RIGHT]
	if mouse or key:
		get_viewport().set_input_as_handled()
		_next_intro()
