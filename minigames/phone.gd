## Телефон Миры крупным планом (docs/chapter-1-design.md §3.2): список чатов → переписка.
## Интерфейс рисуется поверх пустого экрана closeups/phone.png; тексты — room.json → phone_ui.
## Флаги: phone_checked, danya_read (чат Дани открыт), danya_answered, danya_reply (warm|dry|ignore),
## danya_ignored и Chapter1Rules.danya_reply() — как у прежнего диалога room/phone.
## После закрытия комната смотрит action: "voice" — слушать голосовое, "broken" — файл повреждён.
extends Closeup

const SCREEN := Rect2(756, 114, 404, 770)   # px картинки: стекло экрана
const PAD := 16.0
const BAR_H := 30.0
const HEAD_H := 58.0
const ROW_H := 96.0
const TYPING_TIME := 1.3
const BROKEN_TIME := 1.6
const C_BG := Color("14181e")
const C_BAR := Color("212830")
const C_TEXT := Color("ebe7df")
const C_DIM := Color("8b939c")
const C_IN := Color("2a323c")
const C_OUT := Color("355476")
const C_HOVER := Color(1, 1, 1, 0.06)
const C_ACCENT := Color("5fa8e8")
const C_BAD := Color("e0605a")
const REPLIES := ["warm", "dry", "ignore"]

var action := ""
var view := "list"          # list | alisa | danya
var ui: Dictionary = {}
var _buttons: Array = []    # [[Rect2, Callable]] — пересобираются в каждом _paint
var _typing := 0.0
var _broken := 0.0
var _box := StyleBoxFlat.new()


func _init() -> void:
	art = "phone"


func _build() -> void:
	ui = DialogueManager.file("room").get("phone_ui", {})
	GameState.set_flag("phone_checked")
	_box.set_corner_radius_all(14)


func _tick(dt: float) -> void:
	_typing = maxf(0.0, _typing - dt)
	if _broken > 0.0:
		_broken -= dt
		if _broken <= 0.0:
			action = "broken"
			close(true)
	hint.text = str(ui.get("hint_" + view, ""))


# ---------- действия (их же вызывают тесты) ----------
func open_chat(id: String) -> void:
	view = id
	if id == "danya":
		GameState.set_flag("danya_read")


func back() -> void:
	view = "list"


func has_danya() -> bool:
	return GameState.get_flag("danya_sms")


func play_voice() -> void:
	if _broken > 0.0 or done:
		return
	if GameState.get_flag("dinner_done"):
		_broken = BROKEN_TIME   # сначала показать «Файл повреждён», потом закрыть
	else:
		action = "voice"
		close(true)


func reply(kind: String) -> void:
	if GameState.get_flag("danya_answered") or not kind in REPLIES:
		return
	GameState.set_flag("danya_answered")
	GameState.set_flag("danya_reply", kind)
	if kind == "ignore":
		GameState.set_flag("danya_ignored")
		back()
		return
	GameState.apply_set(Chapter1Rules.danya_reply(kind))
	_typing = TYPING_TIME


func _click(pos: Vector2, button: int) -> void:
	if button == MOUSE_BUTTON_RIGHT and view != "list":
		back()
		return
	if button != MOUSE_BUTTON_LEFT:
		return
	for b in _buttons:
		if b[0].has_point(pos):
			b[1].call()
			return


# ---------- рисование ----------
func _scr() -> Rect2:
	return Rect2(pt(SCREEN.position.x, SCREEN.position.y), SCREEN.size)


func _paint() -> void:
	_buttons.clear()
	var s := _scr()
	canvas.draw_rect(s, C_BG)
	_status_bar(s)
	match view:
		"list": _paint_list(s)
		"alisa": _paint_alisa(s)
		"danya": _paint_danya(s)


func _status_bar(s: Rect2) -> void:
	canvas.draw_rect(Rect2(s.position, Vector2(s.size.x, BAR_H)), Color(0, 0, 0, 0.35))
	_text(s.position + Vector2(PAD, 21), str(ui.get("time", "19:42")), 17, C_TEXT)
	# Батарея почти села — как и всё у Миры.
	var bx := s.end.x - PAD - 34
	canvas.draw_rect(Rect2(bx, s.position.y + 9, 28, 13), C_TEXT, false, 1.5)
	canvas.draw_rect(Rect2(bx + 28, s.position.y + 13, 3, 5), C_TEXT)
	canvas.draw_rect(Rect2(bx + 2, s.position.y + 11, 5, 9), C_BAD)
	_text(Vector2(bx - 46, s.position.y + 21), str(ui.get("battery", "12%")), 16, C_DIM)


func _header(s: Rect2, title: String, with_back: bool) -> float:
	var r := Rect2(s.position + Vector2(0, BAR_H), Vector2(s.size.x, HEAD_H))
	canvas.draw_rect(r, C_BAR)
	if with_back:
		var b := Rect2(r.position, Vector2(r.size.x * 0.6, r.size.y))
		_hover(b)
		_buttons.append([b, back])
		_text(r.position + Vector2(PAD, 39), "‹", 34, C_ACCENT)
		_text(r.position + Vector2(PAD + 30, 37), title, 24, C_TEXT)
	else:
		_text(r.position + Vector2(PAD, 37), title, 24, C_TEXT)
	return r.end.y


func _paint_list(s: Rect2) -> void:
	var y := _header(s, str(ui.get("title", "Сообщения")), false)
	# Память забита: до ужина — предупреждение, после — отчёт автоочистки (голосовое стёрто).
	var cleaned: bool = GameState.get_flag("dinner_done")
	var note := str(ui.get("memory_cleaned" if cleaned else "memory_full", ""))
	if note != "":
		var nr := Rect2(s.position.x, y, s.size.x, 34)
		canvas.draw_rect(nr, Color(C_BAD, 0.16))
		_text(nr.position + Vector2(0, 23), note, 16, C_BAD.lightened(0.25), s.size.x)
		y = nr.end.y
	var rows: Array = []
	if has_danya():
		rows.append(["danya", Color("6b8f5e"), _danya_preview(), not GameState.get_flag("danya_read")])
	var out: Array = ui.get("alisa_out", [])
	rows.append(["alisa", Color("b0607a"), str(ui.get("me", "Я: ")) + (str(out[-1]) if not out.is_empty() else ""), false])
	for row in rows:
		var r := Rect2(s.position.x, y, s.size.x, ROW_H)
		_hover(r)
		var id: String = row[0]
		_buttons.append([r, open_chat.bind(id)])
		var name_: String = str(ui.get(id + "_name", id))
		var c := Vector2(r.position.x + PAD + 30, r.position.y + ROW_H / 2.0)
		canvas.draw_circle(c, 30.0, row[1])
		_text(c + Vector2(-30, 10), name_.left(1), 28, C_TEXT, 60.0)
		var tx := c.x + 46
		var tw := r.end.x - tx - PAD - (34.0 if row[3] else 0.0)
		_text(Vector2(tx, r.position.y + 40), name_, 24, C_TEXT)
		_text(Vector2(tx, r.position.y + 70), _fit(str(row[2]), 18, tw), 18, C_TEXT if row[3] else C_DIM)
		if row[3]:
			var bc := Vector2(r.end.x - PAD - 13, c.y)
			canvas.draw_circle(bc, 13.0, C_ACCENT)
			_text(bc + Vector2(-13, 7), "1", 18, Color.WHITE, 26.0)
		canvas.draw_line(Vector2(tx, r.end.y), Vector2(r.end.x, r.end.y), Color(1, 1, 1, 0.06), 1.0)
		y += ROW_H


func _danya_preview() -> String:
	var kind = GameState.get_flag("danya_reply")
	if kind is String and kind != "ignore":
		return str(ui.get("danya_answers", {}).get(kind, ""))
	return str(ui.get("danya_msg", ""))


func _paint_alisa(s: Rect2) -> void:
	var y := _header(s, str(ui.get("alisa_name", "Алиса")), true) + 14
	_text(Vector2(s.position.x, y + 14), str(ui.get("voice_time", "")), 15, C_DIM, s.size.x)
	y += 28
	# Голосовое: ▶ + «волна» + длительность. Единственное, что осталось от Алисы.
	var vr := Rect2(s.position.x + PAD, y, s.size.x * 0.72, 66)
	_rrect(vr, C_IN)
	if _broken <= 0.0:
		_hover(vr)
		_buttons.append([vr, play_voice])
	var pc := vr.position + Vector2(36, 33)
	var gone: bool = GameState.get_flag("dinner_done")   # автоочистка стёрла файл, пока Мира ужинала
	canvas.draw_circle(pc, 20.0, C_BAD if gone else C_ACCENT)
	canvas.draw_colored_polygon(PackedVector2Array([pc + Vector2(-6, -10), pc + Vector2(-6, 10), pc + Vector2(10, 0)]), C_BG)
	for i in 22:
		var h := 6.0 + absf(sin(i * 1.7) * cos(i * 0.6)) * 26.0
		var x := vr.position.x + 68 + i * 7.0
		canvas.draw_line(Vector2(x, pc.y - h / 2.0), Vector2(x, pc.y + h / 2.0), Color(C_DIM, 0.3 if gone else 1.0), 3.0)
	_text(Vector2(vr.end.x - 52, vr.end.y - 10), str(ui.get("voice_len", "0:14")), 15, C_DIM)
	y = vr.end.y + 6
	if gone:
		var br := _bubble(s, y, str(ui.get("voice_broken", "")), false, Color("3a2224"), C_BAD)
		y = br.end.y + 6
	y += 16
	var out: Array = ui.get("alisa_out", [])
	for m in out:
		y = _bubble(s, y, str(m), true).end.y + 8
	_text(Vector2(s.end.x - PAD - 150, y + 14), str(ui.get("unread", "")), 15, C_DIM, 150.0, HORIZONTAL_ALIGNMENT_RIGHT)
	# Звонила — абонент недоступен: снимает вопрос «почему просто не позвонить».
	y += 40
	_text(Vector2(s.position.x, y + 14), str(ui.get("calls", "")), 15, C_DIM, s.size.x)


func _paint_danya(s: Rect2) -> void:
	var y := _header(s, str(ui.get("danya_name", "Даня")), true) + 14
	_text(Vector2(s.position.x, y + 14), str(ui.get("danya_time", "")), 15, C_DIM, s.size.x)
	y += 28
	y = _bubble(s, y, str(ui.get("danya_msg", "")), false).end.y + 10
	var kind = GameState.get_flag("danya_reply")
	if GameState.get_flag("danya_answered"):
		if kind is String and kind != "ignore":
			y = _bubble(s, y, str(ui.get("replies", {}).get(kind, "")), true).end.y + 10
			if _typing > 0.0:
				var dots := ".".repeat(1 + int(_typing * 4.0) % 3)
				_bubble(s, y, str(ui.get("typing", "печатает")) + dots, false, C_IN, C_DIM)
			else:
				_bubble(s, y, str(ui.get("danya_answers", {}).get(kind, "")), false)
		return
	# Варианты ответа — кнопками снизу экрана.
	var font := canvas.get_theme_default_font()
	var bw := s.size.x - PAD * 2.0
	var by := s.end.y - PAD
	for i in range(REPLIES.size() - 1, -1, -1):
		var k: String = REPLIES[i]
		var t := str(ui.get("replies", {}).get(k, k))
		var th := font.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, bw - 28, 19).y
		var r := Rect2(s.position.x + PAD, by - th - 20, bw, th + 20)
		_rrect(r, Color(C_ACCENT, 0.16 if r.has_point(VCursor.pos) else 0.07))
		_box.bg_color = Color(0, 0, 0, 0)
		_box.border_color = C_ACCENT
		_box.set_border_width_all(2)
		canvas.draw_style_box(_box, r)
		_box.set_border_width_all(0)
		canvas.draw_multiline_string(font, r.position + Vector2(14, 10 + font.get_ascent(19)), t,
			HORIZONTAL_ALIGNMENT_LEFT, bw - 28, 19, -1, C_TEXT)
		_buttons.append([r, reply.bind(k)])
		by = r.position.y - 10
	_text(Vector2(s.position.x + PAD, by - 4), str(ui.get("reply_label", "")), 16, C_DIM)


# ---------- примитивы ----------
## Пузырь сообщения: mine — справа, синий; возвращает его прямоугольник.
func _bubble(s: Rect2, y: float, text: String, mine: bool, col := Color(0, 0, 0, 0), text_col := C_TEXT) -> Rect2:
	var font := canvas.get_theme_default_font()
	var size := 20
	var maxw := s.size.x * 0.78
	var tsz := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, maxw - 26, size)
	var w := minf(maxw, tsz.x + 26)
	var x := s.end.x - PAD - w if mine else s.position.x + PAD
	var r := Rect2(x, y, w, tsz.y + 18)
	_rrect(r, col if col.a > 0.0 else (C_OUT if mine else C_IN))
	canvas.draw_multiline_string(font, Vector2(x + 13, y + 9 + font.get_ascent(size)), text,
		HORIZONTAL_ALIGNMENT_LEFT, maxw - 26, size, -1, text_col)
	return r


func _rrect(r: Rect2, col: Color) -> void:
	_box.bg_color = col
	canvas.draw_style_box(_box, r)


func _hover(r: Rect2) -> void:
	if r.has_point(VCursor.pos):
		canvas.draw_rect(r, C_HOVER)


func _text(pos: Vector2, t: String, size: int, col: Color, width := -1.0,
		align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var font := canvas.get_theme_default_font()
	canvas.draw_string(font, pos, t, align if width > 0.0 else HORIZONTAL_ALIGNMENT_LEFT, width, size, col)


## Обрезать строку под ширину, с многоточием.
func _fit(t: String, size: int, width: float) -> String:
	var font := canvas.get_theme_default_font()
	if font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= width:
		return t
	while t.length() > 1 and font.get_string_size(t + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
		t = t.left(-1)
	return t + "…"
