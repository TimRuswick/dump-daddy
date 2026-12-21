extends TestBase
## Not a test: measures jobs and whole shifts on autopilot, for balance.
## godot --headless --fixed-fps 60 --path dump-daddy res://tests/measure_shift.tscn -- job=bag_day
## job=<name> plays that job over and over, job=mix takes them in turn. seeds=<n> repeats.

const MIX: Array[String] = ["bag_day", "blue_bins", "junk_haul", "estate_clear_out"]


func _run() -> void:
	var args: Dictionary[String, String] = {"job": "mix", "seeds": "1"}
	for a: String in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var game: Game = (load("res://scenes/screens/game/game.tscn") as PackedScene).instantiate() as Game
	add_child(game)
	await frames(2)
	var pilot := Autopilot.new()
	add_child(pilot)
	pilot.setup(game)
	var log: Array[String] = []
	var hits: Dictionary[String, int] = {}
	game.truck.smashed.connect(func(t: Smashable) -> void: hits[t.def.name_key.trim_prefix("SMASH_")] = hits.get(t.def.name_key.trim_prefix("SMASH_"), 0) + 1)
	game.jobs.delivered.connect(func(r: Receipt) -> void:
		log.append("%s %.0fs $%d %s fines %d broken %d +%.0fs" % [r.job.trash.name_key.trim_prefix("TRASH_"), game.jobs.job_time, r.total, Receipt.RATING_KEYS[r.rating].trim_prefix("RATING_"), r.fines, r.broken, r.seconds]))
	game.jobs.load_exploded.connect(func() -> void: log.append("EXPLODED"))
	var turn: Array[int] = [0]
	var choose: Callable = func() -> void:
		var name_now: String = args["job"] if args["job"] != "mix" else MIX[turn[0] % MIX.size()]
		turn[0] += 1
		pilot.wanted = load("res://assets/data/jobs/%s.tres" % name_now) as JobDef
		# Toxic arches only show now and then; the measurement wants them every time.
		for node: Node in game.town.find_children("*", "JobArch"):
			(node as JobArch).shows_every = 1
	game.jobs.offers_shown.connect(choose, CONNECT_DEFERRED)
	for s: int in int(args["seeds"]):
		log.clear()
		hits.clear()
		game.jobs.shuffle_seed = 11 + s * 17
		turn[0] = 0
		choose.call()
		pilot.reset()
		game.play()
		var length: float = 0.0
		var began: int = Time.get_ticks_msec()
		while game.screen == Game.Screen.PLAYING and length < 300.0:
			await get_tree().process_frame
			length += 1.0 / 60.0
			if fmod(length, 5.0) < 1.0 / 60.0 and game.jobs.job != null and game.jobs.job_time > 45.0:
				log.append("SLOW at %s speed %.0f, waiting %s" % [game.truck.global_position.round(), game.truck.speed(), game.jobs.waiting().map(func(p: Pickup) -> Vector3: return p.global_position.round())])
		print("shift %.0f s, $%d, %d loads, %d smashes, tips $%d, rank %s\n    %s" % [length, game.shift.money, game.jobs.deliveries, game.shift.smashes, game.shift.tips, (game.get_node(^"%Results") as ResultsScreen).rank.name_key if game.screen == Game.Screen.RESULTS else "-", " | ".join(log)])
		print("    ", hits)
		print("    %.2f ms of real time per frame, stuck %d times" % [(Time.get_ticks_msec() - began) / (length * 60.0), pilot.rescues])
