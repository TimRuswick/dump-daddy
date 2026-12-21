class_name JobRunner
extends Node
## One job from arch to dump: offers, pickups, quota, rating, fines and pay.

## The arches are up.
signal offers_shown
signal job_taken(job: JobDef)
## A piece left the curb. worth is its pay, step its place in a Blue Bins chain (0 is none).
signal grabbed(count: int, worth: int, step: int)
## A piece landed in the bed.
signal piece_landed
signal quota_met
## Something cost money: broken goods, or a fine from Snob Hill.
signal goods_broken(amount: int)
signal fined(amount: int, thing: Smashable)
signal delivered(receipt: Receipt)
## The hot load blew up.
signal load_exploded

enum State { OFF, CHOOSING, COLLECTING, HAULING }

@export var rules: RunRules
@export var town: Town
@export var truck: Truck
@export var arrow: GuideArrow

@export_group("Grabbing")
## The truck grabs anything closer than this to its middle.
@export_range(2.0, 20.0, 0.1, "suffix:m") var grab_radius: float = 8.0
## Closest two pickups of one job may be.
@export_range(5.0, 80.0, 1.0, "suffix:m") var spread: float = 17.0
## Arrow color on the way back to the dump.
@export var home_color: Color = Color(1.0, 1.0, 1.0)

@export_group("Fragile goods")
## A wall hit at least this hard breaks something, 0 to 1.
@export_range(0.0, 1.0, 0.05) var break_hit: float = 0.35

## Same number, same pickups. 0 picks a new one every shift.
@export var shuffle_seed: int = 0

var state: State = State.OFF
var job: JobDef
var pieces: int = 0
## Pay for what's in the bed, with chain bonuses.
var load_pay: int = 0
var broken: int = 0
var fines: int = 0
## Seconds since the job was taken, and since the first piece.
var job_time: float = 0.0
var fuse_time: float = 0.0
var deliveries: int = 0

var _chain_step: int = 0
var _since_grab: float = 0.0
var _rng := RandomNumberGenerator.new()
var _pool: Array[Pickup] = []
var _arches: Array[JobArch] = []


func _ready() -> void:
	for node: Node in get_children():
		if node is Pickup:
			_pool.append(node as Pickup)
			(node as Pickup).landed.connect(piece_landed.emit)
	for node: Node in town.find_children("*", "JobArch"):
		var arch: JobArch = node as JobArch
		_arches.append(arch)
		arch.driven_through.connect(_take)
	truck.smashed.connect(_on_smashed)
	truck.hit_wall.connect(func(strength: float) -> void: _on_crash(strength >= break_hit))


## A new shift: empty bed, arches up.
func start() -> void:
	if shuffle_seed == 0:
		_rng.randomize()
	else:
		_rng.seed = shuffle_seed
	deliveries = 0
	for arch: JobArch in _arches:
		arch.reset()
	_offer()


## The shift is over: nothing can be picked or grabbed any more.
func stop() -> void:
	state = State.OFF
	_clear_street()
	for arch: JobArch in _arches:
		arch.fold()
	arrow.hide_arrow()


## Seconds until the hot load blows, or -1 when there is no fuse burning.
func fuse_left() -> float:
	if job == null or pieces == 0 or job.trash.fuse_seconds <= 0.0:
		return -1.0
	return maxf(job.trash.fuse_seconds - fuse_time, 0.0)


func rating() -> Receipt.Rating:
	if job_time <= job.fresh_seconds:
		return Receipt.Rating.FRESH
	return Receipt.Rating.RIPE if job_time <= job.fresh_seconds * rules.ripe_share else Receipt.Rating.ROTTEN


## What the job would pay right now, at this rating.
func pay_now() -> int:
	return _receipt().total


## Pickups still waiting on the curb.
func waiting() -> Array[Pickup]:
	return _pool.filter(func(p: Pickup) -> bool: return p.is_waiting)


## The arch in front of the truck, for the job card. Null when none is close.
func arch_ahead(reach: float = 60.0) -> JobArch:
	var best: JobArch = null
	var best_score: float = 0.86
	for arch: JobArch in _arches:
		if arch.job == null:
			continue
		var to: Vector3 = arch.global_position - truck.global_position
		to.y = 0.0
		var score: float = (-truck.global_basis.z).dot(to.normalized())
		if to.length() < reach and score > best_score:
			best = arch
			best_score = score
	return best


func _physics_process(delta: float) -> void:
	delta /= Engine.time_scale
	match state:
		State.CHOOSING:
			for arch: JobArch in _arches:
				arch.track(truck.global_position)
				if state != State.CHOOSING:
					return
		State.COLLECTING, State.HAULING:
			job_time += delta
			_since_grab += delta
			_grab_near()
			if pieces > 0 and job.trash.fuse_seconds > 0.0:
				fuse_time += delta
				if fuse_time >= job.trash.fuse_seconds:
					_explode()
					return
			if state == State.HAULING and town.is_on_pad(truck.global_position):
				_deliver()
				return
			_point_arrow()


func _offer() -> void:
	state = State.CHOOSING
	job = null
	pieces = 0
	truck.power = 1.0
	arrow.hide_arrow()
	for arch: JobArch in _arches:
		arch.offer(deliveries)
	offers_shown.emit()


func _take(taken: JobDef) -> void:
	job = taken
	state = State.COLLECTING
	pieces = 0
	load_pay = 0
	broken = 0
	fines = 0
	job_time = 0.0
	fuse_time = 0.0
	_chain_step = 0
	_since_grab = 0.0
	for arch: JobArch in _arches:
		arch.fold()
	_set_out()
	truck.add_boost(rules.job_boost)
	job_taken.emit(job)
	_point_arrow()


## Lights up a cluster of curbs close to each other, so the job is a route and not a treasure hunt.
func _set_out() -> void:
	var open: Array = town.spots(job.neighborhood).duplicate()
	var middle: Vector3 = (open[_rng.randi_range(0, open.size() - 1)] as Node3D).global_position
	open.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_squared_to(middle) < b.global_position.distance_squared_to(middle))
	var used: Array[Vector3] = []
	for spot: Node3D in open:
		if used.size() == mini(job.quota + job.extras, _pool.size()):
			break
		var at: Vector3 = spot.global_position
		if used.any(func(u: Vector3) -> bool: return u.distance_to(at) < spread):
			continue
		var models: Array[PackedScene] = job.trash.models
		_pool[used.size()].place(spot.global_transform, job.trash, models[_rng.randi_range(0, models.size() - 1)])
		used.append(at)


func _clear_street() -> void:
	for p: Pickup in _pool:
		p.clear()


func _grab_near() -> void:
	for p: Pickup in _pool:
		if not p.is_waiting:
			continue
		var to: Vector3 = p.global_position - truck.global_position
		if Vector2(to.x, to.z).length() > grab_radius:
			continue
		var trash: TrashDef = job.trash
		var worth: float = job.pay_each
		if trash.chain_window > 0.0:
			_chain_step = _chain_step + 1 if pieces > 0 and _since_grab <= trash.chain_window else 0
			worth *= 1.0 + _chain_step * trash.chain_bonus
		pieces += 1
		_since_grab = 0.0
		load_pay += roundi(worth)
		truck.power = lerpf(1.0, trash.full_load_power, minf(float(pieces) / job.quota, 1.0))
		truck.add_boost(rules.grab_boost)
		p.fly_to((truck.get_node(^"%Visual") as TruckVisual).catch_point)
		grabbed.emit(pieces, roundi(worth), _chain_step)
		if pieces == job.quota:
			state = State.HAULING
			quota_met.emit()


func _point_arrow() -> void:
	if state == State.HAULING:
		arrow.aim(town.pad.global_position, home_color)
		return
	var best: Pickup = null
	var nearest: float = INF
	for p: Pickup in _pool:
		if not p.is_waiting:
			continue
		var far: float = p.global_position.distance_to(truck.global_position)
		if far < nearest:
			nearest = far
			best = p
	if best != null:
		arrow.aim(best.global_position, job.trash.color)


func _receipt() -> Receipt:
	var r := Receipt.new()
	r.job = job
	r.pieces = pieces
	r.rating = rating()
	r.load_pay = load_pay
	r.rating_pay = roundi(load_pay * (rules.pay_by_rating[r.rating] - 1.0))
	r.broken = broken
	r.fines = fines
	r.total = maxi(load_pay + r.rating_pay - broken - fines, 0)
	var bonus: float = job.time_bonus * rules.time_by_rating[r.rating] - deliveries * rules.bonus_fade
	r.seconds = maxf(bonus, rules.least_bonus)
	return r


func _deliver() -> void:
	var receipt: Receipt = _receipt()
	deliveries += 1
	_clear_street()
	delivered.emit(receipt)
	_offer()


func _explode() -> void:
	_clear_street()
	load_exploded.emit()
	_offer()


func _on_smashed(thing: Smashable) -> void:
	_on_crash(thing.def.is_heavy)
	if job == null:
		return
	var hood: NeighborhoodDef = town.hood_at(thing.global_position)
	if hood != null and not hood.smashing_pays:
		fines += thing.def.fine
		fined.emit(thing.def.fine, thing)


func _on_crash(is_hard: bool) -> void:
	if not is_hard or job == null or pieces == 0 or job.trash.crash_loss <= 0.0:
		return
	var lost: int = roundi(load_pay * job.trash.crash_loss)
	broken += lost
	goods_broken.emit(lost)
