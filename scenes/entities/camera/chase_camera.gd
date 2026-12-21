class_name ChaseCamera
extends Camera3D
## Follows the truck from behind. Pulls back and widens with speed, and moves in when a house is
## in the way.

@export var truck: Truck

@export_group("Framing")
## Distance behind and height above the truck.
@export_range(2.0, 40.0, 0.1, "suffix:m") var distance: float = 13.0
@export_range(0.5, 30.0, 0.1, "suffix:m") var height: float = 6.8
## How far ahead of the truck it looks, and how high.
@export_range(0.0, 40.0, 0.1, "suffix:m") var look_ahead: float = 9.0
@export_range(0.0, 10.0, 0.1, "suffix:m") var look_height: float = 2.4

@export_group("Motion")
## How quickly it swings around behind the truck, per second.
@export_range(0.5, 30.0, 0.1) var turn_follow: float = 5.2
## Share of the drift angle it turns into, so the player sees where the truck is going.
@export_range(0.0, 1.0, 0.05) var drift_look: float = 0.45
## Extra distance at top speed.
@export_range(0.0, 10.0, 0.1, "suffix:m") var speed_pullback: float = 2.0
## View angle at a standstill, at top speed, and extra while boosting.
@export_range(30.0, 120.0, 1.0, "suffix:°") var slow_fov: float = 62.0
@export_range(30.0, 120.0, 1.0, "suffix:°") var fast_fov: float = 76.0
@export_range(0.0, 40.0, 1.0, "suffix:°") var boost_fov: float = 14.0
## How quickly distance and view angle change, per second.
@export_range(0.5, 30.0, 0.5) var speed_follow: float = 5.0

@export_group("Walls")
## Space kept between the camera and a wall.
@export_range(0.0, 3.0, 0.1, "suffix:m") var wall_gap: float = 0.8

var _yaw: float = 0.0
var _pull: float = 0.0
var _reach: float = 1.0
var _ray := PhysicsRayQueryParameters3D.new()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_ray.collision_mask = 1 << 1  # solid


## Jumps straight behind the truck. Call after placing it.
func snap() -> void:
	_yaw = truck.global_rotation.y
	_pull = 0.0
	_reach = 1.0
	fov = slow_fov
	_aim(truck.global_position)


func _process(delta: float) -> void:
	if truck == null or not current:
		return
	delta /= Engine.time_scale
	var at: Transform3D = truck.get_global_transform_interpolated()
	var want: float = at.basis.get_euler().y
	if truck.drifting:
		want -= atan2(truck.side_speed, maxf(truck.forward_speed, 1.0)) * drift_look
	_yaw = lerp_angle(_yaw, want, 1.0 - exp(-turn_follow * delta))
	var ratio: float = clampf(truck.speed_ratio(), 0.0, 1.0)
	var blend: float = 1.0 - exp(-speed_follow * delta)
	_pull = lerpf(_pull, ratio * speed_pullback, blend)
	fov = lerpf(fov, lerpf(slow_fov, fast_fov, ratio) + (boost_fov if truck.boosting else 0.0), blend)
	_aim(at.origin, blend)


func _aim(at: Vector3, blend: float = 1.0) -> void:
	var back: Vector3 = Basis(Vector3.UP, _yaw).z
	var from: Vector3 = at + Vector3.UP * (look_height + 1.5)
	var to: Vector3 = at + back * (distance + _pull) + Vector3.UP * height
	_ray.from = from
	_ray.to = to
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(_ray)
	var room: float = 1.0
	if not hit.is_empty():
		room = clampf((from.distance_to(hit["position"]) - wall_gap) / from.distance_to(to), 0.25, 1.0)
	# In at once, so a wall never fills the screen. Back out gently.
	_reach = room if room < _reach else lerpf(_reach, room, blend * 0.6)
	global_position = from.lerp(to, _reach)
	look_at(at - back * look_ahead + Vector3.UP * look_height)
