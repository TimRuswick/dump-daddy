@tool
class_name KeyPrompt
extends PanelContainer
## A key cap and what it does. Shows the gamepad name while a gamepad is in use.

## strings.csv key of the keyboard name.
@export var key_name: String = "KEY_SPACE":
	set(v):
		key_name = v
		_refresh()
## strings.csv key of the gamepad name.
@export var pad_name: String = "PAD_A":
	set(v):
		pad_name = v
		_refresh()
## strings.csv key of what it does.
@export var action_key: String = "PROMPT_DRIFT":
	set(v):
		action_key = v
		_refresh()

var _use_pad: bool = false


func _ready() -> void:
	set_process_input(not Engine.is_editor_hint())
	_refresh()


func _input(event: InputEvent) -> void:
	var pad: bool = event is InputEventJoypadButton or event is InputEventJoypadMotion
	if pad != _use_pad and (pad or event is InputEventKey):
		_use_pad = pad
		_refresh()


func _refresh() -> void:
	if is_node_ready():
		(%Key as Label).text = pad_name if _use_pad else key_name
		(%Action as Label).text = action_key
