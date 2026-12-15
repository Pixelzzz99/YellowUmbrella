## Чистая модель Шкалы Срыва и Выносливости (без зависимостей от сцены — покрыта тестами).
class_name MeltdownModel
extends RefCounted

const MAX_LEVEL := 100.0
const UI_BREAK := 60.0          # выше — UI дрожит, реплики подменяются
const EXTREME := 85.0           # крайние действия: «Разбить», опасный вариант у шкафа
const LOW_STAMINA := 30.0       # ниже — триггеры действуют вдвое сильнее
const MASK_FACTOR := 0.25       # Маска при NPC: прирост ×0.25 (−75%)
const LOW_STAMINA_FACTOR := 2.0
const DECAY := 2.5              # спад в тишине, %/с
const CASSETTE_DECAY := 12.0    # спад под белым шумом, %/с
const MASK_DRAIN := 6.0         # расход Выносливости при зажатой Маске, ед/с

var level := 0.0
var stamina := 100.0
var max_stamina := 100.0


## Шаг симуляции. intensity — сумма интенсивностей слышимых триггеров (%/с).
## Возвращает события шага: meltdown, crossed_up, crossed_down.
func tick(dt: float, intensity: float, mask_held: bool, npcs_present: bool, cassette_on: bool) -> Dictionary:
	var prev := level
	var masking := mask_held and stamina > 0.0
	if masking:
		stamina = maxf(0.0, stamina - MASK_DRAIN * dt)
	# Выносливость сама не возвращается — только в «Тихих зонах» (Meltdown.rest()).

	var gain := 0.0 if cassette_on else intensity
	if gain > 0.0:
		if masking and npcs_present:
			gain *= MASK_FACTOR
		if stamina < LOW_STAMINA:
			gain *= LOW_STAMINA_FACTOR
		level += gain * dt
	else:
		level -= (CASSETTE_DECAY if cassette_on else DECAY) * dt
	level = clampf(level, 0.0, MAX_LEVEL)

	return {
		"meltdown": level >= MAX_LEVEL and prev < MAX_LEVEL,
		"crossed_up": prev < UI_BREAK and level >= UI_BREAK,
		"crossed_down": prev >= UI_BREAK and level < UI_BREAK,
	}


## Мгновенный скачок Шкалы (красная реплика, грохот). true — Шкала дошла до 100.
func bump(amount: float) -> bool:
	var prev := level
	level = clampf(level + amount, 0.0, MAX_LEVEL)
	return level >= MAX_LEVEL and prev < MAX_LEVEL


func is_low_stamina() -> bool:
	return stamina < LOW_STAMINA


func set_max_stamina(value: float) -> void:
	max_stamina = value
	stamina = minf(stamina, max_stamina)
