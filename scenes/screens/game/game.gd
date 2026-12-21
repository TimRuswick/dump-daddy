class_name Game
extends Node3D
## The only scene: the town is always loaded, and the title, HUD, pause and results sit on top.
## Changing screens only shows and hides things.

enum Screen { TITLE, PLAYING, PAUSED, RESULTS }

## Fuel in the tank at the start of a shift, 0 to 1.
@export_range(0.0, 1.0, 0.05) var start_tank: float = 0.5
## Speed of the title screen's camera around the dump.
@export_range(0.0, 30.0, 0.5, "suffix:°/s") var title_spin: float = 5.0

var screen: Screen = Screen.TITLE

@onready var town: Town = %Town
@onready var truck: Truck = %Truck
@onready var jobs: JobRunner = %Jobs
@onready var shift: Shift = %Shift
@onready var chain: TipChain = %TipChain
@onready var stunts: StuntWatcher = %Stunts
@onready var _field: SmashField = %SmashField
@onready var _camera: ChaseCamera = %ChaseCamera
@onready var _title_pivot: Node3D = %TitlePivot
@onready var _title_camera: Camera3D = %TitleCamera
@onready var _driver: PlayerDriver = truck.get_node(^"%PlayerDriver") as PlayerDriver
@onready var _effects: TruckEffects = truck.get_node(^"%Effects") as TruckEffects
@onready var _visual: TruckVisual = truck.get_node(^"%Visual") as TruckVisual
@onready var _title: TitleScreen = %Title
@onready var _hud: Hud = %Hud
@onready var _pause: PauseScreen = %Pause
@onready var _results: ResultsScreen = %Results


func _ready() -> void:
	_title.play_pressed.connect(play)
	_title.quit_pressed.connect(get_tree().quit)
	_pause.resume_pressed.connect(resume)
	_pause.restart_pressed.connect(play)
	_pause.title_pressed.connect(show_title)
	_results.again_pressed.connect(play)
	_results.title_pressed.connect(show_title)
	shift.over.connect(_on_over)
	show_title()


func show_title() -> void:
	_set_screen(Screen.TITLE)
	_clean_town()
	shift.running = false
	chain.reset()
	jobs.stop()
	_effects.stop()
	_title_camera.make_current()


func play() -> void:
	_set_screen(Screen.PLAYING)
	_clean_town()
	truck.tank = start_tank
	_camera.make_current()
	_camera.snap()
	_effects.stop()
	_effects.start_engine()
	shift.start()
	_hud.begin()
	jobs.start()
	Sfx.play(&"shift_start")


func pause() -> void:
	_set_screen(Screen.PAUSED)


func resume() -> void:
	_set_screen(Screen.PLAYING)


func _set_screen(to: Screen) -> void:
	screen = to
	get_tree().paused = to == Screen.PAUSED
	_title.visible = to == Screen.TITLE
	_hud.visible = to == Screen.PLAYING or to == Screen.PAUSED
	_pause.visible = to == Screen.PAUSED
	_results.visible = to == Screen.RESULTS
	_driver.enabled = to == Screen.PLAYING
	stunts.enabled = to == Screen.PLAYING


func _clean_town() -> void:
	_field.reset()
	town.reset()
	truck.place(town.start.global_transform)
	_visual.reset()


func _on_over() -> void:
	jobs.stop()
	_effects.stop()
	_results.show_results(shift, jobs.deliveries)
	_set_screen(Screen.RESULTS)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		if screen == Screen.PLAYING:
			pause()
		elif screen == Screen.PAUSED:
			resume()
	elif event.is_action_pressed(&"reset_truck") and screen == Screen.PLAYING:
		_rescue()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and screen == Screen.PLAYING:
		pause()


func _process(delta: float) -> void:
	if screen == Screen.TITLE:
		_title_pivot.rotate_y(deg_to_rad(title_spin) * delta)
	if truck.global_position.y < -10.0:
		_rescue()


## Back on the nearest road, facing the dump.
func _rescue() -> void:
	truck.place(town.nearest_road(truck.global_position))
	_camera.snap()
	Sfx.play(&"reset")
