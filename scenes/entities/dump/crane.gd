class_name Crane
extends StaticBody3D
## The dump's crane. Its arm swings slowly, so the dump is easy to spot from far away.

## Furthest the arm swings to each side, and seconds for a full swing.
@export_range(0.0, 180.0, 1.0, "suffix:°") var swing: float = 38.0
@export_range(1.0, 120.0, 1.0, "suffix:s") var period: float = 18.0

var _time: float = 0.0

@onready var _jib: Node3D = find_child("Jib", true, false) as Node3D


func _process(delta: float) -> void:
	_time += delta
	_jib.rotation.y = sin(_time / period * TAU) * deg_to_rad(swing)
