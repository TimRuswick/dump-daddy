class_name Shift
extends Node
## One shift: the clock and the money. Listens to the jobs and the tip chain.

signal money_changed(money: int)
## A whole second passed. Only while the clock runs.
signal second_passed(left: int)
signal time_added(seconds: float)
signal over

@export var rules: RunRules
@export var jobs: JobRunner
@export var chain: TipChain

var time_left: float = 0.0
var money: int = 0
var running: bool = false
## For the results screen.
var tips: int = 0
var pieces: int = 0
var smashes: int = 0
var best_chain: int = 0


func _ready() -> void:
	jobs.grabbed.connect(_on_grabbed)
	jobs.delivered.connect(_on_delivered)
	chain.banked.connect(_on_banked)
	jobs.truck.smashed.connect(func(_thing: Smashable) -> void: smashes += int(running))


func start() -> void:
	time_left = rules.start_seconds
	money = 0
	tips = 0
	pieces = 0
	smashes = 0
	best_chain = 0
	chain.reset()
	running = true
	money_changed.emit(money)


func _physics_process(delta: float) -> void:
	if not running:
		return
	var before: int = ceili(time_left)
	time_left = maxf(time_left - delta / Engine.time_scale, 0.0)
	if ceili(time_left) != before:
		second_passed.emit(ceili(time_left))
	if time_left <= 0.0:
		chain.bank()
		running = false
		over.emit()


func _add_time(seconds: float) -> void:
	time_left += seconds
	time_added.emit(seconds)


func _earn(amount: int) -> void:
	money += amount
	money_changed.emit(money)


func _on_grabbed(_count: int, _worth: int, _step: int) -> void:
	pieces += 1
	_add_time(rules.grab_seconds)


func _on_delivered(receipt: Receipt) -> void:
	_earn(receipt.total)
	_add_time(receipt.seconds)


func _on_banked(amount: int, count: int) -> void:
	tips += amount
	best_chain = maxi(best_chain, count)
	_earn(amount)
