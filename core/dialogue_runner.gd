## Чистый исполнитель JSON-диалога: навигация по узлам, ветвления, выборы.
## Эффекты (set/events) применяет DialogueManager — так логику можно тестировать без сцены.
class_name DialogueRunner
extends RefCounted

var nodes: Dictionary
var start_id: String
var current_id := ""
var _check: Callable


## dialogue: {"start": "id", "nodes": {...}}; check_fn(cond: Dictionary) -> bool
func _init(dialogue: Dictionary, check_fn: Callable) -> void:
	nodes = dialogue.get("nodes", {})
	start_id = dialogue.get("start", "start")
	_check = check_fn


func start() -> Dictionary:
	return _enter(start_id)


## Перейти дальше. Для узла с выбором передать выбранный choice и был ли он «подменён».
func next(choice: Dictionary = {}, distorted: bool = false) -> Dictionary:
	var node: Dictionary = nodes.get(current_id, {})
	var nid := ""
	if not choice.is_empty():
		nid = choice.get("distorted_next", choice.get("next", "")) if distorted else choice.get("next", "")
	elif not node.get("end", false):
		nid = node.get("next", "")
	return _enter(nid)


## Варианты ответа, доступные по условиям "if".
func available_choices(node: Dictionary) -> Array:
	var out := []
	for c in node.get("choices", []):
		if not c.has("if") or _check.call(c["if"]):
			out.append(c)
	return out


func _enter(id: String) -> Dictionary:
	var guard := 0
	while id != "" and guard < 64:
		guard += 1
		if not nodes.has(id):
			push_error("Диалог: нет узла '%s'" % id)
			break
		var n: Dictionary = nodes[id]
		if n.has("branch"):
			var b: Dictionary = n["branch"]
			id = b.get("then", "") if _check.call(b.get("if", {})) else b.get("else", "")
			continue
		current_id = id
		return n
	current_id = ""
	return {}
