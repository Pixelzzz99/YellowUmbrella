## Конец Главы 1: итоговые флаги §7 (или плохой финал из шкафа).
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
	art.texture = AssetLoader.texture("portraits/mira_numb.png" if GameState.get_flag("bad_ending") else "portraits/mira_relief.png")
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
	var s := GameState
	var bad: bool = s.get_flag("bad_ending")
	if bad:
		_label(box, "Тихо навсегда", 72, Color("b0102a"))
		_label(box, "Плохой финал · Глава 1", 26, Color(1, 1, 1, 0.5))
		_label(box, "", 10)
		_label(box, "Мира заперлась в шкафу и не вышла ни на стук, ни на крик. Утром тётя вызвала врача. Через неделю Миру увезли в больницу — туда, где всегда тихо и где никто не ищет Алису.", 28, Color(0.9, 0.85, 0.75), true)
		_label(box, "", 10)
	else:
		_label(box, "Конец Главы 1", 72, Color("e0b13a"))
		_label(box, "«Начало пути» · дальше — Глава 2", 26, Color(1, 1, 1, 0.5))
		_label(box, "", 10)
		var f := s.exit_flags()
		var yes := func(v): return "да" if v else "нет"
		var outcome: String = {"A": "А — выдержала", "B1": "Б1 — не сняла наушники", "B2": "Б2 — сорвалась"}.get(str(s.get_flag("dinner_outcome")), "—")
		var danya: String = "тепло" if f.DanyaHasThermos else ("сухо" if f.Branch3_DanyaScore < 0 else "не ответила")
		var lines := [
			"Ужин: %s" % outcome,
			"Семья (Branch1): %+d" % f.Branch1_FamilyScore,
			"Алиса (Branch2): %+d%s" % [f.Branch2_AliceScore, " — фенька и записка у тебя" if f.Branch2_AliceScore > 0 else ""],
			"Даня (Branch3): %+d — ответила %s%s" % [f.Branch3_DanyaScore, danya, ", он возьмёт термос" if f.DanyaHasThermos else ""],
			"Услышала про парк: %s · про полицию: %s" % [yes.call(f.HeardPark), yes.call(f.HeardPolice)],
			"Расшифровала голосовое (Макс): %s" % yes.call(f.HeardMax),
			"Починила кран: %s · заколка: %s" % [yes.call(f.FaucetFixed), yes.call(f.HasHairpin)],
			"Срывов: %d%s" % [f.MeltdownCount, "  (дебафф «Чувство вины»)" if f.Guilt else ""],
		]
		for l in lines:
			_label(box, "· " + l, 28)
		_label(box, "", 10)
		_label(box, "Дождь. Мира выходит из подъезда — к дому Алисы.", 26, Color(0.9, 0.85, 0.75), true)
		_label(box, "", 10)
	var again := Button.new()
	again.text = "В главное меню"
	again.custom_minimum_size = Vector2(360, 64)
	again.focus_mode = Control.FOCUS_NONE
	again.add_theme_font_size_override("font_size", 28)
	again.pressed.connect(func(): SceneRouter.goto("start_menu"))
	box.add_child(again)
	if s.get_flag("chapter1_done") and not s.get_flag("yard_done"):
		box.add_child(_end_button("Дальше: двор (начало Главы 2, черновик)", func(): SceneRouter.goto("yard")))
	box.add_child(_end_button("Выйти из игры", Settings.quit_game))


func _end_button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(360, 64)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 28)
	b.pressed.connect(cb)
	return b


func _label(parent: Control, text: String, size: int, col := Color(0.95, 0.92, 0.85), wrap := false) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(960, 0)
	parent.add_child(l)
