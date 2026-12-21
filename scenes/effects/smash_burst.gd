class_name SmashBurst
extends CPUParticles3D
## Flying bits. Kept in a pool and played again and again.


## amount is how many bits, push the speed they carry on with.
func burst(at: Vector3, bits_color: Color, bits: int, push: Vector3) -> void:
	global_position = at
	color = bits_color
	if amount != bits:
		amount = bits
	direction = (push.normalized() + Vector3.UP * 0.8).normalized()
	initial_velocity_min = 4.0 + push.length() * 0.25
	initial_velocity_max = 9.0 + push.length() * 0.7
	restart()
