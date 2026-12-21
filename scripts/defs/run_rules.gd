class_name RunRules
extends Resource
## The clock and economy of one shift.

@export_group("Clock")
## Seconds on the clock at the start.
@export_range(10.0, 300.0, 1.0, "suffix:s") var start_seconds: float = 60.0
## Seconds added by every grab.
@export_range(0.0, 10.0, 0.1, "suffix:s") var grab_seconds: float = 1.0
## Each delivery gives this much less time than the one before, so shifts end.
@export_range(0.0, 10.0, 0.1, "suffix:s") var bonus_fade: float = 1.5
## A delivery never gives less than this.
@export_range(0.0, 60.0, 1.0, "suffix:s") var least_bonus: float = 8.0
## The clock turns red and ticks below this.
@export_range(1.0, 30.0, 1.0, "suffix:s") var hurry_seconds: float = 10.0

@export_group("Rating")
## RIPE lasts until fresh_seconds times this.
@export_range(1.0, 4.0, 0.05) var ripe_share: float = 1.5
## Pay and time multipliers for FRESH, RIPE and ROTTEN.
@export var pay_by_rating: Vector3 = Vector3(1.5, 1.0, 0.75)
@export var time_by_rating: Vector3 = Vector3(1.3, 1.0, 0.6)

@export_group("Chain")
## Seconds without a new stunt before the chain pays out.
@export_range(0.5, 10.0, 0.1, "suffix:s") var chain_seconds: float = 2.6
## Each step adds this much to the multiplier.
@export_range(0.0, 1.0, 0.01) var chain_step: float = 0.05
## Highest multiplier.
@export_range(1.0, 20.0, 0.5) var chain_most: float = 3.0

@export_group("Boost")
## Boost for each grab and for taking a job, 0 to 1.
@export_range(0.0, 1.0, 0.01) var grab_boost: float = 0.16
@export_range(0.0, 1.0, 0.01) var job_boost: float = 0.35
