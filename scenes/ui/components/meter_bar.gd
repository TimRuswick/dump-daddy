@tool
class_name MeterBar
extends Control
## A bar that fills, with a text on it: methane, freshness, the fuse, the tip chain.

## strings.csv key shown on the bar. Empty = no text.
@export var label_key: String = "":
	set(v):
		label_key = v
		_refresh()
## Color of the filled part.
@export var fill_color: Color = Color(0.56, 0.72, 0.05):
	set(v):
		if v != fill_color:
			fill_color = v
			_refresh()
## How full it is.
@export_range(0.0, 1.0, 0.01) var value: float = 1.0:
	set(v):
		if is_equal_approx(v, value):
			return
		if v > value + 0.03 and punch_on_gain and is_node_ready() and not Engine.is_editor_hint():
			(%Punch as Punch).play()
		value = v
		if is_node_ready():
			(%Bar as ProgressBar).value = v
## Punches when it jumps up.
@export var punch_on_gain: bool = false

var _fill: StyleBoxFlat


func _ready() -> void:
	_fill = (%Bar as ProgressBar).get_theme_stylebox(&"fill").duplicate() as StyleBoxFlat
	(%Bar as ProgressBar).add_theme_stylebox_override(&"fill", _fill)
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	(%Bar as ProgressBar).value = value
	_fill.bg_color = fill_color
	(%Text as Label).text = label_key
