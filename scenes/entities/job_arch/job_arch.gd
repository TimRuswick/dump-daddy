class_name JobArch
extends Node3D
## A pop-up arch at the dump. Driving through it takes the job shown on its board.

signal driven_through(job: JobDef)

## Jobs it can offer. It moves on to the next one every time it shows.
@export var offers: Array[JobDef] = []
## 1 shows after every delivery, 3 only every third time.
@export_range(1, 10, 1) var shows_every: int = 1
## Half the width of the opening.
@export_range(1.0, 10.0, 0.1, "suffix:m") var half_width: float = 5.0
## Tallest the truck may be above the ground and still count.
@export_range(1.0, 20.0, 0.5, "suffix:m") var opening_height: float = 6.0

## The job on the board, or null while the arch is down.
var job: JobDef

var _shows: int = 0
var _last: Vector3 = Vector3.INF

@onready var _icon: Sprite3D = %Icon
@onready var _name: Label3D = %Name
@onready var _pay: Label3D = %Pay
@onready var _glow: MeshInstance3D = %Glow
@onready var _pop: PopIn = %PopIn


func _ready() -> void:
	visible = false


## Pops up if it's this arch's turn. round is 0 for the first choice of a shift.
func offer(round_number: int) -> void:
	if (round_number + 1) % shows_every != 0 or offers.is_empty():
		fold()
		return
	job = offers[_shows % offers.size()]
	_shows += 1
	_last = Vector3.INF
	_icon.texture = job.trash.icon
	_name.text = job.trash.name_key
	_pay.text = "$%d" % job.base_pay()
	_pay.modulate = job.trash.color
	(_glow.material_override as StandardMaterial3D).albedo_color = Color(job.trash.color, 0.28)
	visible = true
	_pop.play()


## Gone at once.
func fold() -> void:
	job = null
	visible = false


## Forgets which job is next, for a new shift.
func reset() -> void:
	_shows = 0
	fold()


## Tells the arch where the truck is. Emits driven_through when it crosses the opening.
func track(place: Vector3) -> void:
	if job == null:
		return
	var here: Vector3 = to_local(place)
	var before: Vector3 = _last
	_last = here
	if before == Vector3.INF or signf(before.z) == signf(here.z):
		return
	if absf(here.x) < half_width and here.y < opening_height:
		driven_through.emit(job)
