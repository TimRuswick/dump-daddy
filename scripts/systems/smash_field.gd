class_name SmashField
extends Node
## Cleans up after the truck: smashed things shrink away, and stand again once the truck is far off.

@export var truck: Truck
## The truck must be at least this far away before a thing comes back.
@export_range(20.0, 400.0, 5.0, "suffix:m") var return_distance: float = 95.0
## Seconds a thing takes to shrink away.
@export_range(0.05, 2.0, 0.05, "suffix:s") var shrink_seconds: float = 0.3

var _down: Array[Smashable] = []


func _ready() -> void:
	truck.smashed.connect(func(thing: Smashable) -> void: _down.append(thing))


## Everything stands again at once, for a new shift.
func reset() -> void:
	for thing: Smashable in _down:
		thing.restore()
	_down.clear()


func _physics_process(delta: float) -> void:
	for i: int in range(_down.size() - 1, -1, -1):
		var thing: Smashable = _down[i]
		thing.smashed_for += delta
		if thing.visible:
			var over: float = thing.smashed_for - thing.stay_seconds
			if over >= shrink_seconds:
				thing.put_away()
			elif over > 0.0:
				thing.shrink(1.0 - over / shrink_seconds)
		elif thing.smashed_for > thing.return_seconds \
				and thing.home_position().distance_to(truck.global_position) > return_distance:
			thing.restore()
			_down.remove_at(i)
