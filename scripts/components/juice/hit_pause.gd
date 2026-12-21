class_name HitPause
extends Node
## Slows the world for a few frames on a heavy impact. UI tweens and timers ignore it, and the
## player's truck divides its delta by Engine.time_scale, so input is never frozen.

## Real seconds the pause lasts.
@export_range(0.0, 0.2, 0.005, "suffix:s") var duration: float = 0.04
## World speed during the pause. Never 0, because the truck divides by it.
@export_range(0.02, 1.0, 0.01) var world_speed: float = 0.08

static var _token: int = 0


func play(power: float = 1.0) -> void:
	var seconds: float = duration * power * JuiceSettings.current().intensity
	if seconds <= 0.0:
		return
	_token += 1
	var mine: int = _token
	Engine.time_scale = world_speed
	await get_tree().create_timer(seconds, true, false, true).timeout
	if mine == _token:
		Engine.time_scale = 1.0


func _exit_tree() -> void:
	Engine.time_scale = 1.0
