## Слой пост-эффекта Изнанки поверх мира (под HUD и диалогами).
extends CanvasLayer

var _rect: ColorRect
var _mat: ShaderMaterial
var _cassette := 0.0   # плавно нарастает/спадает при включении Кассеты


func _ready() -> void:
	layer = 50
	_rect = ColorRect.new()
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://fx/underside.gdshader")
	_rect.material = _mat
	add_child(_rect)


func set_warp_scale(v: float) -> void:
	_mat.set_shader_parameter("warp_scale", v)


func _process(dt: float) -> void:
	_cassette = move_toward(_cassette, 1.0 if AudioDirector.cassette_on else 0.0, dt * 3.0)
	_mat.set_shader_parameter("cassette", _cassette)
	_mat.set_shader_parameter("meter", Meltdown.level / 100.0 if Meltdown.enabled else 0.0)
	_mat.set_shader_parameter("underside", Meltdown.underside)
