class_name PauseScreen
extends Control
## Stops the shift. Handles the pause key itself, because the game behind it is asleep.

signal resume_pressed
signal restart_pressed
signal title_pressed


func _ready() -> void:
	(%Resume as Button).pressed.connect(resume_pressed.emit)
	(%Restart as Button).pressed.connect(restart_pressed.emit)
	(%ToTitle as Button).pressed.connect(title_pressed.emit)
	visibility_changed.connect(func() -> void:
		if is_visible_in_tree():
			(%Resume as Button).grab_focus.call_deferred())


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		resume_pressed.emit()
