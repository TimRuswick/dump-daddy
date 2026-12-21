@tool
class_name StatRow
extends HBoxContainer
## One line of the results: what, and how much.

## strings.csv key.
@export var label_key: String = "STAT_MONEY":
	set(v):
		label_key = v
		if is_node_ready():
			(%Name as Label).text = v
## Text in front of the number.
@export var prefix: String = ""


func _ready() -> void:
	(%Name as Label).text = label_key
	(%Count as CountUpLabel).prefix = prefix


## Counts up from zero.
func set_value(v: int) -> void:
	(%Count as CountUpLabel).set_value(0, true)
	(%Count as CountUpLabel).set_value(v)
