## Кликабельная область в мире. rect — в мировых координатах.
class_name Hotspot
extends Node2D

var id := ""
var title := ""
var rect := Rect2()
var walk_to: Variant = null      # Vector2 — куда подойти Мире, null — без подхода
var on_activate: Callable        # func(item: String)
var enabled := true


func activate(item: String) -> void:
	if on_activate.is_valid():
		on_activate.call(item)
