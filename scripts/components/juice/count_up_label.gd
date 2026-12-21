class_name CountUpLabel
extends JuiceNode
## Counts a Label up or down to a new number instead of snapping.

## Seconds to reach the new number.
@export_range(0.0, 2.0, 0.01, "suffix:s") var duration: float = 0.3
## Punch to play when the number changes. Optional.
@export var punch: Punch

var value: int = 0

var _tween: Tween


func set_value(to: int, instant: bool = false) -> void:
	var from: int = value
	value = to
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if instant or from == to or duration <= 0.0:
		_show(to)
		return
	_tween = create_tween()
	_tween.set_ignore_time_scale(true)
	_tween.tween_method(_show, from, to, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if punch != null:
		punch.play()


func _show(number: int) -> void:
	(target as Label).text = str(number)
