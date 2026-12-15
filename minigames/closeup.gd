## Основа крупного плана: полноэкранная картинка из assets/closeups, модальный режим,
## кнопка «Отойти», сигнал finished(success). Наследники переопределяют _build/_tick/_click.
## Координаты в наследниках — пиксели картинки 1920×1072 (pt()).
class_name Closeup
extends CanvasLayer

signal finished(success: bool)

var art := ""                 # closeups/<art>.png
var allow_leave := true
var done := false
var canvas: Control           # рисование поверх картинки (_paint)
var hint: Label
var _tex: Texture2D
var _leave_btn: Button
var _ox := 0.0                # смещение картинки по y (1072 → 1080)


func _ready() -> void:
	layer = 80
	GameState.modal = true
	Overlay.hud.toggle_inventory(false)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.03, 0.04)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_tex = AssetLoader.texture("closeups/%s.png" % art) if art != "" else null
	if _tex:
		_ox = (1080.0 - _tex.get_height()) / 2.0
		var tr := TextureRect.new()
		tr.texture = _tex
		tr.position = Vector2(0, _ox)
		tr.size = _tex.get_size()
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tr)
	canvas = Control.new()
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(_paint)
	add_child(canvas)
	hint = Label.new()
	hint.position = Vector2(80, 980)
	hint.size = Vector2(1300, 60)
	hint.add_theme_font_size_override("font_size", 26)
	hint.add_theme_color_override("font_color", Color(0.96, 0.92, 0.84))
	hint.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	hint.add_theme_constant_override("shadow_offset_x", 2)
	hint.add_theme_constant_override("shadow_offset_y", 2)
	add_child(hint)
	_leave_btn = Button.new()
	_leave_btn.text = "Отойти"
	_leave_btn.position = Vector2(1620, 970)
	_leave_btn.size = Vector2(240, 64)
	_leave_btn.focus_mode = Control.FOCUS_NONE
	_leave_btn.add_theme_font_size_override("font_size", 26)
	_leave_btn.visible = allow_leave
	_leave_btn.pressed.connect(func(): close(false))
	add_child(_leave_btn)
	_build()


func _exit_tree() -> void:
	GameState.modal = false


## Точка картинки → экран.
func pt(x: float, y: float) -> Vector2:
	return Vector2(x, y + _ox)


func close(success: bool) -> void:
	if done:
		return
	done = true
	finished.emit(success)
	queue_free()


func _process(dt: float) -> void:
	if not done:
		_tick(dt)
	canvas.queue_redraw()


func _input(event: InputEvent) -> void:
	if done:
		return
	if event is InputEventMouseButton and event.pressed:
		if _leave_btn.visible and _leave_btn.get_global_rect().has_point(event.position):
			return  # кнопку обработает GUI
		get_viewport().set_input_as_handled()
		_click(VCursor.pos, event.button_index)
	elif event is InputEventMouseButton and not event.pressed:
		_release(event.button_index)


# ---------- для наследников ----------
func _build() -> void: pass
func _tick(_dt: float) -> void: pass
func _paint() -> void: pass
func _click(_pos: Vector2, _button: int) -> void: pass
func _release(_button: int) -> void: pass


func text_at(pos: Vector2, s: String, size := 32, col := Color(0.96, 0.92, 0.84), width := -1.0) -> void:
	var font := canvas.get_theme_default_font()
	var align := HORIZONTAL_ALIGNMENT_CENTER if width > 0.0 else HORIZONTAL_ALIGNMENT_LEFT
	canvas.draw_string(font, pos + Vector2(2, 2), s, align, width, size, Color(0, 0, 0, 0.8))
	canvas.draw_string(font, pos, s, align, width, size, col)
