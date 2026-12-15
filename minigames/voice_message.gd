## Мини-игра «Голосовое»: три ползунка частот вытягивают голос Алисы из шума.
## Кассету включить нельзя — через белый шум ничего не услышать (цена самоизоляции).
## За стеной шмыгают — Шкала растёт; при >60% ползунки начинают «ехать».
extends CanvasLayer

signal finished(success: bool)

const BANDS := ["Низкие", "Средние", "Высокие"]
const HOLD_TIME := 1.4
const TARGET := 0.8      # §5.4: ≥ 80% — полная фраза с именем, HeardMax

var message := ""
var _targets: Array[float] = []
var _sliders: Array[HSlider] = []
var _wave: Control
var _text: Label
var _status: Label
var _close_btn: Button
var _quit_btn: Button
var _voice: AudioStreamPlayer
var _static: AudioStreamPlayer
var _clarity := 0.0
var _hold := 0.0
var _done := false
var _seed := 0
var _t := 0.0


func _ready() -> void:
	layer = 80
	GameState.modal = true
	AudioDirector.set_cassette(false)
	AudioDirector.cassette_blocked = "Через белый шум голосовое не услышать."
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in BANDS.size():
		_targets.append(rng.randf_range(0.15, 0.85))
	_build()
	_voice = _player("voice_babble")
	_static = _player("static")


func _exit_tree() -> void:
	GameState.modal = false
	AudioDirector.cassette_blocked = ""


func _player(id: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = AssetLoader.sound(id)
	p.bus = "Dialogue"
	add_child(p)
	p.play()
	return p


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.08, 0.08, 0.96)
	sb.border_color = Color(0.85, 0.75, 0.55, 0.4)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(18)
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(560, 90)
	panel.size = Vector2(800, 900)
	add_child(panel)

	var title := Label.new()
	title.text = "Голосовое от Алисы · 0:14"
	title.position = Vector2(40, 30)
	title.add_theme_font_size_override("font_size", 32)
	panel.add_child(title)

	var hint := Label.new()
	hint.text = "Двигай ползунки, пока шум не уйдёт и голос не станет чистым."
	hint.position = Vector2(40, 80)
	hint.size = Vector2(720, 60)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 22)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	panel.add_child(hint)

	_wave = Control.new()
	_wave.position = Vector2(40, 150)
	_wave.size = Vector2(720, 200)
	_wave.draw.connect(_draw_wave)
	panel.add_child(_wave)

	for i in BANDS.size():
		var l := Label.new()
		l.text = BANDS[i]
		l.position = Vector2(40, 390 + i * 80)
		l.add_theme_font_size_override("font_size", 24)
		panel.add_child(l)
		var s := HSlider.new()
		s.min_value = 0.0
		s.max_value = 1.0
		s.step = 0.005
		s.value = 0.5 if absf(_targets[i] - 0.5) > 0.2 else 0.05
		s.position = Vector2(220, 395 + i * 80)
		s.size = Vector2(540, 40)
		s.focus_mode = Control.FOCUS_NONE
		panel.add_child(s)
		_sliders.append(s)

	_text = Label.new()
	_text.position = Vector2(40, 640)
	_text.size = Vector2(720, 150)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_size_override("font_size", 28)
	_text.add_theme_color_override("font_color", Color("e8b4c4"))
	panel.add_child(_text)

	_status = Label.new()
	_status.position = Vector2(40, 820)
	_status.add_theme_font_size_override("font_size", 22)
	panel.add_child(_status)

	_close_btn = Button.new()
	_close_btn.text = "Дослушать"
	_close_btn.position = Vector2(560, 820)
	_close_btn.size = Vector2(200, 56)
	_close_btn.focus_mode = Control.FOCUS_NONE
	_close_btn.visible = false
	_close_btn.pressed.connect(func(): finished.emit(true); queue_free())
	panel.add_child(_close_btn)

	_quit_btn = Button.new()
	_quit_btn.text = "Отложить"
	_quit_btn.position = Vector2(340, 820)
	_quit_btn.size = Vector2(200, 56)
	_quit_btn.focus_mode = Control.FOCUS_NONE
	_quit_btn.pressed.connect(func(): finished.emit(false); queue_free())
	panel.add_child(_quit_btn)


func clarity() -> float:
	var d := 0.0
	for i in _sliders.size():
		d += absf(_sliders[i].value - _targets[i])
	d /= _sliders.size()
	return clampf(1.0 - d * 2.6, 0.0, 1.0)


func _process(dt: float) -> void:
	_t += dt
	if not _done:
		# UI «ломается»: при сильном раздражении ползунки сами уезжают
		var lvl := Meltdown.level
		if lvl > MeltdownModel.UI_BREAK:
			var j := (lvl - MeltdownModel.UI_BREAK) / 40.0 * 0.12 * dt
			for s in _sliders:
				s.value = clampf(s.value + randf_range(-j, j) * 4.0, 0.0, 1.0)
		_clarity = clarity()
		if _clarity >= TARGET:
			_hold += dt
			if _hold >= HOLD_TIME:
				_finish()
		else:
			_hold = 0.0
	# Триггеры за стеной тоже «съедают» слова
	var heard := _clarity * (1.0 - 0.6 * AudioDirector.loudness())
	_voice.volume_db = linear_to_db(maxf(heard, 0.02))
	_static.volume_db = linear_to_db(maxf(1.0 - _clarity, 0.02)) - 4.0
	if int(_t * 8.0) != _seed:
		_seed = int(_t * 8.0)
		_text.text = SubtitleFilter.filter(message, heard, false, _seed)
	if not _done:
		_status.text = "Чистота сигнала: %d%%" % int(_clarity * 100.0)
	_wave.queue_redraw()


func _finish() -> void:
	_done = true
	_clarity = 1.0
	for s in _sliders:
		s.editable = false
	_status.text = "Голос чистый."
	_status.add_theme_color_override("font_color", Color("9fd39a"))
	_close_btn.visible = true
	_quit_btn.visible = false


func _draw_wave() -> void:
	var w := _wave.size.x
	var h := _wave.size.y
	_wave.draw_rect(Rect2(Vector2.ZERO, _wave.size), Color(0.05, 0.05, 0.05))
	var pts := PackedVector2Array()
	for x in range(0, int(w), 3):
		var fx := float(x)
		var voice := sin(fx * 0.06 + _t * 8.0) * sin(fx * 0.011 + _t * 1.3) * 0.7
		var noise := randf_range(-1.0, 1.0)
		var v := voice * _clarity + noise * (1.0 - _clarity) * 0.9
		pts.append(Vector2(fx, h / 2.0 + v * h * 0.42))
	_wave.draw_polyline(pts, Color("9fd39a").lerp(Color("c06060"), 1.0 - _clarity), 2.0)
