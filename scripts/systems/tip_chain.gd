class_name TipChain
extends Node
## Tips for stunts and smashes. Quick ones after each other build a chain with a growing
## multiplier, which pays out when it runs dry.

## A tip joined the chain.
signal added(name_key: String, value: int, count: int)
## The chain paid out.
signal banked(amount: int, count: int)

@export var rules: RunRules
@export var truck: Truck

var count: int = 0
## Tips in the chain, before the multiplier.
var sum: int = 0
## Seconds left before it pays out.
var left: float = 0.0


func multiplier() -> float:
	return minf(1.0 + maxi(count - 1, 0) * rules.chain_step, rules.chain_most)


func add(name_key: String, value: int, boost: float = 0.0) -> void:
	count += 1
	sum += value
	left = rules.chain_seconds
	truck.add_boost(boost)
	added.emit(name_key, value, count)


func reset() -> void:
	count = 0
	sum = 0
	left = 0.0


## Pays out right now.
func bank() -> void:
	if count == 0:
		return
	var amount: int = roundi(sum * multiplier())
	var steps: int = count
	reset()
	banked.emit(amount, steps)


func _physics_process(delta: float) -> void:
	if count == 0:
		return
	left -= delta / Engine.time_scale
	if left <= 0.0:
		bank()
