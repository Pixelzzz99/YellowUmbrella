## Мира: ходит к точке клика в пределах полосы пола локации.
class_name PlayerChar
extends GameCharacter

signal arrived

var speed := 360.0
var _target := Vector2.ZERO


func walk_to(p: Vector2) -> void:
	if seated:
		return
	_target = p
	if global_position.distance_to(p) < 4.0:
		walking = false
		_emit_arrived.call_deferred()
		return
	walking = true
	facing = 1 if p.x >= global_position.x else -1


func stop() -> void:
	walking = false


func _emit_arrived() -> void:
	arrived.emit()


func _process(dt: float) -> void:
	super(dt)
	if walking:
		# Выносливость <30% — Мира еле переставляет ноги
		var tired := 0.65 if Meltdown.model.is_low_stamina() else 1.0
		var step := speed * tired * depth_scale() * dt
		var to := _target - global_position
		if to.length() <= step:
			global_position = _target
			walking = false
			arrived.emit()
		else:
			global_position += to.normalized() * step
	GameState.player_pos = global_position
