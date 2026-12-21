class_name JuiceSettings
extends Resource
## Global feel settings. Every juice component reads these through JuiceSettings.current().

const PATH: String = "res://assets/data/juice/juice_settings.tres"

static var _current: JuiceSettings

## Multiplies every juice effect. 1 is as designed, 0 turns the effects off.
@export_range(0.0, 2.0, 0.05) var intensity: float = 1.0

@export_group("Player options")
## Cuts camera shake down to reduced_shake_scale.
@export var reduced_shake: bool = false
## Share of the shake that is left when reduced_shake is on.
@export_range(0.0, 1.0, 0.05) var reduced_shake_scale: float = 0.2
## Cuts flashes down to reduced_flash_scale.
@export var reduced_flashing: bool = false
## Share of the flash strength that is left when reduced_flashing is on.
@export_range(0.0, 1.0, 0.05) var reduced_flash_scale: float = 0.25


static func current() -> JuiceSettings:
	if _current == null:
		_current = load(PATH) as JuiceSettings
		if _current == null:
			_current = JuiceSettings.new()
	return _current


func shake_scale() -> float:
	return intensity * (reduced_shake_scale if reduced_shake else 1.0)


func flash_scale() -> float:
	return intensity * (reduced_flash_scale if reduced_flashing else 1.0)
