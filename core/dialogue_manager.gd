## Исполняет JSON-диалоги из res://data/dialogues/<файл>.json.
## Адрес диалога: "файл/имя", например "kitchen/dinner".
extends Node

signal started(id: String)
signal ended(id: String, aborted: bool)
signal event(ev: Dictionary)

const DIR := "res://data/dialogues/"

var active := false
var current_id := ""
var node := {}
var speakers := {}
var _runner: DialogueRunner
var _files := {}


func _ready() -> void:
	var s = AssetLoader.load_json("res://data/characters.json")
	speakers = s if s is Dictionary else {}


func file(name: String) -> Dictionary:
	if not _files.has(name):
		var d = AssetLoader.load_json(DIR + name + ".json")
		_files[name] = d if d is Dictionary else {}
	return _files[name]


func has_dialogue(path: String) -> bool:
	var parts := path.split("/")
	return parts.size() == 2 and file(parts[0]).has(parts[1])


## Строка-описание из раздела "looks" файла локации.
func look_text(file_name: String, key: String) -> String:
	return file(file_name).get("looks", {}).get(key, "")


func start(path: String) -> void:
	var parts := path.split("/")
	var data: Dictionary = file(parts[0]).get(parts[1], {}) if parts.size() == 2 else {}
	if data.is_empty():
		push_error("Диалог не найден: %s" % path)
		return
	start_data(data, path)


## Короткий монолог без JSON (реплики из кода или из "looks").
func monologue(lines: Array, speaker := "mira_thought") -> void:
	var nodes := {}
	for i in lines.size():
		var n := {"speaker": speaker, "text": lines[i]}
		if i < lines.size() - 1:
			n["next"] = str(i + 1)
		else:
			n["end"] = true
		nodes[str(i)] = n
	start_data({"start": "0", "nodes": nodes}, "_monologue")


func start_data(data: Dictionary, id: String) -> void:
	if active:
		abort()
	_runner = DialogueRunner.new(data, GameState.check)
	active = true
	current_id = id
	started.emit(id)
	_show(_runner.start())


## Игрок дочитал реплику. heard — была ли она слышна (для слуховых улик).
func advance(heard: bool) -> void:
	if not active:
		return
	if node.has("clue") and heard:
		GameState.set_flag(node["clue"])
	_show(_runner.next())


func choose(choice: Dictionary, distorted: bool) -> void:
	if not active:
		return
	if distorted and choice.has("distorted_set"):
		GameState.apply_set(choice["distorted_set"])
	elif choice.has("set"):
		GameState.apply_set(choice["set"])
	var next := _runner.next(choice, distorted)
	if distorted and choice.has("distorted_bump"):
		Meltdown.bump(float(choice["distorted_bump"]))   # может запустить Срыв и прервать диалог
		if not active:
			return
	_show(next)


func abort() -> void:
	if not active:
		return
	active = false
	node = {}
	Overlay.dialogue.hide_box()
	ended.emit(current_id, true)


func _show(n: Dictionary) -> void:
	if n.is_empty():
		_finish()
		return
	node = n
	if n.has("set"):
		GameState.apply_set(n["set"])
	for ev in n.get("events", []):
		_event(ev)
		if not active:
			return
	if n.has("choices"):
		Overlay.dialogue.show_choices(n, _runner.available_choices(n))
	elif n.has("text"):
		Overlay.dialogue.show_line(n)
	else:
		_show(_runner.next())


func _event(ev: Dictionary) -> void:
	match ev.get("type", ""):
		"give_item":
			GameState.add_item(ev["id"])
		"take_item":
			GameState.remove_item(ev["id"])
		"quiet_zone":   # Тихая зона: шкаф, пустая лестница, крыша — Выносливость и Шкала восстанавливаются
			Meltdown.rest()
		"meter":        # {"type": "meter", "value": -15} — сюжетный сдвиг Шкалы
			Meltdown.bump(float(ev.get("value", 0)))
		_:
			event.emit(ev)


func _finish() -> void:
	active = false
	node = {}
	Overlay.dialogue.hide_box()
	ended.emit(current_id, false)
