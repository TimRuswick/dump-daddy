extends TestBase
## The real controls, through the Input Map: menus, driving, drift, boost, pause and unstick.

var game: Game


func _run() -> void:
	game = (load("res://scenes/screens/game/game.tscn") as PackedScene).instantiate() as Game
	# The test itself never pauses, and children inherit that. The real game is the root, so it does.
	game.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(game)
	await frames(4)
	check((game.get_node(^"%Title").get_node(^"%Play") as Button).has_focus(), "Start shift has focus")
	await _tap(&"ui_accept")
	check(game.screen == Game.Screen.PLAYING, "Enter or Space starts a shift")
	var truck: Truck = game.truck
	truck.place(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-95, 0.1, 0)))
	Input.action_press(&"accelerate")
	await frames(90)
	check(truck.forward_speed > 18.0, "accelerate drives: %.1f" % truck.forward_speed)
	var before: float = truck.global_rotation.y
	Input.action_press(&"steer_right")
	Input.action_press(&"drift")
	await frames(20)
	check(truck.drifting, "drift starts on Space while turning")
	check(angle_difference(before, truck.global_rotation.y) < -0.2, "right turns right")
	Input.action_release(&"drift")
	Input.action_release(&"steer_right")
	await frames(2)
	check(not truck.drifting, "drift ends when let go")
	Input.action_press(&"boost")
	await frames(3)
	check(truck.boosting, "boost burns")
	Input.action_release(&"boost")

	await _tap(&"pause")
	check(game.screen == Game.Screen.PAUSED and get_tree().paused, "Esc pauses")
	var held: Vector3 = truck.global_position
	var clock: float = game.shift.time_left
	await frames(20)
	check(truck.global_position == held and game.shift.time_left == clock, "nothing moves while paused")
	await _tap(&"pause")
	check(game.screen == Game.Screen.PLAYING and not get_tree().paused, "Esc resumes")
	await _tap(&"reset_truck")
	check(truck.speed() < 3.0, "R puts the truck back on the road at a standstill")
	check(game.town.nearest_road(truck.global_position).origin.distance_to(truck.global_position) < 2.0, "on a road")
	Input.action_release(&"accelerate")

	# Mashing Space when the clock runs out must not start the next shift.
	game.shift.time_left = 0.02
	await frames(4)
	check(game.screen == Game.Screen.RESULTS, "results")
	await _tap(&"ui_accept")
	check(game.screen == Game.Screen.RESULTS, "a late Space does nothing")
	await frames(60)
	await _tap(&"ui_accept")
	check(game.screen == Game.Screen.PLAYING, "then it starts the next shift")


func _tap(action: StringName) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		await frames(2)
