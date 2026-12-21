extends TestBase
## Pictures of a real shift on autopilot, saved to TOOLS/SHOTS/play_*.png. Needs a rendered run.
## Drawing is off between pictures, so it's quick.

var game: Game


func _run() -> void:
	RenderingServer.render_loop_enabled = false
	game = (load("res://scenes/screens/game/game.tscn") as PackedScene).instantiate() as Game
	add_child(game)
	game.jobs.shuffle_seed = 7
	await frames(20)
	await _shot("title")
	game.play()
	var pilot := Autopilot.new()
	add_child(pilot)
	pilot.setup(game)
	await frames(24)
	await _shot("arches")
	await until(func() -> bool: return game.jobs.job != null, 600, "job")
	await frames(20)
	await _shot("job_taken")
	await until(func() -> bool: return game.jobs.pieces >= 1, 1800, "grab")
	await frames(9)
	await _shot("grab")
	var hit: Array[bool] = [false]
	game.truck.smashed.connect(func(t: Smashable) -> void: hit[0] = hit[0] or t.def.is_heavy)
	await until(func() -> bool: return hit[0], 3600, "car hit")
	await frames(14)
	await _shot("car_hit")
	await until(func() -> bool: return game.truck.boosting and game.truck.tank < 0.8, 3600, "boost")
	await frames(16)
	await _shot("boost")
	await until(func() -> bool: return game.jobs.state == JobRunner.State.HAULING, 3600, "quota")
	await frames(30)
	await _shot("quota")
	await until(func() -> bool: return game.jobs.deliveries > 0, 3600, "delivery")
	await frames(24)
	await _shot("dumped")
	pilot.wanted = load("res://assets/data/jobs/blue_bins.tres")
	await until(func() -> bool: return game.jobs.job != null and game.jobs.pieces >= 2, 3600, "Snob Hill")
	await frames(10)
	await _shot("snob_hill")
	game.pause()
	await _shot("pause")
	game.resume()
	game.shift.time_left = 7.0
	await frames(60)
	await _shot("hurry")
	game.shift.time_left = 0.05
	await frames(70)
	await _shot("results")


func _shot(shot: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i: int in 2:
		await RenderingServer.frame_post_draw
	Shots.save(get_viewport().get_texture().get_image(), "play_" + shot)
	RenderingServer.render_loop_enabled = false
