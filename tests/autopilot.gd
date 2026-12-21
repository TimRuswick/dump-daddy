class_name Autopilot
extends Node
## Drives the truck for the tests: finds a way along the roads and steers towards the next point.
## It drives like a careful player: no drifting, and boost only on straights.

var game: Game
## Boosts on long straights when on.
var use_boost: bool = true

var _graph := AStar3D.new()
var _path: PackedVector3Array = []
var _at: int = 0
var _goal: Vector3 = Vector3.INF
var _roads: Array[RoadLine] = []
var _think: float = 0.0
var _state: JobRunner.State = JobRunner.State.OFF
var _pieces: int = 0
var _stuck: float = 0.0
var _back: float = 0.0
var _tries: int = 0
var rescues: int = 0


func setup(g: Game) -> void:
	game = g
	(game.truck.get_node(^"%PlayerDriver") as PlayerDriver).set_physics_process(false)
	var id: int = 0
	for node: Node in game.town.find_children("*", "RoadLine"):
		var road: RoadLine = node as RoadLine
		_roads.append(road)
		var length: float = road.curve.get_baked_length()
		var count: int = ceili(length / 8.0)
		for i: int in count + 1:
			_graph.add_point(id, road.to_global(road.curve.sample_baked(length * i / count)))
			if i > 0:
				_graph.connect_points(id, id - 1)
			id += 1
	# The dump is open ground: a ring of points around the pad joins every road that ends there.
	var pad: int = id
	_graph.add_point(pad, Vector3.ZERO)
	for i: int in _graph.get_point_ids():
		var p: Vector3 = _graph.get_point_position(i)
		if i != pad and p.length() < 64.0:
			_graph.connect_points(i, pad)
	# Crossings.
	for a: int in _graph.get_point_ids():
		for b: int in _graph.get_point_ids():
			if a < b and _graph.get_point_position(a).distance_to(_graph.get_point_position(b)) < 9.5:
				_graph.connect_points(a, b)


## Metres by road between two places.
func road_distance(from: Vector3, to: Vector3) -> float:
	var ids: PackedInt64Array = _graph.get_id_path(_graph.get_closest_point(from), _graph.get_closest_point(to))
	var total: float = 0.0
	for i: int in range(1, ids.size()):
		total += _graph.get_point_position(ids[i - 1]).distance_to(_graph.get_point_position(ids[i]))
	return total


## Where to go next, like a player following the arrow.
func _pick_goal() -> Vector3:
	var jobs: JobRunner = game.jobs
	var here: Vector3 = game.truck.global_position
	match jobs.state:
		JobRunner.State.CHOOSING:
			for node: Node in game.town.find_children("*", "JobArch"):
				var arch: JobArch = node as JobArch
				if arch.job != null and (wanted == null or arch.job == wanted):
					# Aim a little past the arch.
					return arch.global_position + (arch.global_position - here).normalized() * 8.0
		JobRunner.State.COLLECTING:
			var best: Vector3 = here
			var nearest: float = INF
			for p: Pickup in jobs.waiting():
				var far: float = road_distance(here, p.global_position)
				# Going straight on beats turning around.
				var ahead: float = (-game.truck.global_basis.z).dot((p.global_position - here).normalized())
				far += 25.0 * (1.0 - ahead)
				if far < nearest:
					nearest = far
					best = p.global_position
			return _beside(best)
		JobRunner.State.HAULING:
			return Vector3.ZERO
	return here


## The lane next to a pickup: close enough to grab it, without driving over the sidewalk.
func _beside(place: Vector3) -> Vector3:
	var road: Vector3 = _graph.get_point_position(_graph.get_closest_point(place))
	for line: RoadLine in _roads:
		var near: Vector3 = line.to_global(line.curve.get_closest_point(line.to_local(place)))
		if near.distance_to(place) < road.distance_to(place):
			road = near
	return road.move_toward(place, 4.0)


## Forget where it was going, for a new shift.
func reset() -> void:
	_goal = Vector3.INF
	_stuck = 0.0
	_back = 0.0


## The job to take. Null takes the first one offered.
var wanted: JobDef


func _physics_process(delta: float) -> void:
	if game == null or not game.shift.running:
		return
	var truck: Truck = game.truck
	var here: Vector3 = truck.global_position
	# Picking a goal is slow, so only when something changed, or a few times a second.
	_think -= delta
	var goal: Vector3 = _goal
	if _think <= 0.0 or game.jobs.state != _state or game.jobs.pieces != _pieces:
		_think = 0.4
		_state = game.jobs.state
		_pieces = game.jobs.pieces
		goal = _pick_goal()
	if goal.distance_to(_goal) > 1.0:
		_goal = goal
		_path = _graph.get_point_path(_graph.get_closest_point(here - truck.global_basis.z * 6.0), _graph.get_closest_point(goal))
		if game.jobs.state == JobRunner.State.CHOOSING:
			_path = PackedVector3Array()
		_path.append(goal)
		_at = 0
	var look: float = clampf(truck.speed() * 0.55, 8.0, 18.0)
	while _at < _path.size() - 1 and Vector2(_path[_at].x - here.x, _path[_at].z - here.z).length() < look:
		_at += 1
	var to: Vector3 = _path[_at] - here
	to.y = 0.0
	# Keep right a little, away from oncoming cars.
	if _at < _path.size() - 1:
		to += to.normalized().cross(Vector3.UP) * 3.0
	var off: float = (-truck.global_basis.z).signed_angle_to(to.normalized(), Vector3.UP)
	truck.steer = clampf(-off * 2.4, -1.0, 1.0)
	truck.throttle = 1.0
	truck.brake = 0.0
	if absf(off) > 0.9 and truck.forward_speed > 13.0:
		truck.throttle = 0.0
		truck.brake = 1.0
	truck.want_boost = use_boost and absf(off) < 0.12 and to.length() > look * 0.8 and truck.tank > 0.3 and truck.speed() > 15.0
	# Against a house: back off for a moment.
	if truck.speed() > 14.0:
		_tries = 0
	_stuck = _stuck + delta if truck.speed() < 4.0 else 0.0
	if _stuck > 0.6:
		_back = 0.9
		_stuck = 0.0
		rescues += 1
		_tries += 1
		if _tries >= 3:  # What a player would do: press R.
			_tries = 0
			_back = 0.0
			truck.place(game.town.nearest_road(here))
			_goal = Vector3.INF
	if _back > 0.0:
		_back -= delta
		truck.throttle = 0.0
		truck.brake = 1.0
		truck.steer = -truck.steer
		truck.want_boost = false
