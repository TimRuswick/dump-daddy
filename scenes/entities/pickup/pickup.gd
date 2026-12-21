class_name Pickup
extends Node3D
## A piece of trash on the curb, lit up so it can be seen from down the street. When the truck
## passes close enough it flies into the bed. Reused for every job.

## The piece arrived in the bed.
signal landed

@export_group("Flight")
## Seconds from the curb to the bed.
@export_range(0.05, 2.0, 0.01, "suffix:s") var flight_seconds: float = 0.34
## How high it arcs above a straight line.
@export_range(0.0, 20.0, 0.5, "suffix:m") var arc_height: float = 4.5
## Turns it makes on the way.
@export_range(0.0, 5.0, 0.25) var flips: float = 1.0

@export_group("Beacon")
## How far the pointer bobs, and how often.
@export_range(0.0, 3.0, 0.05, "suffix:m") var bob_height: float = 0.45
@export_range(0.1, 5.0, 0.1, "suffix:Hz") var bob_speed: float = 1.6
@export_range(-720.0, 720.0, 10.0, "suffix:°/s") var spin_speed: float = 140.0

@export_group("Materials")
## Material of the ring and pointer, and of the light beam. Each job gives them its color.
@export var solid_material: StandardMaterial3D
@export var beam_material: StandardMaterial3D

## Waiting on the curb to be grabbed.
var is_waiting: bool = false

var _target: Node3D
var _from: Vector3
var _flown: float = 0.0
var _piece: Node3D
var _time: float = 0.0
var _pointer_height: float = 0.0

@onready var _beacon: Node3D = %Beacon
@onready var _pointer: Node3D = %Pointer
@onready var _pop: PopIn = %PopIn


func _ready() -> void:
	_pointer_height = _pointer.position.y
	for node: Node in _beacon.find_children("*", "MeshInstance3D", true, false):
		if node != %Beam:
			(node as MeshInstance3D).material_override = solid_material
	clear()


## Puts a piece of trash on the curb.
func place(at: Transform3D, trash: TrashDef, model: PackedScene) -> void:
	clear()
	global_transform = at
	reset_physics_interpolation()
	_piece = model.instantiate() as Node3D
	add_child(_piece)
	solid_material.albedo_color = trash.color
	beam_material.albedo_color = Color(trash.color, beam_material.albedo_color.a)
	is_waiting = true
	_beacon.visible = true
	visible = true
	set_process(true)
	_pop.play()


## Sends the piece flying to target, following it as it moves.
func fly_to(target: Node3D) -> void:
	is_waiting = false
	_beacon.visible = false
	_target = target
	_flown = 0.0
	_from = _piece.global_position


## Nothing here, until the next job.
func clear() -> void:
	is_waiting = false
	_target = null
	visible = false
	set_process(false)
	if _piece != null:
		_piece.queue_free()
		_piece = null


func _process(delta: float) -> void:
	_time += delta
	if _target == null:
		_pointer.position.y = _pointer_height + sin(_time * bob_speed * TAU) * bob_height
		_pointer.rotation.y = _time * deg_to_rad(spin_speed)
		return
	# Real seconds, so a hit pause never delays the catch.
	_flown = minf(_flown + delta / Engine.time_scale / flight_seconds, 1.0)
	var to: Vector3 = _target.global_position
	if _target.is_inside_tree() and is_physics_interpolated_and_enabled():
		to = _target.get_global_transform_interpolated().origin
	_piece.global_position = _from.lerp(to, _flown) + Vector3.UP * sin(_flown * PI) * arc_height
	_piece.rotation.x = _flown * flips * TAU
	_piece.scale = Vector3.ONE * lerpf(1.0, 0.7, _flown)
	if _flown >= 1.0:
		clear()
		landed.emit()
