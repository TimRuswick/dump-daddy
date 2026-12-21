class_name Truck
extends CharacterBody3D
## The hero. A driver node sets throttle, brake, steer, drift and boost; this turns them into
## movement. Same inputs, same result: nothing here is random.

## Hit something that doesn't break. strength is 0 to 1.
signal hit_wall(strength: float)
## Ran something over.
signal smashed(thing: Smashable)
signal drift_changed(on: bool)
signal boost_changed(on: bool)
## Boost was pressed with nothing in the tank.
signal boost_refused
signal took_off
## Back on the ground after air_time seconds, hitting it at impact m/s.
signal landed(air_time: float, impact: float)

@export var def: VehicleDef

@export_group("Smashing")
## Box in front of and around the truck that breaks things.
@export var smash_size: Vector3 = Vector3(4.5, 3.4, 7.0)
## Slower than this, the truck only nudges things and nothing breaks.
@export_range(0.0, 20.0, 0.5, "suffix:m/s") var smash_min_speed: float = 1.5

@export_group("Walls")
## Impact speed that counts as a full-strength wall hit.
@export_range(1.0, 60.0, 0.5, "suffix:m/s") var full_hit_speed: float = 24.0
## How strongly a glancing hit turns the nose along the wall, so the truck never sticks.
@export_range(0.0, 10.0, 0.1) var wall_turn: float = 3.0
## Speed the truck bounces back with after a head-on hit, as a share of the impact.
@export_range(0.0, 1.0, 0.05) var bounce: float = 0.25

## Set by the driver each tick: 0 to 1, 0 to 1, -1 (left) to 1 (right), and two switches.
var throttle: float = 0.0
var brake: float = 0.0
var steer: float = 0.0
var want_drift: bool = false
var want_boost: bool = false

## Forward speed in m/s, negative in reverse, and sideways speed, positive to the right.
var forward_speed: float = 0.0
var side_speed: float = 0.0
var drifting: bool = false
var boosting: bool = false
## Methane in the tank, 0 to 1.
var tank: float = 0.5
## Power left with the current load, 1 is empty. Set by heavy jobs.
var power: float = 1.0
## Seconds in the air so far.
var air_time: float = 0.0
var airborne: bool = false

var _wheel: float = 0.0
var _rise: float = 0.0
var _climb: float = 0.0
var _boost_was_held: bool = false
var _query := PhysicsShapeQueryParameters3D.new()


func _ready() -> void:
	var box := BoxShape3D.new()
	box.size = smash_size
	_query.shape = box
	_query.collision_mask = 1 << 2  # props
	_query.exclude = [get_rid()]


## How far the front wheels are turned right now, -1 to 1.
func wheel() -> float:
	return _wheel


## Ground speed in m/s, whatever the direction.
func speed() -> float:
	return Vector2(forward_speed, side_speed).length()


## Speed as a share of the normal top speed.
func speed_ratio() -> float:
	return speed() / def.top_speed


## World velocity over the ground, without a hit pause's slowdown.
func ground_velocity() -> Vector3:
	return -global_basis.z * forward_speed + global_basis.x * side_speed


func add_boost(share: float) -> void:
	tank = clampf(tank + share, 0.0, 1.0)


## Puts the truck somewhere at a standstill.
func place(at: Transform3D) -> void:
	global_transform = at.orthonormalized()
	velocity = Vector3.ZERO
	forward_speed = 0.0
	side_speed = 0.0
	_rise = 0.0
	_wheel = 0.0
	air_time = 0.0
	_climb = 0.0
	airborne = false
	_set_drift(false)
	_set_boost(false)
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	# A hit pause slows the world, never the player: undo it here.
	var speed_up: float = 1.0 / Engine.time_scale
	delta *= speed_up
	_steer(delta)
	_drive(delta)
	_smash()
	_move(delta, speed_up)


func _steer(delta: float) -> void:
	var rate: float = def.steer_return if absf(steer) < absf(_wheel) else def.steer_speed
	_wheel = move_toward(_wheel, clampf(steer, -1.0, 1.0), rate * delta)
	var grounded: bool = not airborne

	if drifting:
		_set_drift(want_drift and grounded and speed() > def.drift_min_speed * 0.6)
	else:
		_set_drift(want_drift and grounded and absf(_wheel) > 0.2 and forward_speed > def.drift_min_speed)
	if not grounded:
		return

	var most: float = def.turn_limit(absf(forward_speed))
	if drifting:
		most = minf(def.drift_turn, speed() / def.min_radius)
	var turn: float = _wheel * most * lerpf(0.75, 1.0, power) * signf(forward_speed) * delta
	rotate_y(-turn)

	# The truck turned under its own momentum: some forward speed is now sideways speed.
	var old_forward: float = forward_speed
	forward_speed = old_forward * cos(turn) + side_speed * sin(turn)
	side_speed = side_speed * cos(turn) - old_forward * sin(turn)

	# Tires pull the sideways speed out. Part of what is lost goes back into going forward.
	var before: float = speed()
	side_speed *= exp(-(def.drift_grip if drifting else def.grip) * delta)
	forward_speed += (before - speed()) * def.corner_speed_kept * signf(forward_speed)


func _drive(delta: float) -> void:
	_set_boost(want_boost and tank > 0.0 and (boosting or tank > 0.04))
	if want_boost and not _boost_was_held and not boosting:
		boost_refused.emit()
	_boost_was_held = want_boost
	if boosting:
		tank = maxf(tank - delta / def.boost_seconds, 0.0)
	if airborne:
		return

	var top: float = def.top_speed * lerpf(0.7, 1.0, power)
	var push: float = def.acceleration * power
	push *= def.acceleration_curve.sample_baked(clampf(forward_speed / top, 0.0, 1.0))
	var gas: float = throttle
	if boosting:
		top *= def.boost_speed
		push += def.boost_push
		gas = 1.0

	if brake > 0.0 and gas <= 0.0:
		if forward_speed > 0.0:
			forward_speed = maxf(forward_speed - def.braking * brake * delta, 0.0)
		else:
			forward_speed = maxf(forward_speed - def.acceleration * brake * delta, -def.reverse_speed)
	elif brake > 0.0:
		forward_speed = move_toward(forward_speed, 0.0, def.braking * brake * delta)
	elif gas > 0.0 and forward_speed < top * gas:
		# Going forward out of reverse uses the brakes as well, so it never feels stuck.
		var extra: float = def.braking if forward_speed < 0.0 else 0.0
		forward_speed = minf(forward_speed + (push * gas + extra) * delta, top * gas)
	elif gas <= 0.0:
		forward_speed = move_toward(forward_speed, 0.0, def.coasting * delta)
	if drifting:
		forward_speed = move_toward(forward_speed, 0.0, def.drift_drag * delta)
	# Above the limit, such as a boost ending: ease down, never snap.
	if forward_speed > top:
		forward_speed = lerpf(top, forward_speed, exp(-1.6 * delta))


func _move(delta: float, speed_up: float) -> void:
	if airborne:
		_rise -= def.gravity * delta
	# On a ramp the truck must be free to leave the ground. Everywhere else it sticks to it.
	floor_snap_length = 0.0 if airborne or _climb > 2.0 else 0.35
	velocity = (ground_velocity() + Vector3.UP * _rise) * speed_up
	move_and_slide()
	velocity /= speed_up

	if airborne:
		air_time += delta
		if is_on_floor() and _rise <= 0.0:
			var impact: float = -_rise
			airborne = false
			_rise = 0.0
			_climb = 0.0
			landed.emit(air_time, impact)
			air_time = 0.0
	else:
		var climbing: float = get_real_velocity().y / speed_up
		_climb = maxf(climbing, _climb - 60.0 * delta)
		if _climb > 3.0 and (climbing < _climb * 0.6 or not is_on_floor()):
			_take_off(_climb * def.ramp_kick)
		elif not is_on_floor():
			_take_off(0.0)
	_hit_walls(delta)


func _take_off(up: float) -> void:
	airborne = true
	_rise = up
	_climb = 0.0
	air_time = 0.0
	_set_drift(false)
	took_off.emit()


## Throws the truck into the air, for explosions.
func launch(up: float) -> void:
	_take_off(up)


func _hit_walls(delta: float) -> void:
	for i: int in get_slide_collision_count():
		var normal: Vector3 = get_slide_collision(i).get_normal()
		if absf(normal.y) > 0.6:
			continue
		normal.y = 0.0
		normal = normal.normalized()
		var flat: Vector3 = ground_velocity()
		var into: float = -flat.dot(normal)
		if into <= 0.3:
			continue
		flat += normal * into * (1.0 + (bounce if into > full_hit_speed * 0.35 else 0.0))
		forward_speed = flat.dot(-global_basis.z)
		side_speed = flat.dot(global_basis.x)
		# Turn the nose along the wall, so a glancing hit slides on instead of sticking.
		var nose: Vector3 = -global_basis.z
		var along: Vector3 = nose - normal * nose.dot(normal)
		if nose.dot(normal) < -0.05 and along.length() > 0.15:
			var off: float = nose.signed_angle_to(along.normalized(), Vector3.UP)
			rotate_y(clampf(off, -wall_turn * delta, wall_turn * delta))
		hit_wall.emit(clampf(into / full_hit_speed, 0.0, 1.0))


func _smash() -> void:
	if speed() < smash_min_speed:
		return
	_query.transform = Transform3D(global_basis, global_position + Vector3.UP * (smash_size.y * 0.5 + 0.1))
	for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(_query, 16):
		var thing: Smashable = hit["collider"] as Smashable
		if thing == null or thing.is_smashed:
			continue
		thing.smash(ground_velocity(), global_position)
		var loss: float = thing.def.speed_loss * lerpf(0.4, 1.0, power)
		forward_speed *= 1.0 - loss
		smashed.emit(thing)


func _set_drift(on: bool) -> void:
	if on != drifting:
		drifting = on
		drift_changed.emit(on)


func _set_boost(on: bool) -> void:
	if on != boosting:
		boosting = on
		boost_changed.emit(on)
