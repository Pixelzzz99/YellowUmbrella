## Конец демо: итоги прохождения и тизер полной версии.
extends Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Overlay.set_gameplay(false)
	GameState.current_location = null
	AudioDirector.set_cassette(false)
	var bg := ColorRect.new()
	bg.color = Color("17141a")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var art := TextureRect.new()
	art.texture = AssetLoader.texture("portraits/mira_relief.png" if GameState.get_flag("confessed_to_danya") else "portraits/mira_numb.png")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.position = Vector2(1180, 120)
	art.size = Vector2(640, 860)
	var soft := ShaderMaterial.new()   # картинка нарисована «в обрез» — растворяем края в фон
	soft.shader = preload("res://fx/soft_edges.gdshader")
	art.material = soft
	add_child(art)

	var box := VBoxContainer.new()
	box.position = Vector2(140, 110)
	box.custom_minimum_size = Vector2(960, 0)
	box.add_theme_constant_override("separation", 14)
	add_child(box)
	_label(box, "Конец демо", 72, Color("e0b13a"))
	_label(box, "Тихий час · вертикальный срез", 26, Color(1, 1, 1, 0.5))
	_label(box, "", 10)

	var s := GameState
	var yes := func(v): return "да" if v else "нет"
	var danya_state := "рассказала" if s.get_flag("confessed_to_danya") else ("сорвалась на него" if s.get_flag("snapped_danya") else "промолчала")
	var lines := [
		"Срывов: %d%s" % [s.meltdowns, "  (дебафф «Чувство вины»)" if s.guilt else ""],
		"Услышала за ужином, что Алиса пропала: %s" % yes.call(s.get_flag("alisa_missing_heard")),
		"Расслышала про чёрную «Приору»: %s" % yes.call(s.get_flag("heard_priora")),
		"Голосовое Алисы восстановлено: %s" % yes.call(s.get_flag("voice_restored")),
		"Даня и твоя особенность: %s" % danya_state,
		"Отношения — тётя: %+d, дядя: %+d, Даня: %+d" % [s.rel.get("aunt", 0), s.rel.get("uncle", 0), s.rel.get("danya", 0)],
		"Улика: зажигалка «М.» — %s" % ("найдена" if s.get_flag("clue_found") else "не найдена"),
	]
	for l in lines:
		_label(box, "· " + l, 28)
	_label(box, "", 10)
	_label(box, "В полной версии: 7 глав, три независимые сюжетные ветки и 27 финалов. И слово, которое Мира однажды узнает о себе: мизофония.", 26, Color(0.9, 0.85, 0.75), true)
	_label(box, "", 10)
	var again := Button.new()
	again.text = "В главное меню"
	again.custom_minimum_size = Vector2(360, 64)
	again.focus_mode = Control.FOCUS_NONE
	again.add_theme_font_size_override("font_size", 28)
	again.pressed.connect(func(): SceneRouter.goto("start_menu"))
	box.add_child(again)


func _label(parent: Control, text: String, size: int, col := Color(0.95, 0.92, 0.85), wrap := false) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(960, 0)
	parent.add_child(l)
