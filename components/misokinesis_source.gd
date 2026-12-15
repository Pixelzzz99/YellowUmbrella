## Мизокинезия: повторяющееся движение (брелок, качающаяся нога) создаёт «магнитное поле»
## для курсора. Поле пропадает, если объект закрыт предметом из группы "view_blocker".
class_name MisokinesisSource
extends Node2D

var radius := 520.0     # экранные пиксели
var strength := 0.6     # доля смещения к центру на самом краю поля → чем ближе, тем сильнее
var swirl := 60.0       # амплитуда завихрения
var active := true
var angle := 0.0
var orbit := 34.0       # радиус «кручения» брелка (визуал-заглушка)
var texture: Texture2D  # нарисованный брелок: кольцо вверху по центру — ось вращения
var texture_height := 54.0
var in_dialogue := false  # тянет и во время диалога (магнит у тарелки уводит курсор от ответов)
var in_modal := false   # тянет и в мини-игре (капля в «Поймай каплю»)
var draw_visual := true # false — поле без собственного рисунка (магнит у тарелки, у крана)
const RING_Y := 0.1     # где кольцо на картинке (доля высоты от верха)


func _ready() -> void:
	add_to_group("misokinesis")
	z_index = 6


func is_blocked() -> bool:
	for b in get_tree().get_nodes_in_group("view_blocker"):
		if b.has_method("blocks") and b.blocks(global_position):
			return true
	return false


func is_pulling() -> bool:
	return active and is_visible_in_tree() and not is_blocked()


func _process(dt: float) -> void:
	angle += dt * 9.0
	queue_redraw()


func _draw() -> void:
	if not active or not draw_visual:
		return
	if texture:
		# Под ширмой брелок не рисуем — Мира его больше не видит (и он не лезет на лицо Дани).
		if not is_blocked():
			_draw_texture_spin()
		return
	var p := Vector2(cos(angle), sin(angle) * 0.45) * orbit
	draw_line(Vector2.ZERO, p, Color(0.15, 0.12, 0.1), 2.0)
	# след движения — то, что «цепляет» взгляд
	for i in 6:
		var a := angle - i * 0.35
		var q := Vector2(cos(a), sin(a) * 0.45) * orbit
		draw_circle(q, 9.0 - i, Color(0.95, 0.85, 0.3, 0.5 - i * 0.08))
	draw_circle(p, 10.0, Color("e8c547"))
	draw_circle(p, 10.0, Color(0.2, 0.15, 0.05), false, 2.0)


## Брелок крутится вокруг пальца; смазанный след — несколько полупрозрачных копий позади.
func _draw_texture_spin() -> void:
	var k := texture_height / texture.get_height()
	var size := texture.get_size() * k
	var pivot := Vector2(size.x / 2.0, size.y * RING_Y)
	for i in range(3, -1, -1):
		var a := angle - i * 0.28
		draw_set_transform(Vector2.ZERO, a, Vector2.ONE)
		draw_texture_rect(texture, Rect2(-pivot, size), false, Color(1, 1, 1, 1.0 if i == 0 else 0.16 - i * 0.04))
	draw_set_transform(Vector2.ZERO)
