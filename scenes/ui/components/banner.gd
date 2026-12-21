class_name Banner
extends VBoxContainer
## The big line across the screen for things the player must notice. Never blocks anything: it pops
## in, stays briefly and goes. A new message replaces the old one at once.

## Seconds it stays.
@export_range(0.2, 6.0, 0.05, "suffix:s") var stay_seconds: float = 1.5
## Seconds it takes to shrink away.
@export_range(0.0, 1.0, 0.01, "suffix:s") var leave_seconds: float = 0.1

var _tween: Tween


func _ready() -> void:
	visible = false


## head and sub are finished text, already translated.
func show_message(head: String, sub: String, color: Color, stay: float = stay_seconds) -> void:
	dismiss()
	(%Head as Label).text = head
	(%Head as Label).modulate = color
	(%Sub as Label).text = sub
	(%Sub as Label).visible = sub != ""
	visible = true
	_tween = create_tween().set_ignore_time_scale(true)
	_tween.tween_interval(stay)
	_tween.tween_property(self, ^"modulate:a", 0.0, leave_seconds)
	_tween.tween_callback(hide)


func dismiss() -> void:
	if _tween != null:
		_tween.kill()
	modulate.a = 1.0
	visible = false
