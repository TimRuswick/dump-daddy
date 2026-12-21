@tool
class_name IconCounter
extends PanelContainer
## An icon and a number that counts up and punches when it changes.

## Picture left of the number. Empty = none.
@export var icon: Texture2D:
	set(v):
		icon = v
		_refresh()
## Text in front of the number.
@export var prefix: String = "$":
	set(v):
		prefix = v
		_refresh()


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	if is_node_ready():
		(%Icon as TextureRect).texture = icon
		(%Icon as TextureRect).visible = icon != null
		(%Count as CountUpLabel).prefix = prefix


## instant skips the counting, for the start of a shift.
func set_value(v: int, instant: bool = false) -> void:
	(%Count as CountUpLabel).set_value(v, instant)
