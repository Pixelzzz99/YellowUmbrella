## Тесты чистой логики и валидация контента.
## Запуск: godot --headless --path . -s res://tests/run_tests.gd
extends SceneTree

const MeltdownModelT := preload("res://core/meltdown_model.gd")
const SubtitleFilterT := preload("res://core/subtitle_filter.gd")
const DialogueRunnerT := preload("res://core/dialogue_runner.gd")
const RulesT := preload("res://core/chapter1_rules.gd")

var _failed := 0
var _passed := 0


func _init() -> void:
	_test_meltdown()
	_test_subtitles()
	_test_runner()
	_test_chapter1()
	_test_content()
	print("\n%d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func check(cond: bool, name: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		print("FAIL: ", name)


func _run(m, seconds: float, intensity: float, mask := false, npcs := false, cassette := false) -> Array:
	var events := []
	var steps := int(seconds * 60.0)
	for i in steps:
		var r: Dictionary = m.tick(1.0 / 60.0, intensity, mask, npcs, cassette)
		for k in r:
			if r[k]:
				events.append(k)
	return events


func _test_meltdown() -> void:
	var m = MeltdownModelT.new()
	_run(m, 2.0, 10.0)
	check(absf(m.level - 20.0) < 0.5, "триггер 10%/с за 2 с → ~20%")

	m = MeltdownModelT.new()
	_run(m, 2.0, 10.0, true, true)
	check(absf(m.level - 5.0) < 0.5, "Маска при NPC: ×0.25 → ~5%")

	m = MeltdownModelT.new()
	_run(m, 2.0, 10.0, true, false)
	check(absf(m.level - 20.0) < 0.5, "Маска без NPC не помогает")
	check(m.stamina < 100.0, "Маска тратит Выносливость")

	m = MeltdownModelT.new()
	m.stamina = 20.0
	_run(m, 1.0, 10.0)
	check(absf(m.level - 20.0) < 0.6, "Выносливость <30: триггеры ×2")
	check(m.stamina == 20.0, "Выносливость сама не восстанавливается (только в Тихих зонах)")

	m = MeltdownModelT.new()
	m.level = 50.0
	_run(m, 2.0, 30.0, false, false, true)
	check(m.level < 50.0 - 20.0, "Кассета глушит триггеры и быстро снижает Шкалу")

	m = MeltdownModelT.new()
	m.level = 40.0
	_run(m, 2.0, 0.0)
	check(absf(m.level - 35.0) < 0.5, "естественный спад 2.5%/с")

	m = MeltdownModelT.new()
	var ev := _run(m, 12.0, 10.0)
	check(ev.count("meltdown") == 1, "Срыв срабатывает ровно один раз на 100%")
	check(ev.count("crossed_up") == 1, "порог 60% пересечён вверх один раз")
	check(m.level == 100.0, "Шкала ограничена 100")

	m = MeltdownModelT.new()
	m.level = 80.0
	check(m.bump(28.0) and m.level == 100.0, "красная реплика +28 с 80% → Срыв")
	check(not m.bump(5.0), "повторный скачок на 100% — не новый Срыв")
	check(MeltdownModelT.EXTREME == 85.0 and MeltdownModelT.UI_BREAK == 60.0, "пороги 60/85")

	m = MeltdownModelT.new()
	m.set_max_stamina(75.0)
	check(m.stamina == 75.0, "«Чувство вины» срезает максимум Выносливости")


func _test_subtitles() -> void:
	var t := "Звонила мать этой твоей Алисы."
	check(SubtitleFilterT.filter(t, 1.0, false, 1) == t, "полная слышимость — текст без изменений")
	var g: String = SubtitleFilterT.filter(t, 1.0, true, 1)
	check(g.length() == t.length(), "кассета сохраняет длину")
	var only_glyphs := true
	for i in g.length():
		if g[i] != " " and not SubtitleFilterT.GLYPHS.contains(g[i]):
			only_glyphs = false
	check(only_glyphs, "кассета: только символы «;%:№%:»")
	var low: String = SubtitleFilterT.filter(t, 0.2, false, 7)
	check(low.ends_with("…") and low.length() < t.length(), "плохая слышимость обрезает фразу")
	check(low == SubtitleFilterT.filter(t, 0.2, false, 7), "детерминизм по seed")


func _test_runner() -> void:
	var data := {"start": "a", "nodes": {
		"a": {"text": "1", "next": "b"},
		"b": {"branch": {"if": {"x": true}, "then": "c", "else": "d"}},
		"c": {"text": "c", "end": true},
		"d": {"choices": [
			{"text": "ok", "next": "e"},
			{"text": "hidden", "if": {"y": true}, "next": "e"},
			{"text": "calm", "distorted": "ANGRY", "next": "e", "distorted_next": "f"}]},
		"e": {"text": "e", "end": true},
		"f": {"text": "f", "end": true},
	}}
	var flags := {}
	var chk := func(cond: Dictionary) -> bool:
		for k in cond:
			if flags.get(k, false) != cond[k]:
				return false
		return true
	var r = DialogueRunnerT.new(data, chk)
	check(r.start().get("text") == "1", "старт с узла start")
	var n: Dictionary = r.next()
	check(n.has("choices"), "ветвление else → узел выбора")
	check(r.available_choices(n).size() == 2, "условные варианты скрыты")
	var ch: Array = r.available_choices(n)
	check(r.next(ch[1], true).get("text") == "f", "подменённый ответ ведёт в distorted_next")
	r = DialogueRunnerT.new(data, chk)
	r.start()
	n = r.next()
	check(r.next(r.available_choices(n)[1], false).get("text") == "e", "обычный ответ ведёт в next")
	check(r.next().is_empty(), "end завершает диалог")
	flags["x"] = true
	r = DialogueRunnerT.new(data, chk)
	r.start()
	check(r.next().get("text") == "c", "ветвление then")


func _test_chapter1() -> void:
	var R = RulesT
	check(R.dinner_outcome(false, false, false) == "A", "ужин без красных реплик и Срыва → А")
	check(R.dinner_outcome(true, false, false) == "B2", "красная реплика → Б2")
	check(R.dinner_outcome(false, true, false) == "B2", "Срыв за ужином → Б2")
	check(R.dinner_outcome(false, false, true) == "B1", "не сняла наушники → Б1")
	check(R.branch1_delta("A") == 2 and R.branch1_delta("B1") == -1 and R.branch1_delta("B2") == -2, "Branch1: +2 / −1 / −2")
	check(R.keys_block(false, "", false) == "dinner", "ключи до ужина заблокированы Лерой")
	check(R.keys_block(true, "A", false) == "", "путь А: ключи свободны")
	check(R.keys_block(true, "B1", false) == "uncle", "путь Б: Олег у вешалки")
	check(R.keys_block(true, "B2", true) == "", "путь Б: после щитка ключи доступны")
	check(not R.wardrobe_extreme(84.9) and R.wardrobe_extreme(85.0), "шкаф: опасный выбор с 85%")
	check(R.alarm_smash(90.0) and not R.alarm_smash(60.0), "будильник: «Разбить» с 85%")
	check(R.code_ok([1, 4, 7]) and not R.code_ok([7, 4, 1]), "код шкатулки 1-4-7")
	check(R.danya_reply("warm") == {"Branch3_DanyaScore": 1, "DanyaHasThermos": true}, "тёплый ответ Дане: +1 и термос")
	check(R.danya_reply("dry")["Branch3_DanyaScore"] == -1, "сухой ответ: −1")
	check(R.danya_reply("ignore")["Branch3_DanyaScore"] == 0, "игнор: 0")
	check(R.EXIT_FLAGS.size() == 9, "9 сохраняемых флагов + MeltdownCount и Guilt из счётчиков")
	# Батарея: стартовый заряд около 40 с белого шума, пачка из будильника — ещё ~1,8 мин.
	check(absf(R.START_BATTERY / R.BATTERY_DRAIN - 41.7) < 1.0, "25% заряда ≈ 42 с шума")


## Все ссылки next/then/else/choices в JSON-диалогах указывают на существующие узлы.
func _test_content() -> void:
	var speakers = JSON.parse_string(FileAccess.get_file_as_string("res://data/characters.json"))
	var dir := DirAccess.open("res://data/dialogues")
	for f in dir.get_files():
		if not f.ends_with(".json"):
			continue
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://data/dialogues/" + f))
		check(data is Dictionary, "%s: валидный JSON" % f)
		if not data is Dictionary:
			continue
		for dname in data:
			var d = data[dname]
			if not (d is Dictionary and d.has("nodes")):
				continue
			var nodes: Dictionary = d["nodes"]
			check(nodes.has(d.get("start", "start")), "%s/%s: есть стартовый узел" % [f, dname])
			for nid in nodes:
				var node: Dictionary = nodes[nid]
				var refs := []
				if node.has("next"): refs.append(node["next"])
				if node.has("branch"):
					refs.append(node["branch"].get("then", ""))
					refs.append(node["branch"].get("else", ""))
				for c in node.get("choices", []):
					refs.append(c.get("next", ""))
					if c.has("distorted_next"): refs.append(c["distorted_next"])
				for ref in refs:
					check(ref == "" or nodes.has(ref), "%s/%s/%s → '%s' существует" % [f, dname, nid, ref])
				if node.has("speaker"):
					check(speakers.has(node["speaker"]), "%s/%s/%s: спикер '%s' описан" % [f, dname, nid, node["speaker"]])
				var terminal: bool = node.get("end", false) or node.has("next") or node.has("branch") or node.has("choices")
				check(terminal, "%s/%s/%s: у узла есть продолжение или end" % [f, dname, nid])
