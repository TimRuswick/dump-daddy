class_name SkidMarks
extends MultiMeshInstance3D
## Dark marks the rear wheels leave during a drift. A fixed set of marks: the oldest is reused.

## Distance between two marks of one wheel.
@export_range(0.1, 2.0, 0.05, "suffix:m") var spacing: float = 0.6
## How many marks stay on the road.
@export_range(10, 1000, 10) var amount: int = 240
## How far each rear wheel is from the middle of the truck, and how far behind it.
@export var wheel_offset: Vector2 = Vector2(1.68, 2.55)
## Height of the marks above the ground.
@export_range(0.0, 0.2, 0.005, "suffix:m") var lift: float = 0.06

var _next: int = 0
var _last_at: Vector3 = Vector3.INF

@onready var _truck: Truck = owner as Truck


func _ready() -> void:
	multimesh = multimesh.duplicate() as MultiMesh
	multimesh.instance_count = amount
	clear()


## Wipes the road clean.
func clear() -> void:
	for i: int in amount:
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	_last_at = Vector3.INF


func _physics_process(_delta: float) -> void:
	if not _truck.drifting or _truck.airborne:
		_last_at = Vector3.INF
		return
	var at: Vector3 = _truck.global_position
	if _last_at == Vector3.INF:
		_last_at = at
		return
	var moved: Vector3 = at - _last_at
	if moved.length() < spacing:
		return
	_last_at = at
	var turn: Basis = Basis.looking_at(moved.normalized(), Vector3.UP).scaled_local(Vector3(1.0, 1.0, moved.length()))
	for side: float in [-1.0, 1.0]:
		var spot: Vector3 = _truck.global_transform * Vector3(side * wheel_offset.x, lift, wheel_offset.y)
		multimesh.set_instance_transform(_next, Transform3D(turn, spot))
		_next = (_next + 1) % amount
