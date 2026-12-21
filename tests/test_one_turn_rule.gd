extends TestBase
## The map's promise: from any pickup, the dump is at most one turn away.


func _run() -> void:
	var town: Town = (load("res://scenes/levels/town/town.tscn") as PackedScene).instantiate() as Town
	add_child(town)
	await frames(2)
	var roads: Dictionary[StringName, RoadLine] = {}
	for node: Node in town.find_children("*", "RoadLine"):
		roads[node.name] = node as RoadLine
	var into: Array[RoadLine] = []
	into.assign(roads.values().filter(func(r: RoadLine) -> bool: return r.runs_into_dump))
	check(into.size() >= 6, "enough roads into the dump")
	for r: RoadLine in into:
		var ends: Array[float] = [r.curve.sample_baked(0.0).length(), r.curve.sample_baked(r.curve.get_baked_length()).length()]
		check(ends.min() < 90.0, "%s ends at the dump" % r.name)
	var count: int = 0
	var worst: float = 0.0
	for hood: NeighborhoodDef in [town.flats, town.snob_hill]:
		check(town.spots(hood).size() >= 20, "enough pickup spots")
		for spot: PickupSpot in town.spots(hood):
			count += 1
			check(roads.has(spot.road), "%s has a road" % spot.get_path())
			var road: RoadLine = roads[spot.road]
			var near: Vector3 = road.curve.get_closest_point(spot.global_position)
			check(near.distance_to(spot.global_position) < 10.5, "%s is on the curb of %s" % [spot.get_path(), spot.road])
			if road.runs_into_dump:
				continue
			var turn: float = INF
			for other: RoadLine in into:
				for i: int in 60:
					var p: Vector3 = road.curve.sample_baked(road.curve.get_baked_length() * i / 59.0)
					if other.curve.get_closest_point(p).distance_to(p) < 4.0:
						turn = minf(turn, p.distance_to(near))
			check(turn < 80.0, "%s reaches the dump with one turn" % spot.get_path())
			worst = maxf(worst, turn)
	print("%d pickup spots, all at most one turn from the dump. Furthest turn: %.0f m" % [count, worst])
