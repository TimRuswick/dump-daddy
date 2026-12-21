class_name ScreenShake
extends JuiceNode
## Shakes a Camera3D through its frame offsets, so it never moves the camera itself.
## Hits add up, are capped, and always decay.

## Furthest the picture moves at full shake.
@export_range(0.0, 1.0, 0.005, "suffix:m") var max_offset: float = 0.12
## Shake lost per second.
@export_range(0.1, 10.0, 0.1) var decay: float = 2.5
## Speed of the wobble.
@export_range(1.0, 60.0, 0.5, "suffix:Hz") var frequency: float = 22.0

var _trauma: float = 0.0
var _time: float = 0.0
var _noise: FastNoiseLite = FastNoiseLite.new()


func _ready() -> void:
	super()
	_noise.frequency = 1.0
	set_process(false)


## strength runs from 0 to 1. A kerb is about 0.1, a wall hit about 0.6.
func shake(strength: float) -> void:
	_trauma = minf(_trauma + strength, 1.0)
	set_process(true)


## Keeps the shake at least this strong for now. Call every frame, for rough ground.
func hold(strength: float) -> void:
	_trauma = maxf(_trauma, sqrt(clampf(strength, 0.0, 1.0)))
	set_process(true)


func _process(delta: float) -> void:
	var camera: Camera3D = target as Camera3D
	_time += delta * frequency
	_trauma = maxf(_trauma - decay * delta, 0.0)
	var amount: float = _trauma * _trauma * max_offset * JuiceSettings.current().shake_scale()
	camera.h_offset = _noise.get_noise_2d(_time, 0.0) * amount
	camera.v_offset = _noise.get_noise_2d(0.0, _time) * amount
	if _trauma <= 0.0:
		camera.h_offset = 0.0
		camera.v_offset = 0.0
		set_process(false)
