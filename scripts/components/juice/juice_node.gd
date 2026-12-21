class_name JuiceNode
extends Node
## Base for juice components. Add one as a child of the thing it should animate.
## Scale effects on the same target replace each other, so they never fight.

const SCALE_TWEEN: StringName = &"juice_scale_tween"
const REST_SCALE: StringName = &"juice_rest_scale"

## Node to animate: a Control, Node2D or Node3D. Empty means the parent.
@export var target: Node


func _ready() -> void:
	if target == null:
		target = get_parent()
	if not target.has_meta(REST_SCALE):
		target.set_meta(REST_SCALE, target.get(&"scale"))


## Starts a tween for the target's scale and stops the one already running on it.
func _scale_tween() -> Tween:
	if target.has_meta(SCALE_TWEEN):
		var old: Tween = target.get_meta(SCALE_TWEEN) as Tween
		if old != null and old.is_valid():
			old.kill()
	var tween: Tween = target.create_tween()
	tween.set_ignore_time_scale(true)
	target.set_meta(SCALE_TWEEN, tween)
	return tween


## Sets the scale as a multiple of the resting scale. x is width (and depth in 3D), y is height.
func _apply_scale(factor: Vector2) -> void:
	var control: Control = target as Control
	if control != null:
		control.pivot_offset = control.size * 0.5
	var rest: Variant = target.get_meta(REST_SCALE)
	if rest is Vector3:
		var r: Vector3 = rest
		target.set(&"scale", Vector3(r.x * factor.x, r.y * factor.y, r.z * factor.x))
	else:
		var r: Vector2 = rest
		target.set(&"scale", r * factor)


func _strength() -> float:
	return JuiceSettings.current().intensity
