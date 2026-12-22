extends TestBase
## Handling: speed, braking, drift, boost, jumps and walls, with fixed inputs on the real map.

var game: Game
var truck: Truck


func _run() -> void:
	game = (load("res://scenes/screens/game/game.tscn") as PackedScene).instantiate() as Game
	add_child(game)
	await frames(2)
	game.play()
	truck = game.truck
	(truck.get_node(^"%PlayerDriver") as PlayerDriver).set_physics_process(false)
	game.shift.time_left = 9999.0

	# Straight down the main street of the Flats, away from the dump.
	await _put(Vector3(-95, 0.1, 0), 90.0)
	truck.throttle = 1.0
	var to_20: float = await _seconds_until(func() -> bool: return truck.forward_speed > 20.0, 6.0, "reaches 20 m/s")
	await frames(100)
	var top: float = truck.forward_speed
	check(top > truck.def.top_speed * 0.9 and top < truck.def.top_speed * 1.05, "top speed %.1f" % top)
	truck.tank = 1.0
	truck.want_boost = true
	await frames(50)
	check(truck.forward_speed > truck.def.top_speed * 1.2, "boost is faster: %.1f" % truck.forward_speed)
	check(truck.tank < 0.8, "boost burns methane")
	truck.want_boost = false
	truck.throttle = 0.0
	truck.brake = 1.0
	var stop: float = await _seconds_until(func() -> bool: return truck.forward_speed < 0.5, 3.0, "brakes to a stop")
	truck.brake = 0.0

	await _wheels_and_gate()

	# Drift: turns tighter than normal driving and slides sideways.
	var plain: float = await _turned(false)
	var drifted: float = await _turned(true)
	check(drifted > plain * 1.2, "drifting turns more: %.0f against %.0f degrees" % [drifted, plain])

	# A ramp on the dump: real air time, and a clean landing.
	var air: Array[float] = []
	truck.landed.connect(func(seconds: float, _impact: float) -> void: air.append(seconds))
	await _put(Vector3(-14, 0.1, 30), 90.0)
	truck.forward_speed = 26.0
	truck.throttle = 1.0
	await _seconds_until(func() -> bool: return air.size() > 0 and air.max() > 0.4, 4.0, "jumps off the ramp (air %s)" % [air])
	check(absf(truck.global_position.y - 0.08) < 0.3, "lands on the ground, y %.2f" % truck.global_position.y)

	# A house: stops the truck, doesn't swallow it, and it can drive away.
	await _put(Vector3(-214.5, 0.1, -58), 0.0)
	var hits: Array[float] = []
	truck.hit_wall.connect(func(strength: float) -> void: hits.append(strength))
	var house: Node3D = _nearest_house(truck.global_position)
	await _put(house.global_position + Vector3(0, 0.1, 21), 0.0)
	truck.forward_speed = 26.0
	truck.throttle = 1.0
	await _seconds_until(func() -> bool: return hits.size() > 0, 3.0, "hits the house")
	check(hits[0] > 0.6, "a hard hit is strong: %.2f" % hits[0])
	await frames(40)
	var from_house: Vector3 = truck.global_position
	truck.throttle = 0.0
	truck.brake = 1.0
	await frames(90)
	check(truck.global_position.distance_to(from_house) > 5.0, "backs away from the house")

	# Same inputs, same result.
	var first: Vector3 = await _same_drive()
	var second: Vector3 = await _same_drive()
	check(first.distance_to(second) < 0.05, "deterministic: %s and %s" % [first, second])
	print("0-20 m/s in %.2f s, top %.1f, stop in %.2f s, turn %.0f / drift %.0f degrees in 1.2 s, air %.2f s" % [to_20, top, stop, plain, drifted, air.max()])


func _put(at: Vector3, yaw: float) -> void:
	truck.throttle = 0.0
	truck.brake = 0.0
	truck.steer = 0.0
	truck.want_drift = false
	truck.want_boost = false
	truck.place(Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at))
	await frames(3)


func _seconds_until(done: Callable, most: float, what: String) -> float:
	var count: int = 0
	while not done.call():
		await get_tree().process_frame
		count += 1
		if count > most * 60.0:
			fail(what)
			return most
	return count / 60.0


func _turned(drift: bool) -> float:
	await _put(Vector3(-60, 0.1, 50), -90.0)
	truck.forward_speed = 24.0
	truck.throttle = 1.0
	await frames(2)
	var before: float = truck.global_rotation.y
	truck.steer = 1.0
	truck.want_drift = drift
	await frames(72)
	return rad_to_deg(absf(angle_difference(before, truck.global_rotation.y)))


## All four wheels roll, only the front pair steers, and the tailgate opens while the body is up.
func _wheels_and_gate() -> void:
	var visual: TruckVisual = truck.get_node(^"%Visual") as TruckVisual
	var part: Callable = func(tag: String) -> Node3D: return visual.find_child(tag, true, false) as Node3D
	await _put(Vector3(-95, 0.1, 0), 90.0)
	truck.throttle = 1.0
	await frames(30)
	var spokes: Dictionary[String, Vector3] = {}
	for tag: String in ["WheelFL", "WheelFR", "WheelRL", "WheelRR"]:
		spokes[tag] = (part.call(tag) as Node3D).basis.y
	truck.steer = 1.0
	await frames(3)
	for tag: String in spokes:
		var wheel: Node3D = part.call(tag) as Node3D
		check(wheel.basis.y.angle_to(spokes[tag]) > 0.2, tag + " rolls")
		var turned: float = wheel.basis.x.angle_to(Vector3.RIGHT)
		check(turned > 0.05 if tag.contains("F") else turned < 0.01, "%s steering angle %.2f" % [tag, turned])
	truck.steer = 0.0
	truck.throttle = 0.0
	visual.tip()
	await frames(30)
	var bed: Node3D = part.call("Bed") as Node3D
	var gate: Node3D = part.call("Tailgate") as Node3D
	check(bed.rotation_degrees.x > 35.0 and gate.rotation_degrees.x < -80.0, "body up, tailgate open")
	await frames(70)
	check(absf(bed.rotation.x) < 0.01 and absf(gate.rotation.x) < 0.01, "both closed again")


func _same_drive() -> Vector3:
	(game.get_node(^"%SmashField") as SmashField).reset()
	await _put(Vector3(40, 0.1, 40), 150.0)
	await get_tree().physics_frame
	truck.throttle = 1.0
	for i: int in 240:
		truck.steer = sin(i * 0.05)
		truck.want_drift = i > 90 and i < 150
		await get_tree().physics_frame
	return truck.global_position


func _nearest_house(place: Vector3) -> Node3D:
	var best: Node3D = null
	for node: Node in game.town.get_node(^"Flats/Houses").get_children():
		var n: Node3D = node as Node3D
		# Only houses facing south, so the truck can come from there.
		if absf(n.global_rotation.y) > 3.0 and (best == null or n.global_position.distance_to(place) < best.global_position.distance_to(place)):
			best = n
	return best
