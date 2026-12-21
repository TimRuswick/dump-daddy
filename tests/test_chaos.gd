extends TestBase
## Smashing, tips, fines, fragile and hot loads, traffic, and everything standing again after.

var game: Game


func _run() -> void:
	game = (load("res://scenes/screens/game/game.tscn") as PackedScene).instantiate() as Game
	add_child(game)
	game.jobs.shuffle_seed = 3
	await frames(2)
	game.play()
	(game.truck.get_node(^"%PlayerDriver") as PlayerDriver).set_physics_process(false)
	game.shift.time_left = 9999.0

	# The Flats: a mailbox flies, the truck barely slows, and it pays a tip.
	var mailbox: Smashable = _find("Flats/Props", "SMASH_MAILBOX")
	var kept: float = await _ram(mailbox)
	check(mailbox.is_smashed, "mailbox smashed")
	check(kept > 0.9, "a mailbox barely slows the truck: %.2f" % kept)
	check(game.chain.count > 0, "smashing in the Flats starts a tip chain")
	game.chain.bank()
	check(game.shift.money > 0, "tips are paid")
	check(game.jobs.fines == 0, "no fines in the Flats")

	# Cars fly as well.
	var car: TownCar = _street_car()
	var home: Vector3 = car.global_position
	kept = await _ram(car)
	check(car.is_smashed and kept > 0.75, "a car is launched, truck keeps %.2f" % kept)
	await frames(20)
	check(car.global_position.distance_to(home) > 3.0, "the car flew %.1f m" % car.global_position.distance_to(home))

	# Snob Hill sends a bill, but only during a job, and never more than the job pays.
	_take("estate_clear_out")
	await _grab(3)
	var hedge: Smashable = _find("SnobHill/Props", "SMASH_GREEN")
	await _ram(hedge)
	check(hedge.is_smashed and game.jobs.fines >= hedge.def.fine, "a hedge on Snob Hill costs a fine")
	var statue: Smashable = _find("SnobHill/Props", "SMASH_STATUE")
	var broken: int = game.jobs.broken
	await _ram(statue)
	check(game.jobs.broken > broken, "a heavy crash breaks fragile goods")
	game.jobs.fines = 99999
	check(game.jobs.pay_now() == 0, "pay never goes below zero")

	# A delivery: quota, then the pad.
	game.jobs.fines = 0
	await _grab(1)
	check(game.jobs.state == JobRunner.State.HAULING, "quota met")
	var money: int = game.shift.money
	var clock: float = game.shift.time_left
	game.truck.place(game.town.start.global_transform)
	await frames(3)
	check(game.jobs.state == JobRunner.State.CHOOSING and game.shift.money > money, "dumping pays")
	check(game.shift.time_left > clock, "dumping gives time")

	# Heavy loads slow the truck. Empty beds don't.
	_take("junk_haul")
	await _grab(4)
	check(game.truck.power < 0.65, "a full load of junk is heavy")
	game.truck.place(game.town.start.global_transform)
	await frames(3)
	check(is_equal_approx(game.truck.power, 1.0), "light again after dumping")

	# Quick grabs of recycling pay more and more.
	_take("blue_bins")
	await _grab(3)
	check(game.jobs.load_pay > 3 * game.jobs.job.pay_each, "blue bins chain")

	# A hot load blows up, throws the truck and pays nothing.
	game.jobs.start()
	_take("toxic_flats")
	await _grab(1)
	money = game.shift.money
	game.jobs.fuse_time = game.jobs.job.trash.fuse_seconds - 0.05
	await frames(8)
	check(game.jobs.state == JobRunner.State.CHOOSING and game.truck.airborne, "the hot load blew")
	check(game.shift.money == money, "and paid nothing")

	# Traffic drives, and nobody is stuck.
	var cars: Array[Node] = game.town.get_node(^"Traffic/Cars").get_children()
	var before: Array[Vector3] = []
	for c: Node in cars:
		before.append((c as Node3D).global_position)
	await frames(60 * 6)
	var still: int = 0
	for i: int in cars.size():
		still += int((cars[i] as Node3D).global_position.distance_to(before[i]) < 3.0)
	check(still <= 2, "traffic keeps moving, %d of %d stood still" % [still, cars.size()])

	# A new shift: every smashed thing stands where it was.
	game.play()
	await frames(2)
	check(not car.is_smashed and car.global_position.distance_to(home) < 0.05, "the car is back in its place")
	check(not mailbox.is_smashed and mailbox.visible, "the mailbox stands again")
	print("%d cars in traffic, %d stood still for 6 s" % [cars.size(), still])


func _find(group: String, key: String) -> Smashable:
	for node: Node in game.town.get_node(NodePath(group)).get_children():
		if (node as Smashable).def.name_key == key and not (node as Smashable).is_smashed:
			return node as Smashable
	fail("no %s in %s" % [key, group])
	return null


## A parked car with nothing solid around it.
func _street_car() -> TownCar:
	for node: Node in game.town.get_node(^"Flats/ParkedCars").get_children():
		var place: Vector3 = (node as Node3D).global_position
		if game.town.nearest_road(place).origin.distance_to(place) < 6.5 and not (node as TownCar).is_smashed:
			return node as TownCar
	fail("no car parked on the street")
	return null


## Drives into a thing at speed, from the road side. Returns the share of speed left.
func _ram(thing: Smashable) -> float:
	var truck: Truck = game.truck
	var at: Vector3 = thing.global_position
	truck.place(Transform3D(thing.global_basis.orthonormalized() * Basis(Vector3.UP, PI * 0.5), Vector3(at.x, 0.09, at.z) + thing.global_basis.x.normalized() * 6.5))
	await get_tree().physics_frame
	truck.forward_speed = 24.0
	truck.throttle = 1.0
	for i: int in 60:
		await get_tree().physics_frame
		if thing.is_smashed:
			break
	var left: float = truck.forward_speed / 24.0
	await frames(3)
	truck.throttle = 0.0
	return left


func _take(job_name: String) -> void:
	game.jobs._take(load("res://assets/data/jobs/%s.tres" % job_name) as JobDef)


## Puts the truck next to pickups until this many are grabbed.
func _grab(count: int) -> void:
	for i: int in count:
		var p: Pickup = game.jobs.waiting()[0]
		var before: int = game.jobs.pieces
		game.truck.place(Transform3D(Basis.IDENTITY, p.global_position + Vector3(0, 0.05, 0)))
		await frames(3)
		check(game.jobs.pieces > before, "grabbed from close by")
