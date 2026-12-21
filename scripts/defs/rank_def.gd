class_name RankDef
extends Resource
## A final rank and the money it takes.

## strings.csv keys.
@export var name_key: String = "RANK_LITTERBUG"
@export var line_key: String = "RANK_LITTERBUG_LINE"
@export_range(0, 1000000, 50, "suffix:$") var money: int = 0
@export var color: Color = Color.WHITE
