class_name TipDef
extends Resource
## A stunt that pays a tip and adds to the chain.

## strings.csv key shown when it happens.
@export var name_key: String = "TIP_NEAR_MISS"
@export_range(0, 1000, 1, "suffix:$") var value: int = 15
## Boost added to the tank, 0 to 1.
@export_range(0.0, 1.0, 0.01) var boost: float = 0.08
