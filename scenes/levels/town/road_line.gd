class_name RoadLine
extends Path3D
## The middle of a road. Used by the One-Turn Rule test and the tests' autopilot.

## On: following this road ends at the dump, without a turn.
@export var runs_into_dump: bool = false
