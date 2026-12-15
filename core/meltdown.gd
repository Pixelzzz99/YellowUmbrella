## Автозагрузка Шкалы Срыва: кормит MeltdownModel данными из аудио и ввода,
## считает силу Изнанки (underside) для визуала.
extends Node

signal meltdown_triggered
signal threshold_crossed(up: bool)

var model := MeltdownModel.new()
var enabled := false
var locked := false        # после Срыва, пока локация не отыграет последствия
var underside := 0.0       # 0..1 — сила сдвига в кошмар
var _pulse := 0.0

var level: float:
	get: return model.level
var stamina: float:
	get: return model.stamina
var max_stamina: float:
	get: return model.max_stamina


func _ready() -> void:
	AudioDirector.trigger_fired.connect(_on_trigger_fired)


func reset(start_level := 0.0) -> void:
	model = MeltdownModel.new()
	model.level = start_level
	underside = 0.0
	_pulse = 0.0
	locked = false


func mask_held() -> bool:
	return enabled and not locked and not GameState.modal and Input.is_action_pressed("mask")


func mask_effective() -> bool:
	return mask_held() and GameState.npcs_present and model.stamina > 0.0


func apply_guilt() -> void:
	model.set_max_stamina(75.0)


func recover(to_level: float = 35.0) -> void:
	model.level = to_level
	locked = false


## Скачок Шкалы из сюжета. Доход до 100% запускает Срыв, как и от триггеров.
func bump(amount: float) -> void:
	var prev := model.level
	var hit := model.bump(amount)
	if prev < MeltdownModel.UI_BREAK and model.level >= MeltdownModel.UI_BREAK:
		threshold_crossed.emit(true)
	elif prev >= MeltdownModel.UI_BREAK and model.level < MeltdownModel.UI_BREAK:
		threshold_crossed.emit(false)
	if hit and enabled and not locked:
		locked = true
		meltdown_triggered.emit()


func add_stamina(amount: float) -> void:
	model.stamina = minf(model.max_stamina, model.stamina + amount)


func rest() -> void:
	model.level = 0.0
	model.stamina = model.max_stamina


func _process(dt: float) -> void:
	if enabled and not locked:
		var r := model.tick(dt, AudioDirector.intensity(), mask_held(), GameState.npcs_present, AudioDirector.cassette_on)
		if r.crossed_up:
			threshold_crossed.emit(true)
		elif r.crossed_down:
			threshold_crossed.emit(false)
		if r.meltdown:
			locked = true
			meltdown_triggered.emit()
	_pulse = maxf(0.0, _pulse - dt * 0.7)
	var sustained := smoothstep(45.0, 95.0, model.level) if enabled else 0.0
	underside = clampf(maxf(sustained, _pulse), 0.0, 1.0)


## Контакт с триггером при уже поднятой Шкале — непроизвольный «сдвиг» в Изнанку.
func _on_trigger_fired(_src: Node) -> void:
	if enabled and model.level > 30.0:
		_pulse = maxf(_pulse, 0.2 + model.level / 160.0)
