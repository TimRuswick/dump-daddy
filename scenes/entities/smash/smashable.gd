class_name Smashable
extends RigidBody3D
## Something the truck can run over: stands still until it's hit, then flies.
## One scene per thing in scenes/entities/smash/. Money and feel come from its SmashDef.

## Physics layers from the project settings.
const LAYER_PROPS: int = 1 << 2
const LAYER_DEBRIS: int = 1 << 3

@export var def: SmashDef

@export_group("Cleanup")
## Seconds it lies around before it shrinks away.
@export_range(0.5, 30.0, 0.5, "suffix:s") var stay_seconds: float = 5.0
## Seconds until it may stand back up, once the truck is far away.
@export_range(1.0, 300.0, 1.0, "suffix:s") var return_seconds: float = 35.0

var is_smashed: bool = false
## Seconds since it was hit. The SmashField counts it.
var smashed_for: float = 0.0

var _home: Transform3D

@onready var _model: Node3D = $Model


func _ready() -> void:
	_home = transform
	freeze = true
	# Static costs the physics engine nothing. Only cars that drive need the moving kind.
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	collision_layer = LAYER_PROPS
	collision_mask = 0
	add_to_group(&"smashables")


## Middle of the thing in world space, for effects.
func middle() -> Vector3:
	return to_global(center_of_mass)


func smash(truck_velocity: Vector3, truck_at: Vector3) -> void:
	if is_smashed:
		return
	is_smashed = true
	smashed_for = 0.0
	collision_layer = LAYER_DEBRIS
	collision_mask = 1 | (1 << 1)  # ground, solid
	reset_physics_interpolation()
	freeze = false
	var fast: float = truck_velocity.length()
	var aside: Vector3 = global_position - truck_at
	aside.y = 0.0
	aside = aside.normalized() * fast * 0.35
	linear_velocity = truck_velocity * def.throw_forward + aside \
			+ Vector3.UP * (def.throw_up + fast * def.throw_up_per_speed)
	# Spin follows the push, so things tumble forward. The id keeps it the same every run.
	var wobble: float = sin(float(get_index()) * 12.9)
	var axis: Vector3 = Vector3.UP.cross(truck_velocity.normalized()) + Vector3.UP * wobble * 0.6
	angular_velocity = axis * def.spin * clampf(fast / 20.0, 0.4, 1.4)


## Where it will stand again, so it never pops up in front of the player.
func home_position() -> Vector3:
	return (get_parent() as Node3D).global_transform * _home.origin


## Shrinks the model away: 1 is full size, 0 is gone.
func shrink(size: float) -> void:
	_model.scale = Vector3.ONE * maxf(size, 0.001)


## Stands back up where it was, as if nothing happened.
func restore() -> void:
	is_smashed = false
	smashed_for = 0.0
	freeze = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	collision_layer = LAYER_PROPS
	collision_mask = 0
	transform = _home
	_model.scale = Vector3.ONE
	visible = true
	reset_physics_interpolation()


## Gone from sight and from physics until restore().
func put_away() -> void:
	freeze = true
	collision_layer = 0
	collision_mask = 0
	visible = false
