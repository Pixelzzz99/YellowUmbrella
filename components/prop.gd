## Простой рисуемый объект-заглушка (или текстура): прямоугольник/эллипс с «акварельным» краем.
class_name Prop
extends Node2D

var rect := Rect2()
var color := Color.GRAY
var shape := "rect"   # "rect" | "ellipse"
var label := ""
var texture: Texture2D


func setup(r: Rect2, col: Color, shape_ := "rect", label_ := "") -> Prop:
	rect = r
	color = col
	shape = shape_
	label = label_
	return self


func _draw() -> void:
	if texture:
		draw_texture_rect(texture, rect, false)
		return
	if shape == "ellipse":
		_ellipse(rect.grow(6), Color(color, 0.25))
		_ellipse(rect, color)
	else:
		Location.wc_rect(self, rect, color)
	if label != "":
		draw_string(ThemeDB.fallback_font, rect.position + Vector2(0, -8), label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 20, Color(1, 1, 1, 0.45))


func _ellipse(r: Rect2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32.0
		pts.append(r.get_center() + Vector2(cos(a) * r.size.x / 2.0, sin(a) * r.size.y / 2.0))
	draw_colored_polygon(pts, col)
