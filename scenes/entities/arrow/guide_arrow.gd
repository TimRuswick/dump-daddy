class_name GuideArrow
extends Node3D
## The big arrow above the truck. Points at the next stop.

@export var truck: Truck
## Height above the truck, and how far in front.
@export_range(0.0, 20.0, 0.1, "suffix:m") var height: float = 7.4
@export_range(-10.0, 20.0, 0.1, "suffix:m") var forward: float = 1.5
## How quickly it swings around to a new direction, per second.
@export_range(1.0, 60.0, 0.5) var follow: float = 14.0
## How far its flat side leans towards the camera. 0 lies flat, 90 faces the camera.
@export_range(0.0, 90.0, 1.0, "suffix:°") var tilt: float = 52.0

## Material of the arrow model. Each target gives it its color.
@export var material: StandardMaterial3D

var _goal: Vector3 = Vector3.INF
var _yaw: float = 0.0

@onready var _punch: Punch = %Punch


func _ready() -> void:
	visible = false
	for node: Node in %Model.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_override = material
		(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Points at a place in this color. The same goal again changes nothing.
func aim(goal: Vector3, color: Color) -> void:
	if _goal.distance_squared_to(goal) < 1.0 and visible:
		return
	_goal = goal
	material.albedo_color = color
	visible = true
	_punch.play()


func hide_arrow() -> void:
	_goal = Vector3.INF
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	var at: Transform3D = truck.get_global_transform_interpolated()
	global_position = at.origin + Vector3.UP * height - at.basis.z * forward
	var to: Vector3 = _goal - at.origin
	_yaw = lerp_angle(_yaw, atan2(-to.x, -to.z), 1.0 - exp(-follow * delta / Engine.time_scale))
	var right: Vector3 = get_viewport().get_camera_3d().global_basis.x
	right.y = 0.0
	basis = Basis(right.normalized(), deg_to_rad(tilt)) * Basis(Vector3.UP, _yaw)
