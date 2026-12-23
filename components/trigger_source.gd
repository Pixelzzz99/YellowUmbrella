## Источник звукового триггера (чавканье, прихлёбывание, щелчки...).
## Срабатывает по случайному расписанию; пока звук звучит и слышен — кормит Шкалу Срыва.
## Визуально — концентрические волны (в Бережном режиме — яркие, заменяют звук).
class_name TriggerSource
extends Node2D

var trigger_id := ""
var intensity := 10.0          # %/с к Шкале, пока звучит и Мира рядом
var radius := 0.0              # 0 — слышно во всей комнате
var interval := Vector2(1.5, 3.0)
var active := false
var visual: GameCharacter      # кого «деформировать» при звуке
var volume_db := 0.0:          # громкость проигрывания (через стену — тише)
	set(v):
		volume_db = v
		if _player:
			_player.volume_db = v
var continuous := false        # фоновый звук (тиканье): кормит Шкалу всё время, пока active
var sound_id := ""             # звук; по умолчанию = trigger_id
var sound_pool: Array[String] = []   # случайный звук на каждое срабатывание (чавк/сёрб/дзинь)
var last_sound := ""
var factor := 1.0              # ослабление (тряпка на кране, стена)
var rings := true              # рисовать волны (за стеной — не видно)

var _player: AudioStreamPlayer2D
var _timer := 0.0
var _sounding := 0.0
var _paused_for := 0.0
var _rings: Array[float] = []


func setup(id: String, intensity_: float, radius_: float, interval_: Vector2) -> TriggerSource:
	trigger_id = id
	intensity = intensity_
	radius = radius_
	interval = interval_
	return self


func _ready() -> void:
	z_index = 5
	_player = AudioStreamPlayer2D.new()
	_player.bus = "Triggers"
	_player.max_distance = 4000.0
	_player.attenuation = 0.6
	_player.volume_db = volume_db
	add_child(_player)
	AudioDirector.register(self)


func _exit_tree() -> void:
	AudioDirector.unregister(self)


func start() -> void:
	active = true
	_timer = randf_range(0.2, 0.8)


func stop() -> void:
	active = false
	_sounding = 0.0


func pause_for(seconds: float) -> void:
	_paused_for = seconds
	_sounding = 0.0


func fire() -> void:
	last_sound = sound_pool.pick_random() if not sound_pool.is_empty() else (sound_id if sound_id != "" else trigger_id)
	var stream := AudioDirector.trigger_stream(last_sound)
	_player.stream = stream
	_player.play()
	_sounding = stream.get_length()
	if rings:
		_rings.append(0.0)
	if visual:
		visual.pulse = 1.0
	AudioDirector.trigger_fired.emit(self)


## Звук срабатывания ещё играет.
func is_sounding() -> bool:
	return active and _sounding > 0.0


## 0..1 — насколько громко триггер сейчас звучит для Миры.
func audible() -> float:
	if not is_inside_tree() or (continuous and not active) or (not continuous and _sounding <= 0.0):
		return 0.0
	if radius <= 0.0:
		return 1.0
	return clampf(1.0 - global_position.distance_to(GameState.player_pos) / radius, 0.0, 1.0)


## Громкость для микса и разборчивости речи: фоновый звук мешает только в момент щелчка.
func loudness() -> float:
	if continuous and _sounding <= 0.0:
		return 0.0
	return audible() * factor


func contribution() -> float:
	return intensity * factor * audible()


func _process(dt: float) -> void:
	_sounding = maxf(0.0, _sounding - dt)
	if _paused_for > 0.0:
		_paused_for -= dt
	elif active:
		_timer -= dt
		if _timer <= 0.0:
			fire()
			_timer = _sounding + randf_range(interval.x, interval.y)
	for i in range(_rings.size() - 1, -1, -1):
		_rings[i] += dt
		if _rings[i] > 1.4:
			_rings.remove_at(i)
	queue_redraw()


func _draw() -> void:
	var care := Settings.care_mode
	for t in _rings:
		var k := t / 1.4
		for j in 3:
			var r := 30.0 + (k * 260.0) + j * 22.0
			var a := (1.0 - k) * (0.85 if care else 0.35) * (1.0 - j * 0.25)
			var col := Color(0.55, 0.85, 0.95, a) if care else Color(0.12, 0.05, 0.05, a)
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, col, 3.0 if care else 2.0)
