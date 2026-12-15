## «Дыхание в шкафу» (§5.3): Тихая зона. Круг растёт 3 с (вдох) и сжимается 3 с (выдох).
## Держать ЛКМ/Пробел на вдохе, отпустить на выдохе. 3 цикла → Выносливость 100%, Шкала 0%.
extends Closeup

const PHASE := 3.0
const CYCLES := 3
const GOOD := 0.7          # доля фазы, которую нужно попасть в ритм

var t := 0.0
var cycle := 0
var _good := 0.0           # время «в ритме» в текущей фазе
var _hold_mouse := false


func _init() -> void:
	art = "wardrobe_inside"


func _build() -> void:
	AudioDirector.muffled = true   # звуки квартиры глохнут
	hint.text = "Держи ЛКМ или Пробел, пока круг растёт. Отпусти, когда он сжимается."


func _exit_tree() -> void:
	AudioDirector.muffled = false
	super()


func _click(_pos: Vector2, button: int) -> void:
	if button == MOUSE_BUTTON_LEFT:
		_hold_mouse = true


func _release(button: int) -> void:
	if button == MOUSE_BUTTON_LEFT:
		_hold_mouse = false


func holding() -> bool:
	return _hold_mouse or Input.is_physical_key_pressed(KEY_SPACE)


func inhale() -> bool:
	return fmod(t, PHASE * 2.0) < PHASE


func _tick(dt: float) -> void:
	var was_inhale := inhale()
	t += dt
	if holding() == was_inhale:
		_good += dt
	# Тишина шкафа: Шкала понемногу спадает уже во время упражнения.
	Meltdown.model.level = maxf(0.0, Meltdown.model.level - 3.0 * dt)
	if was_inhale != inhale():
		var ok := _good >= PHASE * GOOD
		_good = 0.0
		if not was_inhale:   # закончился выдох — цикл
			if ok:
				cycle += 1
			hint.text = ("Хорошо. " if ok else "Сбилась. Ещё раз. ") + "Циклов: %d из %d." % [cycle, CYCLES]
			if cycle >= CYCLES:
				Meltdown.rest()
				close(true)


func _paint() -> void:
	var c := Vector2(960, 540)
	var ph := fmod(t, PHASE * 2.0)
	var k := ph / PHASE if ph < PHASE else 2.0 - ph / PHASE
	var r := lerpf(70.0, 230.0, ease(k, -1.6))
	var inh := inhale()
	canvas.draw_circle(c, r + 30.0, Color(0.25, 0.45, 0.8, 0.12))
	canvas.draw_circle(c, r, Color(0.32, 0.55, 0.9, 0.35 if holding() == inh else 0.18))
	canvas.draw_arc(c, r, 0.0, TAU, 64, Color(0.6, 0.78, 1.0, 0.8), 3.0)
	text_at(Vector2(c.x - 200.0, c.y + 12.0), "вдох" if inh else "выдох", 36, Color(0.9, 0.95, 1.0, 0.85), 400.0)
	for i in CYCLES:
		canvas.draw_circle(c + Vector2(-40.0 + i * 40.0, 330.0), 10.0, Color(0.6, 0.78, 1.0) if i < cycle else Color(1, 1, 1, 0.25))
