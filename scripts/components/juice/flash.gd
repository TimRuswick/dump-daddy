class_name Flash
extends JuiceNode
## Flashes a 2D or UI target toward a color and back. Respects the reduced flashing option.

## Color at the peak. Values above 1 make it glow.
@export var color: Color = Color(1.8, 1.8, 1.8)
## Seconds to fade back.
@export_range(0.02, 1.0, 0.01, "suffix:s") var duration: float = 0.15

var _rest: Color = Color.WHITE
var _tween: Tween


func _ready() -> void:
	super()
	_rest = (target as CanvasItem).modulate


func play(power: float = 1.0) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var item: CanvasItem = target as CanvasItem
	item.modulate = _rest.lerp(color, clampf(power * JuiceSettings.current().flash_scale(), 0.0, 1.0))
	_tween = create_tween()
	_tween.set_ignore_time_scale(true)
	_tween.tween_property(item, ^"modulate", _rest, duration).set_ease(Tween.EASE_OUT)
