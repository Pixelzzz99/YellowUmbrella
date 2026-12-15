## Блокнот Миры (Tab): квесты, зацепки, заметки о звуках. Содержимое собирается из флагов.
extends CanvasLayer

var _root: Control
var _body: RichTextLabel


func _ready() -> void:
	layer = 70
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var paper := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("e9dfc8")
	sb.border_color = Color("8a7458")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 18
	paper.add_theme_stylebox_override("panel", sb)
	paper.position = Vector2(420, 80)
	paper.size = Vector2(1080, 920)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(paper)
	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.position = Vector2(60, 40)
	_body.size = Vector2(960, 840)
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_theme_color_override("default_color", Color("3a2e24"))
	_body.add_theme_font_size_override("normal_font_size", 26)
	_body.add_theme_font_size_override("bold_font_size", 30)
	paper.add_child(_body)
	visible = false


func is_open() -> bool:
	return visible


func open() -> void:
	_body.text = compose()
	visible = true
	GameState.modal = true


func close() -> void:
	if not visible:
		return
	visible = false
	GameState.modal = false


func _process(_dt: float) -> void:
	# Пока блокнот открыт, Шкала не стоит на месте: мир не ставится на паузу.
	if visible and Meltdown.level >= MeltdownModel.UI_BREAK:
		_body.position = Vector2(60, 40) + Vector2(randf_range(-2, 2), randf_range(-2, 2))


static func compose() -> String:
	var g := GameState
	var f := func(k): return g.get_flag(k)
	var lines: Array[String] = []
	lines.append("[b]Блокнот Миры[/b]   [color=#8a7458](Tab — закрыть)[/color]\n")

	lines.append("[b]Начало пути[/b]")
	var outcome: String = str(f.call("dinner_outcome")) if f.call("dinner_outcome") else ""
	lines.append(_task("Проверить телефон", f.call("phone_checked")))
	lines.append(_task("Батарейки для плеера", f.call("got_batteries") or f.call("alarm_smashed")))
	lines.append(_task("Фонарик из тумбочки", g.has_item("flashlight") or f.call("fuse_off")))
	lines.append(_task("Пережить ужин", f.call("dinner_done")))
	if f.call("dinner_done"):
		var keys_done: bool = g.has_item("keys") or f.call("keys_taken")
		if Chapter1Rules.uncle_guards(outcome, f.call("fuse_off")) and not keys_done:
			lines.append(_task("Отвлечь дядю Олега от вешалки (щиток в прихожей?)", false))
		lines.append(_task("Взять ключи с вешалки", keys_done))
		lines.append(_task("Выйти к дому Алисы", false))
	else:
		lines.append(_task("Взять ключи с вешалки", false))

	var side: Array[String] = []
	if f.call("faucet_seen"):
		side.append(_task("Тихий кран: тряпка заглушит, гаечный ключ починит", f.call("FaucetFixed")))
	if f.call("danya_sms"):
		side.append(_task("Ответить Дане", f.call("danya_answered")))
	if f.call("box_seen"):
		side.append(_task("Шкатулка Алисы: три цифры", f.call("box_opened")))
	if not side.is_empty():
		lines.append("\n[b]Ещё[/b]")
		lines.append_array(side)

	var clues: Array[String] = []
	if f.call("photo_seen"):
		clues.append("· На нашем фото подпись: «14 июля». День рождения Алисы.")
	if f.call("HeardPark"):
		clues.append("· Алису последний раз видели у парка.")
	if f.call("HeardPolice"):
		clues.append("· Полиция её не ищет: родителям всё равно.")
	if f.call("HeardMax"):
		clues.append("· В голосовом Алиса назвала имя: Макс.")
	elif f.call("voice_tried"):
		clues.append("· Голосовое разобрать до конца не вышло. Там было имя?..")
	if f.call("box_opened"):
		clues.append("· Записка: «Поищи мой дневник под матрасом». У неё дома.")
	if not clues.is_empty():
		lines.append("\n[b]Зацепки[/b]")
		lines.append_array(clues)

	var sounds: Array[String] = []
	if not f.call("got_batteries") and not f.call("alarm_smashed"):
		sounds.append("· Будильник тикает. Не вслушиваться.")
	if f.call("faucet_seen") and not f.call("FaucetFixed"):
		sounds.append("· Кран в ванной: кап… кап… Слышно даже на кухне.")
	sounds.append("· Дядя Олег за едой: чавк, сёрб, ложкой о тарелку.")
	lines.append("\n[b]Звуки[/b]")
	lines.append_array(sounds)
	return "\n".join(lines)


static func _task(text: String, done: bool) -> String:
	return ("[color=#7a8a6a][s]☑ %s[/s][/color]" % text) if done else ("☐ " + text)
