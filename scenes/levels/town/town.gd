class_name Town
extends Node3D
## The whole map: the dump in the middle, the Flats to the west, Snob Hill to the east.

@export var flats: NeighborhoodDef
@export var snob_hill: NeighborhoodDef
## Half the width of the dump. West of it is the Flats, east of it is Snob Hill.
@export_range(10.0, 200.0, 1.0, "suffix:m") var dump_half_width: float = 78.0
## How close to the middle of the pad counts as being on it.
@export_range(2.0, 30.0, 0.5, "suffix:m") var pad_radius: float = 11.0

@onready var start: Marker3D = %Start
@onready var pad: Node3D = %Pad

var _spots: Dictionary[NeighborhoodDef, Array] = {}


func _ready() -> void:
	for node: Node in find_children("*", "PickupSpot"):
		var spot: PickupSpot = node as PickupSpot
		if not _spots.has(spot.hood):
			_spots[spot.hood] = []
		_spots[spot.hood].append(spot)


## The neighborhood at a place, or null at the dump, where nobody pays or complains.
func hood_at(place: Vector3) -> NeighborhoodDef:
	if place.x < -dump_half_width:
		return flats
	return snob_hill if place.x > dump_half_width else null


func spots(hood: NeighborhoodDef) -> Array:
	return _spots.get(hood, [])


func is_on_pad(place: Vector3) -> bool:
	var to: Vector3 = place - pad.global_position
	return Vector2(to.x, to.z).length() < pad_radius and to.y < 1.5


## The closest spot on a road, facing the dump. Where a stuck truck is put back.
func nearest_road(place: Vector3) -> Transform3D:
	var best: Transform3D = start.global_transform
	var nearest: float = INF
	for node: Node in find_children("*", "RoadLine"):
		var road: RoadLine = node as RoadLine
		var along: float = road.curve.get_closest_offset(road.to_local(place))
		var at: Vector3 = road.to_global(road.curve.sample_baked(along))
		var far: float = at.distance_to(place)
		if far >= nearest:
			continue
		nearest = far
		var next: Vector3 = road.to_global(road.curve.sample_baked(minf(along + 1.0, road.curve.get_baked_length())))
		var ahead: Vector3 = next - at if next.distance_to(at) > 0.1 else Vector3.FORWARD
		if ahead.dot(pad.global_position - at) < 0.0:
			ahead = -ahead
		at.y = start.global_position.y
		best = Transform3D(Basis.looking_at(ahead), at)
	return best


## Traffic back to its starting places.
func reset() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"cars"):
		(node as TownCar).to_start()
