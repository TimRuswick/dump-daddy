class_name TruckEffects
extends Node3D
## Engine, tire and methane sounds, smoke, dust and flames for the truck above it.

@export_group("Engine")
## Engine pitch at a standstill and at top speed, and extra while boosting.
@export_range(0.1, 4.0, 0.05) var idle_pitch: float = 0.65
@export_range(0.1, 4.0, 0.05) var top_pitch: float = 1.9
@export_range(0.0, 2.0, 0.05) var boost_pitch: float = 0.35
## How quickly pitch and volume follow, per second.
@export_range(1.0, 40.0, 0.5) var sound_follow: float = 9.0
## Engine volume with the gas held and let go.
@export_range(-60.0, 6.0, 0.5, "suffix:dB") var gas_volume: float = -14.0
@export_range(-60.0, 6.0, 0.5, "suffix:dB") var coast_volume: float = -20.0

@export_group("Loops")
@export_range(-60.0, 6.0, 0.5, "suffix:dB") var skid_volume: float = -13.0
@export_range(-60.0, 6.0, 0.5, "suffix:dB") var boost_volume: float = -8.0

@onready var _truck: Truck = get_parent() as Truck
@onready var _engine: AudioStreamPlayer = %Engine
@onready var _skid: AudioStreamPlayer = %Skid
@onready var _boost: AudioStreamPlayer = %Boost
@onready var _smoke: Array[CPUParticles3D] = [%SmokeL, %SmokeR]
@onready var _flames: Array[CPUParticles3D] = [%FlameL, %FlameR]
@onready var _dust: CPUParticles3D = %LandDust
@onready var _skids: SkidMarks = %Skids


func _ready() -> void:
	_truck.drift_changed.connect(_on_drift)
	_truck.boost_changed.connect(_on_boost)
	_truck.landed.connect(_on_landed)
	_truck.boost_refused.connect(func() -> void: Sfx.play(&"boost_empty"))


func start_engine() -> void:
	_engine.play()


## Silence and no particles, for screens and restarts.
func stop() -> void:
	_engine.stop()
	_on_drift(false)
	_on_boost(false)
	_skids.clear()


func _on_drift(on: bool) -> void:
	for s: CPUParticles3D in _smoke:
		s.emitting = on
	if on:
		_skid.play()
	else:
		_skid.stop()


func _on_boost(on: bool) -> void:
	for f: CPUParticles3D in _flames:
		f.emitting = on
	if on:
		Sfx.play(&"boost_start")
		_boost.play()
	else:
		_boost.stop()


func _on_landed(air: float, impact: float) -> void:
	if air < 0.25:
		return
	_dust.restart()
	Sfx.play(&"land", 1.0, clampf(impact - 14.0, -8.0, 0.0))


func _process(delta: float) -> void:
	if not _engine.playing:
		return
	var blend: float = 1.0 - exp(-sound_follow * delta)
	var ratio: float = minf(_truck.speed_ratio(), 1.3)
	var pitch: float = lerpf(idle_pitch, top_pitch, ratio) + (boost_pitch if _truck.boosting else 0.0)
	if _truck.airborne:
		pitch += 0.3
	_engine.pitch_scale = lerpf(_engine.pitch_scale, pitch, blend)
	var gas: bool = _truck.throttle > 0.1 or _truck.boosting
	_engine.volume_db = lerpf(_engine.volume_db, gas_volume if gas else coast_volume, blend)
	_skid.volume_db = lerpf(_skid.volume_db, skid_volume + clampf(absf(_truck.side_speed) - 8.0, -8.0, 4.0), blend)
	_boost.volume_db = boost_volume
