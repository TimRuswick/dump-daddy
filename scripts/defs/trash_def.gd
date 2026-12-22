@tool
class_name TrashDef
extends Resource
## A kind of trash: how it looks, and the twist it adds to a job.

enum Twist {
	NONE,   ## Quick and easy.
	HEAVY,  ## The truck gets slower with every piece, but hits harder.
	CHAIN,  ## Quick grabs are worth more and more.
	FRAGILE,  ## Heavy crashes knock money off.
	HOT,  ## Blows up if it isn't dumped in time.
}

## strings.csv key of the name.
@export var name_key: String = "TRASH_BAGS"
## strings.csv key of the one-line rule shown on the job card.
@export var rule_key: String = "RULE_BAGS"
@export var icon: Texture2D
## Used for the pickup beacons, arrow and job card.
@export var color: Color = Color.WHITE
## Models a pickup can look like. One is chosen at random.
@export var models: Array[PackedScene] = []
@export var twist: Twist = Twist.NONE

@export_group("Heavy")
## Acceleration, top speed and turning left with a full load.
@export_range(0.2, 1.0, 0.05) var full_load_power: float = 1.0

@export_group("Chain")
## Seconds to reach the next piece before the chain resets.
@export_range(0.0, 20.0, 0.5, "suffix:s") var chain_window: float = 0.0
## Extra pay per chain step, as a share of the normal pay.
@export_range(0.0, 2.0, 0.05) var chain_bonus: float = 0.0

@export_group("Fragile")
## Share of the load's value lost per heavy crash.
@export_range(0.0, 1.0, 0.01) var crash_loss: float = 0.0

@export_group("Hot")
## Seconds from the first grab until it blows.
@export_range(0.0, 120.0, 1.0, "suffix:s") var fuse_seconds: float = 0.0
