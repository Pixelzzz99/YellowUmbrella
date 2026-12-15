## Кодовая шкатулка Алисы (§5.5): три колёсика 0–9, верный код 1-4-7. Ошибок — сколько угодно.
extends Closeup

const WHEEL_X := [825.0, 955.0, 1085.0]
const WHEEL_TOP := 520.0
const WHEEL_BOTTOM := 755.0
const WHEEL_HALF := 52.0

var digits := [0, 0, 0]
var _open_t := -1.0


func _init() -> void:
	art = "code_box"


func _build() -> void:
	hint.text = "ЛКМ по колёсику — следующая цифра, ПКМ — предыдущая."


func wheel_at(p: Vector2) -> int:
	for i in WHEEL_X.size():
		var r := Rect2(pt(WHEEL_X[i] - WHEEL_HALF, WHEEL_TOP), Vector2(WHEEL_HALF * 2.0, WHEEL_BOTTOM - WHEEL_TOP))
		if r.has_point(p):
			return i
	return -1


func _click(pos: Vector2, button: int) -> void:
	if _open_t >= 0.0:
		return
	var i := wheel_at(pos)
	if i < 0:
		return
	digits[i] = (digits[i] + (9 if button == MOUSE_BUTTON_RIGHT else 1)) % 10
	if Chapter1Rules.code_ok(digits):
		_open_t = 0.0
		hint.text = "Щёлк. Замок открылся."


func _tick(dt: float) -> void:
	if _open_t >= 0.0:
		_open_t += dt
		if _open_t > 1.2:
			close(true)


func _paint() -> void:
	var hover := wheel_at(VCursor.pos)
	for i in WHEEL_X.size():
		var c := pt(WHEEL_X[i], 0)
		if i == hover and _open_t < 0.0:
			canvas.draw_rect(Rect2(pt(WHEEL_X[i] - WHEEL_HALF, WHEEL_TOP), Vector2(WHEEL_HALF * 2.0, WHEEL_BOTTOM - WHEEL_TOP)), Color(1, 0.9, 0.6, 0.12))
		var col := Color("9fd39a") if _open_t >= 0.0 else Color("2a2118")
		text_at(Vector2(c.x - 60.0, pt(0, 632).y), str(digits[i]), 58, col, 120.0)
