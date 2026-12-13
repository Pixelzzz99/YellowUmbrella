## Искажение субтитров: туман/обрезка при триггерах, «;%:№%:» под Кассетой Белого Шума.
class_name SubtitleFilter
extends RefCounted

const GLYPHS := ";%:№%:"
const DROP_CHAR := "·"


## clarity: 1 — всё слышно, 0 — ничего. seed делает результат детерминированным
## (меняя seed каждые ~0.1 с, получаем «мерцание»).
static func filter(text: String, clarity: float, cassette: bool, seed: int = 0) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	if cassette:
		return _glyphs(text, rng)
	clarity = clampf(clarity, 0.0, 1.0)
	if clarity >= 0.999:
		return text
	# Обрезка: при плохой слышимости хвост фразы теряется.
	var keep := int(ceil(text.length() * clampf(0.35 + 0.65 * clarity, 0.0, 1.0)))
	var out := ""
	var drop := (1.0 - clarity) * 0.6
	for i in mini(keep, text.length()):
		var ch := text[i]
		if ch != " " and rng.randf() < drop:
			out += DROP_CHAR
		else:
			out += ch
	if keep < text.length():
		out += "…"
	return out


static func _glyphs(text: String, rng: RandomNumberGenerator) -> String:
	var out := ""
	for i in text.length():
		var ch := text[i]
		if ch == " " or ch == "\n":
			out += ch
		else:
			out += GLYPHS[rng.randi() % GLYPHS.length()]
	return out
