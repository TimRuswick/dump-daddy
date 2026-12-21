extends TestBase
## Plays a whole shift through the real game scene, from the title to the results, on autopilot.


func _run() -> void:
	var game: Game = (load("res://scenes/screens/game/game.tscn") as PackedScene).instantiate() as Game
	add_child(game)
	game.jobs.shuffle_seed = 7
	await frames(3)
	check(game.screen == Game.Screen.TITLE, "starts on the title")
	(game.get_node(^"%Title").get_node(^"%Play") as Button).pressed.emit()
	check(game.screen == Game.Screen.PLAYING, "play starts at once")
	var pilot := Autopilot.new()
	add_child(pilot)
	pilot.setup(game)

	var seen: Dictionary[String, int] = {}
	var receipts: Array[Receipt] = []
	game.jobs.job_taken.connect(func(_j: JobDef) -> void: seen["taken"] = seen.get("taken", 0) + 1)
	game.jobs.grabbed.connect(func(_a: int, _b: int, _c: int) -> void: seen["grabbed"] = seen.get("grabbed", 0) + 1)
	game.jobs.piece_landed.connect(func() -> void: seen["landed"] = seen.get("landed", 0) + 1)
	game.jobs.quota_met.connect(func() -> void: seen["quota"] = seen.get("quota", 0) + 1)
	game.jobs.delivered.connect(func(r: Receipt) -> void: receipts.append(r))

	await until(func() -> bool: return receipts.size() >= 1, 60 * 90, "first delivery")
	check(seen.get("taken", 0) >= 1 and seen.get("quota", 0) >= 1, "job taken and quota met")
	check(receipts[0].pieces >= receipts[0].job.quota, "quota was in the bed")
	check(receipts[0].total > 0, "delivery paid")
	check(game.shift.money >= receipts[0].total, "money arrived")
	check(game.jobs.state == JobRunner.State.CHOOSING, "new arches after a delivery")

	# No more time: the results come up by themselves.
	game.shift.time_left = 1.0
	await until(func() -> bool: return game.screen == Game.Screen.RESULTS, 60 * 5, "results")
	check((game.get_node(^"%Results") as ResultsScreen).rank != null, "a rank was given")
	check(seen.get("landed", 0) == seen.get("grabbed", 0), "every grabbed piece landed")

	# And straight into the next shift, clean.
	(game.get_node(^"%Results").get_node(^"%Again") as Button).pressed.emit()
	await frames(2)
	check(game.screen == Game.Screen.PLAYING and game.shift.money == 0 and game.jobs.pieces == 0, "a new shift starts clean")
	check(game.truck.global_position.distance_to(game.town.start.global_position) < 3.0, "truck back on the pad")
	print("first delivery: %s in %.1f s, %d pieces, $%d, stuck %d times" % [receipts[0].job.trash.name_key, game.jobs.job_time, receipts[0].pieces, receipts[0].total, pilot.rescues])
