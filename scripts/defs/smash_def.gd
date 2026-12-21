class_name SmashDef
extends Resource
## What happens when the truck hits a kind of thing. Shared by every prop of that kind.

## strings.csv key shown in the tip popup, like "Fence!".
@export var name_key: String = "SMASH_JUNK"
## Color of the flying bits.
@export var color: Color = Color.WHITE
## Sound id in sfx.json.
@export var sound: StringName = &"smash_wood"

@export_group("Money")
## Tip in the Flats, where nobody cares.
@export_range(0, 500, 1, "suffix:$") var tip: int = 5
## Fine on Snob Hill, taken from the current job's pay.
@export_range(0, 1000, 1, "suffix:$") var fine: int = 10

@export_group("Feel")
## Share of the truck's speed lost on impact.
@export_range(0.0, 0.8, 0.005) var speed_loss: float = 0.01
## Camera shake, 0 to 1.
@export_range(0.0, 1.0, 0.01) var shake: float = 0.12
## Freeze strength: 0 is none, 1 is a full hit pause.
@export_range(0.0, 2.0, 0.05) var hit_pause: float = 0.0
## How many bits fly off.
@export_range(1, 60, 1) var bits: int = 10

@export_group("Launch")
## Share of the truck's speed the thing flies away with.
@export_range(0.0, 3.0, 0.05) var throw_forward: float = 1.1
## Upwards speed, plus a share of the truck's speed.
@export_range(0.0, 30.0, 0.5, "suffix:m/s") var throw_up: float = 4.0
@export_range(0.0, 1.0, 0.01) var throw_up_per_speed: float = 0.18
## How wildly it spins.
@export_range(0.0, 30.0, 0.5, "suffix:rad/s") var spin: float = 9.0
## True for things that knock money off a fragile load.
@export var is_heavy: bool = false
