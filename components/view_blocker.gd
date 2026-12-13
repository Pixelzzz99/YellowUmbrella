## Предмет, перекрывающий обзор (раскрытый зонт): гасит поле мизокинезии под собой.
class_name ViewBlocker
extends Prop


func _ready() -> void:
	add_to_group("view_blocker")


func blocks(world_pos: Vector2) -> bool:
	return rect.has_point(world_pos)


func _draw() -> void:
	if texture:
		draw_texture_rect(texture, rect, false)
		return
	# раскрытый зонт: купол + спицы + ручка
	var c := Vector2(rect.get_center().x, rect.position.y + rect.size.y * 0.55)
	var rx := rect.size.x / 2.0
	var ry := rect.size.y * 0.5
	var dome := PackedVector2Array()
	for i in 25:
		var a := PI + PI * i / 24.0
		dome.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(dome, Color(color.darkened(0.3), 0.4))
	draw_colored_polygon(dome, color)
	for k in 5:
		var a := PI + PI * (k + 0.5) / 5.0
		draw_line(c, c + Vector2(cos(a) * rx, sin(a) * ry), color.darkened(0.35), 2.0)
	draw_line(c, c + Vector2(0, rect.size.y * 0.42), Color("3a2a1a"), 5.0)
	draw_arc(c + Vector2(-12, rect.size.y * 0.42), 12, 0, PI, 10, Color("3a2a1a"), 5.0)
