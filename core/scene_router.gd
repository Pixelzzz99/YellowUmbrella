## Переходы между сценами через затемнение. Сцены: res://scenes/<id>.tscn
extends CanvasLayer

var busy := false
var _rect: ColorRect


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rect = ColorRect.new()
	_rect.color = Color(0, 0, 0, 0)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_rect)


func goto(scene_id: String) -> void:
	if busy:
		return
	busy = true
	await fade_to(1.0, 0.5)
	AudioDirector.set_cassette(false)
	DialogueManager.abort()
	GameState.npcs_present = false
	GameState.select_item("")
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/%s.tscn" % scene_id)
	await get_tree().process_frame
	await get_tree().process_frame
	await fade_to(0.0, 0.6)
	busy = false


func fade_to(alpha: float, time: float) -> void:
	var tw := create_tween()
	tw.tween_property(_rect, "color:a", alpha, time)
	await tw.finished


## Короткое затемнение «на месте» (сон, пауза во времени). callback — посередине.
func blink(callback: Callable, hold := 0.6) -> void:
	await fade_to(1.0, 0.4)
	callback.call()
	await get_tree().create_timer(hold).timeout
	await fade_to(0.0, 0.5)
