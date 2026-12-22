class_name TruckVisual
extends Node3D
## Lean, wheels, tipping body, tailgate and load of the truck above it. Looks only.

## The bed finished tipping and started back down.
signal tipped

@export_group("Lean")
## How far the body rolls in a hard turn and pitches when braking or speeding up.
@export_range(0.0, 30.0, 0.5, "suffix:°") var roll: float = 6.0
@export_range(0.0, 30.0, 0.5, "suffix:°") var drift_roll: float = 9.0
@export_range(0.0, 30.0, 0.5, "suffix:°") var pitch: float = 4.0
## Nose angle in the air per m/s of climbing or falling.
@export_range(0.0, 5.0, 0.05, "suffix:°") var air_pitch: float = 1.4
## How quickly the body follows, per second.
@export_range(1.0, 40.0, 0.5) var follow: float = 9.0

@export_group("Wheels")
@export_range(0.0, 60.0, 1.0, "suffix:°") var steer_angle: float = 30.0
@export_range(0.1, 3.0, 0.01, "suffix:m") var wheel_radius: float = 0.92

@export_group("Bed")
## Tipping angle, and seconds up, held and down. The truck can drive the whole time.
@export_range(0.0, 90.0, 1.0, "suffix:°") var tip_angle: float = 45.0
## How far the tailgate swings open while the body is up.
@export_range(0.0, 140.0, 1.0, "suffix:°") var gate_angle: float = 105.0
@export_range(0.05, 2.0, 0.05, "suffix:s") var tip_up_seconds: float = 0.28
@export_range(0.0, 2.0, 0.05, "suffix:s") var tip_hold_seconds: float = 0.55
@export_range(0.05, 2.0, 0.05, "suffix:s") var tip_down_seconds: float = 0.35
## Height of the load in the hopper when empty and full, and how quickly it rises.
@export var pile_low: float = -0.95
@export var pile_high: float = -0.2
@export_range(1.0, 40.0, 0.5) var pile_follow: float = 12.0

## How full the hopper looks, 0 to 1.
var load_share: float = 0.0

var _spin: float = 0.0
var _last_speed: float = 0.0
var _push: float = 0.0
var _pile_now: float = 0.0
var _tween: Tween
var _front: Array[Node3D] = []
var _rear: Array[Node3D] = []

@onready var _truck: Truck = get_parent() as Truck
@onready var _bed: Node3D = %Model.find_child("Bed", true, false) as Node3D
@onready var _gate: Node3D = %Model.find_child("Tailgate", true, false) as Node3D
@onready var _pile: Node3D = %LoadPile
@onready var catch_point: Marker3D = %CatchPoint
@onready var _bed_punch: Punch = %BodyPunch
@onready var _squash: SquashStretch = %Squash


func _ready() -> void:
	for tag: String in ["WheelFL", "WheelFR"]:
		_front.append(%Model.find_child(tag, true, false) as Node3D)
	for tag: String in ["WheelRL", "WheelRR"]:
		_rear.append(%Model.find_child(tag, true, false) as Node3D)
	_truck.landed.connect(func(_air: float, impact: float) -> void: _squash.play(clampf(impact / 14.0, 0.2, 1.4)))


## A piece of trash landed in the hopper.
func bump_load() -> void:
	_bed_punch.play()


## Opens the tailgate, tips the body and closes both again.
func tip() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_ignore_time_scale(true)
	_tween.tween_property(_bed, ^"rotation:x", deg_to_rad(tip_angle), tip_up_seconds) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_gate, ^"rotation:x", -deg_to_rad(gate_angle), tip_up_seconds) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(tip_hold_seconds)
	_tween.tween_callback(tipped.emit)
	_tween.tween_property(_bed, ^"rotation:x", 0.0, tip_down_seconds) \
			.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_gate, ^"rotation:x", 0.0, tip_down_seconds) \
			.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


## Bed down and empty at once, for a new shift.
func reset() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_bed.rotation.x = 0.0
	_gate.rotation.x = 0.0
	load_share = 0.0
	_pile_now = 0.0
	rotation = Vector3.ZERO


func _process(delta: float) -> void:
	delta /= Engine.time_scale
	var blend: float = 1.0 - exp(-follow * delta)
	var ratio: float = clampf(_truck.speed_ratio(), 0.0, 1.4)
	var accel: float = (_truck.forward_speed - _last_speed) / maxf(delta, 0.001)
	_last_speed = _truck.forward_speed
	_push = lerpf(_push, clampf(accel / 30.0, -1.0, 1.0), blend)
	var most: float = drift_roll if _truck.drifting else roll
	var nose: float = deg_to_rad(pitch) * _push
	if not _truck.airborne:
		# Follow the slope of a ramp.
		var up: Vector3 = _truck.global_basis.inverse() * _truck.get_floor_normal()
		nose += atan2(up.z, up.y)
	else:
		nose += deg_to_rad(air_pitch) * clampf(_truck.velocity.y, -16.0, 16.0)
	rotation.x = lerp_angle(rotation.x, nose, blend)
	rotation.z = lerp_angle(rotation.z, deg_to_rad(most) * _truck.wheel() * minf(ratio, 1.0), blend)

	_spin = fposmod(_spin - _truck.forward_speed * delta / wheel_radius, TAU)
	for w: Node3D in _rear:
		w.rotation.x = _spin
	for w: Node3D in _front:
		w.basis = Basis(Vector3.UP, -_truck.wheel() * deg_to_rad(steer_angle)) * Basis(Vector3.RIGHT, _spin)

	_pile_now = lerpf(_pile_now, load_share, 1.0 - exp(-pile_follow * delta))
	_pile.visible = _pile_now > 0.01
	_pile.position.y = lerpf(pile_low, pile_high, _pile_now)
