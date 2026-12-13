## Общий игровой интерфейс поверх локаций + единый диспетчер кликов.
## Порядок: диалог → инвентарь → локация. Все клики берут позицию VCursor.pos.
extends Node

var gameplay := false
var post_fx: CanvasLayer
var hud: CanvasLayer
var dialogue: CanvasLayer
var pause: CanvasLayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	post_fx = _add(preload("res://ui/post_fx.gd"))
	hud = _add(preload("res://ui/hud.gd"))
	dialogue = _add(preload("res://ui/dialogue_box.gd"))
	pause = _add(preload("res://ui/pause_menu.gd"))
	set_gameplay(false)


func _add(script: GDScript) -> CanvasLayer:
	var n: CanvasLayer = script.new()
	n.process_mode = Node.PROCESS_MODE_PAUSABLE if script != preload("res://ui/pause_menu.gd") else Node.PROCESS_MODE_ALWAYS
	add_child(n)
	return n


## Игровой режим: HUD, пост-эффект и Шкала Срыва активны. В меню — выключены.
func set_gameplay(on: bool) -> void:
	gameplay = on
	hud.visible = on
	post_fx.visible = on
	Meltdown.enabled = on
	if not on:
		dialogue.hide_box()


func _unhandled_input(event: InputEvent) -> void:
	if not gameplay or get_tree().paused or SceneRouter.busy:
		return
	if event.is_action_pressed("cassette"):
		if not GameState.modal:
			AudioDirector.toggle_cassette()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		_dispatch(VCursor.pos)


func _dispatch(pos: Vector2) -> void:
	if GameState.modal:
		return
	if dialogue.is_open():
		dialogue.handle_click(pos)
		return
	if hud.handle_click(pos):
		return
	var loc = GameState.current_location
	if loc and loc.has_method("handle_click"):
		loc.handle_click(pos)
