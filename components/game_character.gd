## Персонаж в мире. Если есть арт (assets/characters/<id>_idle.png, <id>_walk_N.png) —
## рисует его, иначе силуэт-заглушку. Точка узла — ноги (или сиденье, если сидит).
## Сидя: если есть <id>_sit.png — рисуется целиком так, что точка sit_anchor (место на холсте,
## которым персонаж касается сиденья) совпадает с узлом. Иначе стоячий спрайт режется по бёдрам.
class_name GameCharacter
extends Node2D

const FRAME_SIZE := Vector2(440, 680)   # холст кадра после tools/prepare_assets.gd
const FEET := Vector2(220, 670)         # ноги на холсте
const FIG_H := 640.0                    # высота фигуры на холсте
const SEAT_CUT := 0.6                   # какая доля фигуры видна сидя

var char_id := ""
var display_name := ""
var color := Color.GRAY
var height := 520.0
var facing := 1
var seated := false
var walking := false
var pulse := 0.0            # «деформация» при триггере (0..1)
## Точка сиденья (низ ягодиц) на холсте <id>_sit.png 640×680, персонаж смотрит вправо.
const SIT_ANCHORS := {"aunt": Vector2(285, 522), "uncle": Vector2(215, 515), "mira": Vector2(255, 518)}
var sit_anchor := Vector2(285, 520)
const SIT_FEET := {"aunt": Vector2(400, 665), "uncle": Vector2(345, 660), "mira": Vector2(355, 662)}
var sit_feet := Vector2(360, 662)       # центр ступней сидя — для тени
var sit_scale := 1.0                  # масштаб сидячего спрайта относительно стоячего

var _idle: Texture2D
var _walk: Array[Texture2D] = []
var _sit: Texture2D
var _phase := 0.0
var _time := 0.0


func setup(id: String, name_: String, col: Color, h: float) -> GameCharacter:
	sit_anchor = SIT_ANCHORS.get(id, sit_anchor)
	sit_feet = SIT_FEET.get(id, sit_feet)
	char_id = id
	display_name = name_
	color = col
	height = h
	return self


func _ready() -> void:
	_idle = AssetLoader.texture("characters/%s_idle.png" % char_id)
	_walk = AssetLoader.frames("characters/%s_walk" % char_id)
	_sit = AssetLoader.texture("characters/%s_sit.png" % char_id)


func has_sit_sprite() -> bool:
	return _sit != null


## Масштаб холста кадра в мире (с учётом глубины и посадки).
func frame_scale() -> float:
	var k := height * depth_scale() / FIG_H
	return k * sit_scale if seated and _sit else k


func depth_scale() -> float:
	var loc = GameState.current_location
	return loc.depth_scale(global_position.y) if loc and loc.has_method("depth_scale") else 1.0


func _process(dt: float) -> void:
	_time += dt
	pulse = move_toward(pulse, 0.0, dt * 2.5)
	if walking:
		_phase += dt * 10.0
	queue_redraw()


func _draw() -> void:
	var s := depth_scale()
	var h := height * s
	_draw_shadow(h)
	var wob := 1.0 + 0.006 * sin(_time * 2.2) + 0.05 * pulse * sin(_time * 45.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing * (2.0 - wob), wob))
	if seated and _sit:
		var k := h / FIG_H * sit_scale
		draw_texture_rect(_sit, Rect2(-sit_anchor * k, _sit.get_size() * k), false)   # холст сидя шире (640)
		draw_set_transform(Vector2.ZERO)
		return
	var tex: Texture2D = _idle
	if walking and not _walk.is_empty():
		tex = _walk[int(_phase) % _walk.size()]
	elif tex == null and not _walk.is_empty():
		tex = _walk[0]
	if tex:
		_draw_texture(tex, h)
	else:
		_draw_placeholder(h)
	draw_set_transform(Vector2.ZERO)
	if tex == null:
		# подпись заглушки — вне отражения, чтобы читалась
		var top := -h * (SEAT_CUT if seated else 1.0)
		draw_string(ThemeDB.fallback_font, Vector2(-120, top - 14), display_name, HORIZONTAL_ALIGNMENT_CENTER, 240, 22, Color(1, 1, 1, 0.55))


func _draw_texture(tex: Texture2D, h: float) -> void:
	var k := h / FIG_H
	if seated:
		var cut := FEET.y - FIG_H + FIG_H * SEAT_CUT  # линия «бёдер» на холсте
		var src := Rect2(Vector2.ZERO, Vector2(FRAME_SIZE.x, cut))
		var dst := Rect2(Vector2(-FEET.x * k, -cut * k), Vector2(FRAME_SIZE.x * k, cut * k))
		draw_texture_rect_region(tex, dst, src)
	else:
		draw_texture_rect(tex, Rect2(-FEET * k, FRAME_SIZE * k), false)


func _draw_placeholder(h: float) -> void:
	var full := h
	var vis := full * (SEAT_CUT if seated else 1.0)
	var bob := sin(_phase * 2.0) * 5.0 if walking else 0.0
	var top := -vis + bob
	var head_r := full * 0.085
	var dark := color.darkened(0.45)
	# тело
	var body := Rect2(Vector2(-full * 0.13, top + head_r * 2.1), Vector2(full * 0.26, vis - head_r * 2.1 - bob))
	draw_rect(body.grow(3), dark)
	draw_rect(body, color)
	if not seated:
		draw_rect(Rect2(Vector2(-full * 0.11, -full * 0.42), Vector2(full * 0.22, full * 0.42)), color.darkened(0.25))
	# голова
	var hc := Vector2(0, top + head_r)
	draw_circle(hc, head_r + 3, dark)
	draw_circle(hc, head_r, color.lightened(0.35))
	draw_circle(hc + Vector2(head_r * 0.4, -head_r * 0.1), head_r * 0.12, dark)


## Мягкая тень под ступнями — «ставит» персонажа на пол. Сидя — под ногами, а не под сиденьем.
func _draw_shadow(h: float) -> void:
	var at := Vector2.ZERO
	var w := h * 0.17
	if seated and _sit:
		var k := h / FIG_H * sit_scale
		var d := (sit_feet - sit_anchor) * k
		at = Vector2(d.x * facing, d.y)
		w = h * 0.2
	elif seated:
		return   # обрезанный по бёдрам спрайт — ног нет, тени тоже
	for i in 4:
		var r := w * (1.0 - i * 0.2)
		draw_set_transform(at, 0.0, Vector2(1.0, 0.22))
		draw_circle(Vector2.ZERO, r, Color(0.05, 0.03, 0.04, 0.1 + i * 0.05))
	draw_set_transform(Vector2.ZERO)
