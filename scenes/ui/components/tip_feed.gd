class_name TipFeed
extends VBoxContainer
## Short lines for tips and fines, newest at the bottom. Its labels are reused, oldest first.

## Seconds a line stays.
@export_range(0.2, 5.0, 0.1, "suffix:s") var stay_seconds: float = 1.3
## Seconds it takes to fade.
@export_range(0.0, 1.0, 0.01, "suffix:s") var fade_seconds: float = 0.15

var _tweens: Dictionary[Label, Tween] = {}


func _ready() -> void:
	clear()


## text is finished text, already translated.
func add_line(text: String, color: Color) -> void:
	var line: Label = get_child(0) as Label
	move_child(line, -1)
	if _tweens.has(line):
		_tweens[line].kill()
	line.text = text
	line.self_modulate = color
	line.modulate.a = 1.0
	(line.get_child(0) as Punch).play()
	var tween: Tween = line.create_tween().set_ignore_time_scale(true)
	tween.tween_interval(stay_seconds)
	tween.tween_property(line, ^"modulate:a", 0.0, fade_seconds)
	_tweens[line] = tween


func clear() -> void:
	for node: Node in get_children():
		(node as Label).modulate.a = 0.0
