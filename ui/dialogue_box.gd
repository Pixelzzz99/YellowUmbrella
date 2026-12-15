## Окно диалога. Субтитры «в координации со звуком»: при триггере текст туманится и
## обрезается, под Кассетой — «;%:№%:». При Шкале >60% окно дрожит, а варианты
## ответа подменяются срывающимися репликами ("distorted" в JSON).
extends CanvasLayer

const TYPE_SPEED := 45.0
const REFRESH := 0.12
const HEARD_THRESHOLD := 0.6
# Окно ниже и тоньше, чтобы сцена (ноги, персонажи у пола) оставалась видна.
const BOX_TOP := -228.0
const BOX_BOTTOM := -22.0
const CHOICE_ROW := 50.0        # высота строки ответа (40 + отступ 10)

var mode := ""  # "", "line", "choices"
var _root: Control
var _panel: Panel
var _portrait: TextureRect
var _portrait_ph: ColorRect
var _initial: Label
var _name: Label
var _text: Label
var _ghost: Label
var _hint: Label
var _choices_box: VBoxContainer
var _choice_labels: Array[Label] = []
var _choices: Array = []
var _grow := 0.0                # насколько окно выросло вверх, чтобы влезли все ответы
var _distorted_now: Array[bool] = []
var _flee: Array[Vector2] = []   # смещение «вежливых» реплик, убегающих от курсора при Шкале >60%

var _node := {}
var _full := ""
var _typed := 0.0
var _refresh_t := 0.0
var _seed := 0
var _clarity_sum := 0.0
var _clarity_time := 0.0
var _cassette_during := false
var _auto_t := -1.0
var _heard_speech := true   # false — мысли/текст на экране: не искажаются звуком


func _ready() -> void:
	layer = 70
	_build()
	hide_box()


func is_open() -> bool:
	return _root.visible


func _build() -> void:
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	_panel = Panel.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.06, 0.06, 0.74)
	sb.border_color = Color(0.85, 0.75, 0.55, 0.35)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.anchor_left = 0.0
	_panel.anchor_right = 1.0
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = 60
	_panel.offset_right = -60
	_panel.offset_top = BOX_TOP
	_panel.offset_bottom = BOX_BOTTOM
	_root.add_child(_panel)

	_portrait_ph = ColorRect.new()
	_portrait_ph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_ph.position = Vector2(30, 18)
	_portrait_ph.size = Vector2(170, 170)
	_panel.add_child(_portrait_ph)
	_initial = Label.new()
	_initial.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_initial.add_theme_font_size_override("font_size", 96)
	_initial.add_theme_color_override("font_color", Color(0, 0, 0, 0.45))
	_portrait_ph.add_child(_initial)

	_portrait = TextureRect.new()
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	# портрет выступает над рамкой — окно ниже, а лицо крупное
	_portrait.position = Vector2(4, -150)
	_portrait.size = Vector2(270, 350)
	_panel.add_child(_portrait)

	_name = Label.new()
	_name.position = Vector2(300, 12)
	_name.add_theme_font_size_override("font_size", 28)
	_panel.add_child(_name)

	_ghost = _make_text_label()
	_ghost.position += Vector2(5, 3)
	_panel.add_child(_ghost)
	_text = _make_text_label()
	_panel.add_child(_text)

	_hint = Label.new()
	_hint.add_theme_font_size_override("font_size", 18)
	_hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.35))
	_hint.anchor_left = 1.0
	_hint.anchor_right = 1.0
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	_hint.offset_left = -260
	_hint.offset_top = -40
	_hint.offset_right = -24
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_panel.add_child(_hint)

	_choices_box = VBoxContainer.new()
	_choices_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_choices_box.position = Vector2(300, 54)
	_choices_box.add_theme_constant_override("separation", 10)
	_panel.add_child(_choices_box)


func _make_text_label() -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.position = Vector2(300, 54)
	l.size = Vector2(1460, 130)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 30)
	return l


func _apply_speaker(n: Dictionary) -> void:
	var sid: String = n.get("speaker", "system")
	var sp: Dictionary = DialogueManager.speakers.get(sid, {"name": sid, "color": "#cccccc"})
	var col := Color(sp.get("color", "#cccccc"))
	_name.text = sp.get("name", sid)
	_name.add_theme_color_override("font_color", col)
	var thought: bool = sp.get("thought", false)
	_heard_speech = sp.get("heard", true)
	_text.add_theme_color_override("font_color", Color(0.86, 0.82, 0.74) if thought else Color(0.96, 0.93, 0.86))
	var pid: String = sp.get("portrait", "")
	var tex: Texture2D = null
	if pid != "":
		tex = AssetLoader.texture("portraits/%s_%s.png" % [pid, n.get("emotion", "neutral")])
		if tex == null:
			tex = AssetLoader.texture("portraits/%s_neutral.png" % pid)
	_portrait.texture = tex
	_portrait.visible = tex != null
	_portrait_ph.visible = tex == null and sid != "system"
	_portrait_ph.color = col.darkened(0.2)
	_initial.text = _name.text.substr(0, 1)
	var has_portrait := _portrait.visible or _portrait_ph.visible
	var x := 300.0 if has_portrait else 40.0
	_name.position.x = x
	_text.position.x = x
	_ghost.position.x = x + 5
	_choices_box.position.x = x


func show_line(n: Dictionary) -> void:
	mode = "line"
	_node = n
	_full = n.get("text", "")
	_typed = 0.0
	_refresh_t = 0.0
	_clarity_sum = 0.0
	_clarity_time = 0.0
	_cassette_during = false
	_auto_t = float(n.get("auto", -1.0))
	_apply_speaker(n)
	_choices_box.visible = false
	_grow = 0.0
	_text.visible = true
	_hint.text = "" if _auto_t >= 0.0 else "клик — дальше"
	_root.visible = true


func show_choices(n: Dictionary, choices: Array) -> void:
	mode = "choices"
	_node = n
	_choices = choices
	_apply_speaker({"speaker": "mira", "emotion": n.get("emotion", "neutral")})
	_text.visible = false
	_ghost.visible = false
	_choice_labels.clear()
	_distorted_now.clear()
	_flee.clear()
	for h in _choices_box.get_children():
		h.queue_free()
	for c in choices:
		# держатель занимает место в столбце, а сама реплика внутри может «убегать»
		var holder := Control.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.custom_minimum_size = Vector2(1400, 40)
		var l := Label.new()
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_theme_font_size_override("font_size", 30)
		l.text = "— " + c.get("text", "")
		holder.add_child(l)
		_choices_box.add_child(holder)
		_choice_labels.append(l)
		_distorted_now.append(false)
		_flee.append(Vector2.ZERO)
	_choices_box.visible = true
	# 54 — отступ сверху до первого ответа, 40 — место под подсказку снизу
	_grow = maxf(0.0, 54.0 + choices.size() * CHOICE_ROW + 40.0 - (BOX_BOTTOM - BOX_TOP))
	_hint.text = "выбери ответ"
	_root.visible = true


func hide_box() -> void:
	mode = ""
	_root.visible = false


## Текущая слышимость речи: триггеры глушат, сильная гиперфиксация тоже.
func clarity() -> float:
	var c := 1.0 - 0.85 * AudioDirector.loudness()
	c *= 1.0 - clampf((Meltdown.level - 70.0) / 60.0, 0.0, 0.5)
	return clampf(c, 0.0, 1.0)


func _process(dt: float) -> void:
	if not _root.visible:
		return
	var lvl := Meltdown.level
	var amp := maxf(0.0, lvl - MeltdownModel.UI_BREAK) / 40.0 * 14.0
	var dx := randf_range(-amp, amp)
	var dy := randf_range(-amp, amp)
	_panel.offset_left = 60 + dx
	_panel.offset_right = -60 + dx
	_panel.offset_top = BOX_TOP - _grow + dy
	_panel.offset_bottom = BOX_BOTTOM + dy

	if mode == "line":
		_process_line(dt)
	elif mode == "choices":
		_process_choices(dt, lvl)


func _process_line(dt: float) -> void:
	_typed += TYPE_SPEED * dt
	var c := clarity() if _heard_speech else 1.0
	_clarity_sum += c * dt
	_clarity_time += dt
	var cassette := AudioDirector.cassette_on and _heard_speech
	if cassette:
		_cassette_during = true
	_refresh_t -= dt
	if _refresh_t <= 0.0:
		_refresh_t = REFRESH
		_seed += 1
		var shown := SubtitleFilter.filter(_full, c, cassette, _seed)
		_text.text = shown
		_ghost.text = shown
	var n := int(_typed)
	_text.visible_characters = n
	_ghost.visible_characters = n
	_text.modulate.a = lerpf(0.35, 1.0, c)
	_ghost.visible = c < 0.8 and not cassette
	_ghost.modulate.a = (1.0 - c) * 0.35
	# Выносливость <30%: мысли и тексты улик расплываются (двоятся и плывут)
	if not _heard_speech and Meltdown.model.is_low_stamina():
		var tt := Time.get_ticks_msec() / 1000.0
		_ghost.visible = true
		_ghost.modulate.a = 0.5
		_ghost.position.y = _text.position.y + 2.0 + sin(tt * 2.3) * 3.0
		_ghost.position.x = _text.position.x + 6.0 + sin(tt * 1.7) * 5.0
		_text.modulate.a = 0.6 + 0.15 * sin(tt * 3.1)
	else:
		_ghost.position = _text.position + Vector2(5, 3)
	if _auto_t >= 0.0 and _typed >= _full.length():
		_auto_t -= dt
		if _auto_t <= 0.0:
			_advance()


func _process_choices(dt: float, lvl: float) -> void:
	_refresh_t -= dt
	var flick := _refresh_t <= 0.0
	if flick:
		_refresh_t = 0.65   # §5.1: красные варианты подменяют вежливые раз в 0,65 с
	var p := clampf((lvl - MeltdownModel.UI_BREAK) / 30.0, 0.0, 1.0)
	for i in _choice_labels.size():
		var c: Dictionary = _choices[i]
		var l := _choice_labels[i]
		if flick:
			_distorted_now[i] = c.has("distorted") and lvl >= MeltdownModel.UI_BREAK and randf() < p
		var txt: String = c.get("distorted", "") if _distorted_now[i] else c.get("text", "")
		l.text = "— " + txt
		# вежливая реплика «убегает» от курсора: догнать можно, но трудно
		var target := Vector2.ZERO
		if c.has("distorted") and not _distorted_now[i] and lvl >= MeltdownModel.UI_BREAK:
			var home: Vector2 = (l.get_parent() as Control).global_position + l.size * 0.5
			var away: Vector2 = home - VCursor.pos
			var near := 1.0 - clampf(away.length() / 320.0, 0.0, 1.0)
			if near > 0.0:
				var dir: Vector2 = away.normalized() if away.length() > 1.0 else Vector2.RIGHT
				target = dir * (60.0 + 120.0 * p) * near
				target.y = clampf(target.y, -20.0, 20.0)
				target.x = clampf(target.x, -40.0, 220.0)
		_flee[i] = _flee[i].lerp(target, clampf(dt * 6.0, 0.0, 1.0))
		l.position = _flee[i]
		var hovered := l.get_global_rect().has_point(VCursor.pos)
		var col := Color("e0b13a") if hovered else Color(0.96, 0.93, 0.86)
		if _distorted_now[i]:
			col = Color("e05050")
		l.add_theme_color_override("font_color", col)


func handle_click(pos: Vector2) -> void:
	if mode == "line":
		if _auto_t >= 0.0:
			return  # реплики «за столом» не пролистать — их надо вытерпеть
		if _typed < _full.length():
			_typed = _full.length()
		else:
			_advance()
	elif mode == "choices":
		for i in _choice_labels.size():
			if _choice_labels[i].get_global_rect().has_point(pos):
				var c: Dictionary = _choices[i]
				var distorted := _distorted_now[i]
				mode = ""
				DialogueManager.choose(c, distorted)
				return


func _advance() -> void:
	var avg := _clarity_sum / maxf(_clarity_time, 0.001)
	var heard := avg >= HEARD_THRESHOLD and not _cassette_during
	mode = ""
	DialogueManager.advance(heard)
