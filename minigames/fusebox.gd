## Электрощиток в прихожей (путь Б): в темноте видно только пятно фонарика у курсора.
## Подписи на автоматах — карандашом. Нужен автомат «Зал, коридор».
extends Closeup

const LEVER_X := [715.0, 825.0, 935.0, 1045.0, 1160.0, 1285.0, 1410.0]
const LEVER_Y := 612.0
const LABELS := ["кухня", "плита", "ванная", "зал+кор.", "комната", "холод.", "звонок"]
const TARGET := 3

var off := [false, false, false, false, false, false, false]
var _dark: ColorRect
var _mat: ShaderMaterial
var _end_t := -1.0

const SHADER := """
shader_type canvas_item;
uniform vec2 spot = vec2(960.0, 540.0);
uniform float radius = 210.0;
void fragment() {
	float d = distance(UV * vec2(1920.0, 1080.0), spot);
	COLOR = vec4(0.0, 0.0, 0.02, smoothstep(radius * 0.55, radius, d) * 0.96);
}
"""


func _init() -> void:
	art = "fusebox"


func _build() -> void:
	_dark = ColorRect.new()
	_dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_dark.material = _mat
	add_child(_dark)
	move_child(_dark, canvas.get_index())   # темнота над картинкой, но под подписями и подсказкой
	hint.text = "Посвети на автоматы. Нужен тот, что на зал и коридор."


func lever_at(p: Vector2) -> int:
	for i in LEVER_X.size():
		if Rect2(pt(LEVER_X[i] - 50.0, 420.0), Vector2(100.0, 330.0)).has_point(p):
			return i
	return -1


func _click(pos: Vector2, _button: int) -> void:
	if _end_t >= 0.0:
		return
	var i := lever_at(pos)
	if i < 0 or off[i]:
		return
	off[i] = true
	if i == TARGET:
		hint.text = "Щёлк. В зале погас телевизор."
		_end_t = 0.0
	else:
		hint.text = "Щёлк — не тот. «%s». Вернула обратно." % LABELS[i]
		off[i] = false


func _tick(dt: float) -> void:
	_mat.set_shader_parameter("spot", VCursor.pos)
	if _end_t >= 0.0:
		_end_t += dt
		if _end_t > 1.4:
			close(true)


func _paint() -> void:
	var spot := VCursor.pos
	for i in LEVER_X.size():
		var c := pt(LEVER_X[i], 468.0)
		var a := clampf(1.0 - (c.distance_to(spot) - 120.0) / 120.0, 0.0, 1.0)
		if a > 0.0:
			text_at(Vector2(c.x - 52.0, c.y), LABELS[i], 19, Color(0.2, 0.17, 0.25, a), 104.0)
		if off[i]:
			canvas.draw_rect(Rect2(pt(LEVER_X[i] - 26.0, LEVER_Y - 40.0), Vector2(52, 30)), Color(0.08, 0.07, 0.06, 0.9))
