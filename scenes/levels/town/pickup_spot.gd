@tool
class_name PickupSpot
extends Marker3D
## A place on the curb where trash can wait.

@export var hood: NeighborhoodDef
## Name of the RoadLine it can be reached from.
@export var road: StringName
