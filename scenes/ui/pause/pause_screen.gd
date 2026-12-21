class_name PauseScreen
extends Control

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
