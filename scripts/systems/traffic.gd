class_name Traffic
extends Node
## Keeps the driving cars from running into each other. A car waits for the one ahead of it.

## Seconds between checks. Traffic doesn't need more.
@export_range(0.02, 1.0, 0.01, "suffix:s") var check_every: float = 0.1
## How far ahead a car looks.
@export_range(2.0, 30.0, 0.5, "suffix:m") var look_ahead: float = 10.0
## A car that has waited this long goes anyway, so a crossing can never lock up.
@export_range(0.5, 20.0, 0.5, "suffix:s") var patience: float = 2.5

var _cars: Array[TownCar] = []
var _waited: Dictionary[TownCar, float] = {}
var _left: float = 0.0


func _ready() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"cars"):
		var car: TownCar = node as TownCar
		if car.loop != null:
			_cars.append(car)
			_waited[car] = 0.0


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	_left = check_every
	for i: int in _cars.size():
		var car: TownCar = _cars[i]
		if car.is_smashed:
			continue
		var blocked: bool = _is_blocked(i)
		_waited[car] = _waited[car] + check_every if blocked else maxf(_waited[car] - check_every * 2.0, 0.0)
		car.must_wait = blocked and _waited[car] < patience


func _is_blocked(i: int) -> bool:
	var car: TownCar = _cars[i]
	var nose: Vector3 = -car.global_basis.z
	for j: int in _cars.size():
		var other: TownCar = _cars[j]
		if i == j or other.is_smashed:
			continue
		var to: Vector3 = other.global_position - car.global_position
		var far: float = to.length()
		if far > look_ahead or far < 0.1 or nose.dot(to) / far < 0.75:
			continue
		# Behind someone on the same road: always wait. At a crossing: the lower number goes first.
		if other.loop == car.loop or j < i:
			return true
	return false
