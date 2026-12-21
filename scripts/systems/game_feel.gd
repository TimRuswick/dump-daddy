class_name GameFeel
extends Node
## Turns what happens into sound, shake, freezes and flying bits. Nothing here changes the game.

@export var truck: Truck
@export var jobs: JobRunner
@export var chain: TipChain
@export var stunts: StuntWatcher
@export var shift: Shift

@export_group("Shake")
## Shake of a full-strength wall hit, 0 to 1.
@export_range(0.0, 1.0, 0.05) var wall_shake: float = 0.7
## Shake when the load drops onto the pad.
@export_range(0.0, 1.0, 0.05) var dump_shake: float = 0.6
## Wall hits softer than this are ignored, 0 to 1.
@export_range(0.0, 1.0, 0.01) var soft_hit: float = 0.12
## Seconds before a wall can be heard again, so scraping along one doesn't rattle.
@export_range(0.0, 2.0, 0.05, "suffix:s") var wall_rest: float = 0.25

@export_group("Rising pitch")
## Pitch added for every grab in a job, and for every tip in a chain.
@export_range(0.0, 0.5, 0.005) var grab_pitch: float = 0.06
@export_range(0.0, 0.5, 0.005) var chain_pitch: float = 0.045
@export_range(1.0, 4.0, 0.05) var highest_pitch: float = 2.0

@export_group("Explosion")
## How high the truck is thrown when a hot load blows.
@export_range(0.0, 40.0, 0.5, "suffix:m/s") var blast_launch: float = 12.0

var _bursts: Array[SmashBurst] = []
var _next: int = 0
var _wall_wait: float = 0.0

@onready var _visual: TruckVisual = truck.get_node(^"%Visual") as TruckVisual
@onready var _shake: ScreenShake = %ScreenShake
@onready var _pause: HitPause = %HitPause
@onready var _dump_burst: CPUParticles3D = %DumpBurst


func _ready() -> void:
	for node: Node in %Bursts.get_children():
		_bursts.append(node as SmashBurst)
	truck.smashed.connect(_on_smashed)
	truck.hit_wall.connect(_on_wall)
	truck.landed.connect(func(air: float, impact: float) -> void: _shake.shake(clampf(impact / 40.0, 0.0, 0.5) if air > 0.25 else 0.0))
	jobs.offers_shown.connect(func() -> void: Sfx.play(&"arch_pop"))
	jobs.job_taken.connect(func(_job: JobDef) -> void: Sfx.play(&"job_take"))
	jobs.grabbed.connect(_on_grabbed)
	jobs.piece_landed.connect(_on_piece_landed)
	jobs.quota_met.connect(func() -> void: Sfx.play(&"quota"))
	jobs.goods_broken.connect(func(_amount: int) -> void: Sfx.play(&"fragile_crack"))
	jobs.fined.connect(func(_amount: int, _thing: Smashable) -> void: Sfx.play(&"fine"))
	jobs.delivered.connect(_on_delivered)
	jobs.load_exploded.connect(_on_exploded)
	chain.added.connect(func(_key: String, _value: int, count: int) -> void: Sfx.play(&"tip", _rising(count, chain_pitch)))
	chain.banked.connect(func(_amount: int, count: int) -> void: Sfx.play(&"chain_bank" if count > 2 else &"cash"))
	stunts.near_missed.connect(func() -> void: Sfx.play(&"near_miss"))
	shift.second_passed.connect(_on_second)
	shift.over.connect(func() -> void: Sfx.play(&"shift_over"))


func _process(delta: float) -> void:
	_wall_wait -= delta


func _rising(step: int, by: float) -> float:
	return minf(1.0 + maxi(step - 1, 0) * by, highest_pitch)


func _burst(at: Vector3, color: Color, bits: int, push: Vector3) -> void:
	_bursts[_next].burst(at, color, bits, push)
	_next = (_next + 1) % _bursts.size()


func _on_smashed(thing: Smashable) -> void:
	var def: SmashDef = thing.def
	_burst(thing.middle(), def.color, def.bits, truck.ground_velocity())
	Sfx.play(def.sound)
	_shake.shake(def.shake * clampf(truck.speed_ratio() + 0.3, 0.3, 1.2))
	if def.hit_pause > 0.0:
		_pause.play(def.hit_pause)


func _on_wall(strength: float) -> void:
	if strength < soft_hit or _wall_wait > 0.0:
		return
	_wall_wait = wall_rest
	Sfx.play(&"wall_hit", 1.0, lerpf(-12.0, 0.0, strength))
	_shake.shake(strength * wall_shake)


func _on_grabbed(count: int, _worth: int, _step: int) -> void:
	Sfx.play(&"grab", _rising(count, grab_pitch))


func _on_piece_landed() -> void:
	if jobs.job == null:
		return
	_visual.load_share = clampf(float(jobs.pieces) / (jobs.job.quota + jobs.job.extras), 0.25, 1.0)
	_visual.bump_load()
	Sfx.play(&"grab_land")


func _on_delivered(_receipt: Receipt) -> void:
	_visual.tip()
	_visual.load_share = 0.0
	_dump_burst.restart()
	Sfx.play(&"dump")
	Sfx.play(&"cash")
	_shake.shake(dump_shake)


func _on_exploded() -> void:
	_visual.load_share = 0.0
	_burst(truck.global_position + Vector3.UP * 3.0, Color(0.68, 1.0, 0.2), 60, Vector3.UP * 16.0)
	_burst(truck.global_position + Vector3.UP * 3.0, Color(1.0, 0.5, 0.15), 40, Vector3.UP * 8.0)
	truck.launch(blast_launch)
	Sfx.play(&"explode")
	_shake.shake(1.0)
	_pause.play(1.5)


func _on_second(left: int) -> void:
	if left > 0 and left <= shift.rules.hurry_seconds:
		Sfx.play(&"time_up_tick", 1.0 + (shift.rules.hurry_seconds - left) * 0.05)
