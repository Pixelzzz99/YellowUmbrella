## Процедурные звуки-заглушки. Как только в res://assets/sfx|music появится файл
## с тем же id, AssetLoader возьмёт его вместо синтеза.
class_name Synth
extends RefCounted

const RATE := 22050


static func make(id: String) -> AudioStreamWAV:
	match id:
		"chew": return _chew()
		"slurp": return _slurp()
		"sniff": return _sniff()
		"pen_click": return _pen_click()
		"throat_clear": return _throat_clear()
		"care_pulse": return _care_pulse()
		"white_noise": return _white_noise()
		"amb_kitchen": return _amb_hum()
		"amb_room": return _amb_room()
		"amb_yard": return _amb_wind()
		"music_drone": return _drone()
		"voice_babble": return _babble()
		"static": return _static()
		"tick": return _tick()
		"drip": return _drip()
		"tsk": return _tsk()
		"clink": return _clink()
	push_warning("Synth: нет генератора для '%s', тишина" % id)
	return _to_wav(PackedFloat32Array([0.0]))


static func _to_wav(s: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(s.size() * 2)
	for i in s.size():
		data.encode_s16(i * 2, int(clampf(s[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = s.size()
	return wav


static func _buf(seconds: float) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(int(seconds * RATE))
	return s


static func _env(t: float, attack: float, decay: float) -> float:
	if t < 0.0:
		return 0.0
	if t < attack:
		return t / attack
	return exp(-(t - attack) / decay)


## Влажное чавканье: два «укуса» из отфильтрованного шума + низкий шлепок + щелчок языка.
static func _chew() -> AudioStreamWAV:
	var s := _buf(0.9)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var lp := 0.0
	for i in s.size():
		var t := float(i) / RATE
		var v := 0.0
		for start in [0.0, 0.42]:
			var lt: float = t - start
			var e := _env(lt, 0.015, 0.12)
			lp += 0.18 * (rng.randf_range(-1, 1) - lp)
			v += lp * e * 1.6
			v += sin(TAU * 140.0 * lt) * _env(lt, 0.005, 0.05) * 0.5
			var smack := _env(lt - 0.11, 0.001, 0.008)
			v += rng.randf_range(-1, 1) * smack * 0.7
		s[i] = v * 0.8
	return _to_wav(s)


## Прихлёбывание: шум с «плывущей» модуляцией и бульканьем.
static func _slurp() -> AudioStreamWAV:
	var s := _buf(0.85)
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var lp := 0.0
	var phase := 0.0
	for i in s.size():
		var t := float(i) / RATE
		var e := sin(PI * clampf(t / 0.85, 0.0, 1.0))
		phase += TAU * lerpf(300.0, 1100.0, t / 0.85) / RATE
		lp += 0.35 * (rng.randf_range(-1, 1) - lp)
		var gurgle := 0.6 + 0.4 * sin(TAU * 28.0 * t)
		s[i] = lp * sin(phase) * e * gurgle * 1.4
	return _to_wav(s)


## Шмыганье: два коротких вдоха высокочастотного шума.
static func _sniff() -> AudioStreamWAV:
	var s := _buf(0.6)
	var rng := RandomNumberGenerator.new()
	rng.seed = 37
	var lp := 0.0
	for i in s.size():
		var t := float(i) / RATE
		var v := 0.0
		for start in [0.0, 0.28]:
			var lt: float = t - start
			if lt >= 0.0 and lt < 0.22:
				var e := sin(PI * lt / 0.22) * (0.4 + lt / 0.22)
				var n := rng.randf_range(-1, 1)
				lp += 0.3 * (n - lp)
				v += (n - lp) * e
		s[i] = v * 0.7
	return _to_wav(s)


## Щелчок ручки: два сухих щелчка.
static func _pen_click() -> AudioStreamWAV:
	var s := _buf(0.25)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for i in s.size():
		var t := float(i) / RATE
		var v := 0.0
		for start in [0.0, 0.11]:
			var lt: float = t - start
			var e := _env(lt, 0.0005, 0.004)
			v += (sin(TAU * 3200.0 * lt) * 0.6 + rng.randf_range(-1, 1) * 0.5) * e
		s[i] = v * 0.9
	return _to_wav(s)


## Прочищение горла «кхм-кхм»: хриплый шум + низкое гортанное дребезжание.
static func _throat_clear() -> AudioStreamWAV:
	var s := _buf(0.75)
	var rng := RandomNumberGenerator.new()
	rng.seed = 53
	var lp := 0.0
	var bp := 0.0
	for i in s.size():
		var t := float(i) / RATE
		var v := 0.0
		for seg in [[0.0, 0.26, 1.0], [0.34, 0.3, 0.8]]:
			var lt: float = t - seg[0]
			var d: float = seg[1]
			if lt >= 0.0 and lt < d:
				var e: float = pow(sin(PI * lt / d), 0.6) * (1.0 - 0.5 * lt / d) * float(seg[2])
				var n := rng.randf_range(-1, 1)
				lp += 0.18 * (n - lp)
				bp += 0.5 * ((n - lp) - bp)
				var f0: float = 115.0 - 25.0 * lt / d
				var buzz: float = (fmod(lt * f0, 1.0) * 2.0 - 1.0) * 0.45
				var rasp: float = 0.6 + 0.4 * sin(TAU * f0 * lt)
				v += (bp * 1.1 * rasp + buzz * (0.5 + 0.5 * rng.randf())) * e
		s[i] = clampf(v * 0.75, -1.0, 1.0)
	return _to_wav(s)


## Бережный режим: мягкий синтезаторный импульс вместо натуралистичного триггера.
static func _care_pulse() -> AudioStreamWAV:
	var s := _buf(0.45)
	for i in s.size():
		var t := float(i) / RATE
		var e := sin(PI * t / 0.45)
		s[i] = (sin(TAU * 523.25 * t) * 0.5 + sin(TAU * 784.0 * t) * 0.25) * e * e * 0.5
	return _to_wav(s)


static func _white_noise() -> AudioStreamWAV:
	var s := _buf(2.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in s.size():
		s[i] = rng.randf_range(-1, 1) * 0.35
	return _to_wav(s, true)


static func _static() -> AudioStreamWAV:
	var s := _buf(2.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	for i in s.size():
		var crackle := 1.0 if rng.randf() < 0.002 else 0.0
		s[i] = rng.randf_range(-1, 1) * 0.3 + crackle * rng.randf_range(-0.8, 0.8)
	return _to_wav(s, true)


## Кухня: гудение холодильника (целое число периодов — бесшовная петля).
static func _amb_hum() -> AudioStreamWAV:
	var s := _buf(4.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var lp := 0.0
	for i in s.size():
		var t := float(i) / RATE
		lp += 0.02 * (rng.randf_range(-1, 1) - lp)
		s[i] = sin(TAU * 50.0 * t) * 0.08 + sin(TAU * 100.0 * t) * 0.04 + lp * 0.5
	return _to_wav(s, true)


static func _amb_room() -> AudioStreamWAV:
	var s := _buf(4.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var lp := 0.0
	for i in s.size():
		lp += 0.01 * (rng.randf_range(-1, 1) - lp)
		s[i] = lp * 0.7
	return _to_wav(s, true)


static func _amb_wind() -> AudioStreamWAV:
	var s := _buf(4.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var lp := 0.0
	for i in s.size():
		var t := float(i) / RATE
		lp += 0.04 * (rng.randf_range(-1, 1) - lp)
		s[i] = lp * (0.6 + 0.4 * sin(TAU * 0.25 * t)) * 1.2
	return _to_wav(s, true)


## Тревожный дрон: минорное трезвучие с медленным тремоло (бесшовная 8-секундная петля).
static func _drone() -> AudioStreamWAV:
	var s := _buf(8.0)
	for i in s.size():
		var t := float(i) / RATE
		var trem := 0.75 + 0.25 * sin(TAU * 0.125 * t)
		var v := sin(TAU * 110.0 * t) * 0.35 + sin(TAU * 130.75 * t) * 0.22 + sin(TAU * 164.75 * t) * 0.18
		v += sin(TAU * 55.0 * t) * 0.2
		s[i] = v * trem * 0.35
	return _to_wav(s, true)


## «Голос» для мини-игры: пилообразный тон с вибрато, нарезанный на слоги.
static func _babble() -> AudioStreamWAV:
	var s := _buf(6.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	var phase := 0.0
	var lp := 0.0
	var syl_t := 0.0
	var syl_len := 0.2
	var pitch := 220.0
	for i in s.size():
		var t := float(i) / RATE
		syl_t += 1.0 / RATE
		if syl_t > syl_len:
			syl_t = 0.0
			syl_len = rng.randf_range(0.12, 0.3)
			pitch = rng.randf_range(190.0, 260.0)
		var f := pitch * (1.0 + 0.02 * sin(TAU * 5.5 * t))
		phase = fmod(phase + f / RATE, 1.0)
		var saw := phase * 2.0 - 1.0
		lp += 0.12 * (saw - lp)
		var e := sin(PI * syl_t / syl_len)
		s[i] = lp * e * 0.9
	return _to_wav(s, true)


## Тиканье будильника: сухой механический щелчок.
static func _tick() -> AudioStreamWAV:
	var s := _buf(0.12)
	var rng := RandomNumberGenerator.new()
	rng.seed = 53
	for i in s.size():
		var t := float(i) / RATE
		var e := _env(t, 0.0004, 0.006)
		s[i] = (sin(TAU * 2400.0 * t) * 0.5 + rng.randf_range(-1, 1) * 0.4) * e * 0.8
	return _to_wav(s)


## Капля в раковине: «плинк» с падающим тоном и металлическим эхом.
static func _drip() -> AudioStreamWAV:
	var s := _buf(0.9)
	for i in s.size():
		var t := float(i) / RATE
		var v := 0.0
		for k in 4:
			var lt := t - k * 0.13
			var f := 1400.0 - 500.0 * clampf(lt / 0.05, 0.0, 1.0)
			v += sin(TAU * f * lt) * _env(lt, 0.001, 0.05) * pow(0.45, k)
		s[i] = v * 0.7
	return _to_wav(s)


## Цоканье языком: короткий влажный щелчок.
static func _tsk() -> AudioStreamWAV:
	var s := _buf(0.18)
	var rng := RandomNumberGenerator.new()
	rng.seed = 61
	var lp := 0.0
	for i in s.size():
		var t := float(i) / RATE
		lp += 0.5 * (rng.randf_range(-1, 1) - lp)
		s[i] = (lp * 0.8 + sin(TAU * 1800.0 * t) * 0.3) * _env(t, 0.0008, 0.012)
	return _to_wav(s)


## Ложка о тарелку: «дзинь» — несколько негармоничных обертонов.
static func _clink() -> AudioStreamWAV:
	var s := _buf(0.7)
	for i in s.size():
		var t := float(i) / RATE
		var e := _env(t, 0.0008, 0.12)
		s[i] = (sin(TAU * 2350.0 * t) + 0.6 * sin(TAU * 3710.0 * t) + 0.35 * sin(TAU * 5230.0 * t)) * e * 0.35
	return _to_wav(s)
