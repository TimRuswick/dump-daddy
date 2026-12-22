@tool
class_name NeighborhoodDef
extends Resource
## A part of town and its attitude to being driven through.

## strings.csv keys.
@export var name_key: String = "HOOD_FLATS"
@export var smash_rule_key: String = "HOOD_FLATS_RULE"
@export var color: Color = Color.WHITE
## On: smashing things pays tips. Off: it costs fines.
@export var smashing_pays: bool = true
