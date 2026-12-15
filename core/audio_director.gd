## Аудио: шины, динамический микс (триггер выдвигается вперёд, остальное глушится),
## Бережный режим (подмена потоков) и Кассета Белого Шума.
extends Node

signal cassette_changed(on: bool)
signal trigger_fired(source: Node)
signal toast(text: String)

const BUSES := ["Music", "Ambience", "Dialogue", "Triggers", "WhiteNoise"]

var cassette_on := false
var muffled := false         # Тихая зона (шкаф): мир глохнет без белого шума
var cassette_blocked := ""   # непустая строка — причина, почему сейчас нельзя
var sources: Array = []      # активные TriggerSource

var _music: AudioStreamPlayer
var _amb: AudioStreamPlayer
var _noise: AudioStreamPlayer
var _loud := 0.0
var _music_id := ""
var _amb_id := ""


func _ready() -> void:
	for b in BUSES:
		if AudioServer.get_bus_index(b) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, b)
			AudioServer.set_bus_send(idx, "Master")
	_music = _player("Music", -12.0)
	_amb = _player("Ambience", -6.0)
	_noise = _player("WhiteNoise", -8.0)
	_noise.stream = AssetLoader.sound("white_noise")


func _player(bus: String, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	p.volume_db = db
	add_child(p)
	return p


func register(src: Node) -> void:
	if src not in sources:
		sources.append(src)


func unregister(src: Node) -> void:
	sources.erase(src)


## Сумма вклада слышимых триггеров в Шкалу, %/с.
func intensity() -> float:
	var sum := 0.0
	for s in sources:
		sum += s.contribution()
	return sum


## Насколько громко сейчас звучит триггер (0..1), сглажено — для субтитров и микса.
func loudness() -> float:
	return _loud


func trigger_stream(id: String) -> AudioStream:
	if Settings.care_mode:
		var care := AssetLoader.sound_or_null("care_" + id)
		return care if care else AssetLoader.sound("care_pulse")
	return AssetLoader.sound(id)


func play_music(id: String) -> void:
	if id == _music_id and _music.playing:
		return
	_music_id = id
	_music.stream = AssetLoader.sound(id)
	_music.play()


func play_ambience(id: String) -> void:
	if id == _amb_id and _amb.playing:
		return
	_amb_id = id
	_amb.stream = AssetLoader.sound(id)
	_amb.play()


func stop_loops() -> void:
	_music.stop()
	_amb.stop()
	_music_id = ""
	_amb_id = ""


func toggle_cassette() -> void:
	if cassette_on:
		set_cassette(false)
		return
	if cassette_blocked != "":
		toast.emit(cassette_blocked)
		return
	if GameState.battery <= 0.0:
		toast.emit("Батарейки сели.")
		return
	set_cassette(true)


func set_cassette(on: bool) -> void:
	if on == cassette_on:
		return
	cassette_on = on
	if on:
		_noise.play()
	else:
		_noise.stop()
	cassette_changed.emit(on)


func _process(dt: float) -> void:
	if cassette_on:
		GameState.battery -= Chapter1Rules.BATTERY_DRAIN * dt
		if GameState.battery <= 0.0:
			GameState.battery = 0.0
			set_cassette(false)
			toast.emit("Батарейки сели.")
	var target := 0.0
	for s in sources:
		target = maxf(target, s.loudness())
	var rate := 14.0 if target > _loud else 2.5
	_loud = move_toward(_loud, target, rate * dt)

	var duck := -14.0 * _loud
	var quiet := cassette_on or muffled
	_bus("Music", -40.0 if quiet else duck, dt)
	_bus("Ambience", -40.0 if quiet else duck, dt)
	_bus("Dialogue", -40.0 if cassette_on else duck * 0.5, dt)
	_bus("Triggers", -45.0 if quiet else 3.0 * _loud, dt)
	_bus("WhiteNoise", 0.0 if cassette_on else -80.0, dt)


func _bus(name: String, target_db: float, dt: float) -> void:
	var idx := AudioServer.get_bus_index(name)
	var cur := AudioServer.get_bus_volume_db(idx)
	AudioServer.set_bus_volume_db(idx, lerpf(cur, target_db, 1.0 - exp(-10.0 * dt)))
