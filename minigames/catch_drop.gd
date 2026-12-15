## «Поймай каплю» (§5.2): 15 с, три оборота гаечным ключом по часовой на вентиле.
## Каждая капля включает сильный Магнит к сливу. В наушниках звука нет, Магнит — 50%.
extends Closeup

const TIME := 15.0
const TURNS := 3
const VALVE := Vector2(965.0, 140.0)
const VALVE_R := 190.0
const SPOUT := Vector2(962.0, 760.0)
const DRAIN := Vector2(965.0, 985.0)
const PULL_TIME := 0.75

var time_left := TIME
var turns := 0
var _angle_acc := 0.0
var _last_angle := 0.0
var _holding := false
var _drop_t := 0.0          # до следующей капли
var _fall := -1.0           # 0..1 — капля летит
var _pull_t := 0.0
var _retry_t := -1.0
var _magnet: MisokinesisSource
var _sfx: AudioStreamPlayer


func _init() -> void:
	art = "faucet"


func _build() -> void:
	_magnet = MisokinesisSource.new()
	_magnet.position = pt(DRAIN.x, DRAIN.y)
	_magnet.radius = 1500.0
	_magnet.swirl = 0.0
	_magnet.draw_visual = false
	_magnet.in_modal = true
	_magnet.active = false
	var holder := Node2D.new()
	add_child(holder)
	holder.add_child(_magnet)
	_sfx = AudioStreamPlayer.new()
	_sfx.bus = "Triggers"
	_sfx.stream = AudioDirector.trigger_stream("drip")
	add_child(_sfx)
	_drop_t = 1.0
	_update_hint()


func _update_hint() -> void:
	hint.text = "Зажми ЛКМ на вентиле и крути по часовой: %d из %d. Осталось %d с." % [turns, TURNS, int(ceilf(time_left))]


func _click(pos: Vector2, button: int) -> void:
	if button != MOUSE_BUTTON_LEFT or _retry_t >= 0.0:
		return
	if pos.distance_to(pt(VALVE.x, VALVE.y)) <= VALVE_R:
		_holding = true
		_last_angle = (pos - pt(VALVE.x, VALVE.y)).angle()


func _release(button: int) -> void:
	if button == MOUSE_BUTTON_LEFT:
		_holding = false


func _tick(dt: float) -> void:
	if _retry_t >= 0.0:
		_retry_t += dt
		if _retry_t > 1.5:
			_retry_t = -1.0
			time_left = TIME
			turns = 0
			_angle_acc = 0.0
			_update_hint()
		return
	time_left -= dt
	_drops(dt)
	if _holding:
		var c := pt(VALVE.x, VALVE.y)
		var p := VCursor.pos
		if p.distance_to(c) > VALVE_R * 1.25:
			_holding = false   # капля сдёрнула курсор — ключ соскочил
		else:
			var a := (p - c).angle()
			var d := wrapf(a - _last_angle, -PI, PI)
			_last_angle = a
			if d > 0.0:          # экранная ось y вниз: рост угла — по часовой
				_angle_acc += d
			if _angle_acc >= TAU:
				_angle_acc -= TAU
				turns += 1
				if turns >= TURNS:
					hint.text = "Вентиль затянут. Тишина."
					_magnet.active = false
					close.call_deferred(true)
					return
	if time_left <= 0.0:
		hint.text = "Не успела. Ещё раз…"
		_holding = false
		_retry_t = 0.0
		return
	_update_hint()


func _drops(dt: float) -> void:
	_pull_t = maxf(0.0, _pull_t - dt)
	_magnet.active = _pull_t > 0.0
	_magnet.strength = 0.9 * (0.5 if AudioDirector.cassette_on else 1.0)
	if _fall >= 0.0:
		_fall += dt / 0.35
		if _fall >= 1.0:
			_fall = -1.0
			_pull_t = PULL_TIME
			if not AudioDirector.cassette_on:
				_sfx.play()
			AudioDirector.trigger_fired.emit(self)
	else:
		_drop_t -= dt
		if _drop_t <= 0.0:
			_fall = 0.0
			_drop_t = randf_range(1.3, 2.0)


func _paint() -> void:
	var c := pt(VALVE.x, VALVE.y)
	var col := Color(1, 0.85, 0.4, 0.5 if _holding else 0.22)
	canvas.draw_arc(c, VALVE_R * 0.8, 0.0, TAU, 48, col, 3.0)
	var prog := _angle_acc / TAU
	if prog > 0.0:
		canvas.draw_arc(c, VALVE_R * 0.8, -PI / 2.0, -PI / 2.0 + TAU * prog, 48, Color("e0b13a"), 7.0)
	for i in TURNS:
		canvas.draw_circle(c + Vector2(-30.0 + i * 30.0, VALVE_R * 0.8 + 26.0), 9.0, Color("e0b13a") if i < turns else Color(1, 1, 1, 0.3))
	if _fall >= 0.0:
		var p := pt(SPOUT.x, SPOUT.y).lerp(pt(DRAIN.x, DRAIN.y - 30.0), _fall * _fall)
		var under := Meltdown.underside > 0.3
		if under:   # в Изнанке капли — падающие стеклянные иглы
			canvas.draw_line(p - Vector2(0, 40), p + Vector2(0, 12), Color(0.85, 0.95, 1.0, 0.9), 3.0)
		else:
			canvas.draw_circle(p, 9.0, Color(0.85, 0.92, 0.98, 0.85))
	if _pull_t > 0.0:
		var d := pt(DRAIN.x, DRAIN.y)
		canvas.draw_arc(d, 40.0 + (PULL_TIME - _pull_t) * 160.0, 0.0, TAU, 40, Color(0.7, 0.85, 1.0, _pull_t / PULL_TIME * 0.6), 3.0)
	var bar := Rect2(Vector2(80, 940), Vector2(600, 14))
	canvas.draw_rect(bar, Color(0, 0, 0, 0.6))
	canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(time_left / TIME, 0.0, 1.0), bar.size.y)), Color("8fa9c4"))
