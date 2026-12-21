class_name TitleScreen
extends Control
## Logo and buttons over the live town.

signal play_pressed
signal quit_pressed


func _ready() -> void:
	(%Play as Button).pressed.connect(play_pressed.emit)
	(%Quit as Button).pressed.connect(quit_pressed.emit)
	(%Quit as Button).visible = not OS.has_feature("web")
	visibility_changed.connect(_on_shown)
	_on_shown()


func _on_shown() -> void:
	if is_visible_in_tree():
		(%Play as Button).grab_focus.call_deferred()
