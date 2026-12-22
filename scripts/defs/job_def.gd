@tool
class_name JobDef
extends Resource
## A job offered at the dump: which trash, where, and what it pays.

@export var trash: TrashDef
@export var neighborhood: NeighborhoodDef
## Pieces needed before the dump will take the load.
@export_range(1, 30, 1) var quota: int = 8
## More pieces left out for the greedy.
@export_range(0, 20, 1) var extras: int = 3
## Pay per piece.
@export_range(1, 2000, 1, "suffix:$") var pay_each: int = 20
## Seconds for a FRESH rating. RIPE lasts for ripe_share times as long, then it's ROTTEN.
@export_range(5.0, 180.0, 1.0, "suffix:s") var fresh_seconds: float = 40.0
## Seconds given back to the clock on delivery, before the rating changes it.
@export_range(0.0, 90.0, 1.0, "suffix:s") var time_bonus: float = 25.0


## Pay for just the quota, before chains, fines and tips.
func base_pay() -> int:
	return quota * pay_each
