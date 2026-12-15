## Виртуальный курсор. Системный скрыт; рисуем свой, который мизокинезия «стягивает»
## к повторяющимся движениям. Все игровые клики идут через VCursor.pos.
extends CanvasLayer

var pos := Vector2.ZERO
var pull_offset := Vector2.ZERO
var _draw_node: Node2D
var _time := 0.0


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_draw_node = Node2D.new()
	_draw_node.draw.connect(_on_draw)
	add_child(_draw_node)


func pull_strength() -> float:
	return pull_offset.length()


func _process(dt: float) -> void:
	_time += dt
	var mouse := get_viewport().get_mouse_position()
	var target := Vector2.ZERO
	# В диалоге обычно не тянем: выбирать ответ можно спокойно (кроме магнита за ужином).
	if not get_tree().paused:
		for s in get_tree().get_nodes_in_group("misokinesis"):
			if not s.is_pulling() or (GameState.modal and not s.in_modal) \
					or (DialogueManager.active and not s.in_dialogue):
				continue
			var c: Vector2 = s.get_global_transform_with_canvas().origin
			var d := mouse.distance_to(c)
			if d < s.radius:
				var k: float = (1.0 - d / s.radius) * s.strength
				target += (c - mouse) * k
				# «Завихрение» вслед за движением брелка
				target += Vector2(cos(s.angle), sin(s.angle)) * s.swirl * k
	pull_offset = pull_offset.lerp(target, 1.0 - exp(-3.5 * dt))
	pos = mouse + pull_offset
	_draw_node.queue_redraw()


func _on_draw() -> void:
	var p := pos
	if pull_offset.length() > 6.0:
		# Призрак реального положения мыши — подсказка, куда «тянет».
		var real := p - pull_offset
		_draw_node.draw_arc(real, 9.0, 0.0, TAU, 20, Color(1, 1, 1, 0.25), 2.0)
		_draw_node.draw_dashed_line(real, p, Color(1, 0.4, 0.4, 0.25), 2.0, 8.0)
	var pts := PackedVector2Array([p, p + Vector2(0, 30), p + Vector2(8, 23), p + Vector2(20, 22)])
	_draw_node.draw_colored_polygon(pts, Color(0.12, 0.1, 0.1))
	var inner := PackedVector2Array([p + Vector2(2, 5), p + Vector2(2, 25), p + Vector2(8, 19), p + Vector2(16, 19)])
	_draw_node.draw_colored_polygon(inner, Color(0.95, 0.92, 0.85))
	var item := GameState.selected_item
	if item != "":
		var col: Color = GameState.ITEMS.get(item, {}).get("color", Color.WHITE)
		_draw_node.draw_rect(Rect2(p + Vector2(22, 22), Vector2(26, 26)), col)
		_draw_node.draw_rect(Rect2(p + Vector2(22, 22), Vector2(26, 26)), Color(0.1, 0.1, 0.1), false, 2.0)
