class_name TownCar
extends Smashable
## A car the truck can launch. With a loop it drives around town, without one it's parked.

@export_group("Traffic")
## Road loop it follows. Empty is parked.
@export var loop: Path3D
## Where on the loop it starts, 0 to 1.
@export_range(0.0, 1.0, 0.01) var start_share: float = 0.0
@export_range(0.0, 40.0, 0.5, "suffix:m/s") var cruise_speed: float = 9.0
## How quickly it speeds up and brakes.
@export_range(1.0, 40.0, 0.5, "suffix:m/s²") var pickup: float = 10.0

## Set by Traffic when something is in the way.
var must_wait: bool = false

var _along: float = 0.0
var _speed: float = 0.0
var _wheels: Array[Node3D] = []


func _ready() -> void:
	super()
	add_to_group(&"cars")
	set_physics_process(loop != null)
	if loop == null:
		return
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	for tag: String in ["WheelFL", "WheelFR", "WheelRL", "WheelRR"]:
		var wheel: Node3D = find_child(tag, true, false) as Node3D
		if wheel != null:
			_wheels.append(wheel)
	to_start()


## Back to its starting place on the loop.
func to_start() -> void:
	if loop == null:
		return
	_along = start_share * loop.curve.get_baked_length()
	_speed = cruise_speed
	_follow()
	reset_physics_interpolation()


func home_position() -> Vector3:
	return super() if loop == null else loop.to_global(loop.curve.sample_baked(_along))


func restore() -> void:
	super()
	if loop != null:
		_follow()
		reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	if is_smashed:
		return
	_speed = move_toward(_speed, 0.0 if must_wait else cruise_speed, pickup * delta)
	_along = fposmod(_along + _speed * delta, loop.curve.get_baked_length())
	_follow()
	for wheel: Node3D in _wheels:
		wheel.rotate_object_local(Vector3.RIGHT, -_speed * delta / 0.42)


func _follow() -> void:
	var length: float = loop.curve.get_baked_length()
	var at: Vector3 = loop.to_global(loop.curve.sample_baked(_along))
	var ahead: Vector3 = loop.to_global(loop.curve.sample_baked(fposmod(_along + 2.5, length)))
	if at.distance_squared_to(ahead) > 0.01:
		global_transform = Transform3D(Basis.looking_at(ahead - at), at)
