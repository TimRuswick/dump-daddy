class_name ResultsScreen
extends Control
## The end of a shift: the rank, and how it was earned.

signal again_pressed
signal title_pressed

## All ranks, lowest first.
@export var ranks: Array[RankDef] = []
## Seconds the buttons ignore input, so a Space held for a drift doesn't start the next shift.
@export_range(0.0, 2.0, 0.05, "suffix:s") var input_guard: float = 0.6

var rank: RankDef


func _ready() -> void:
	(%Again as Button).pressed.connect(again_pressed.emit)
	(%ToTitle as Button).pressed.connect(title_pressed.emit)


func show_results(shift: Shift, deliveries: int) -> void:
	rank = ranks[0]
	var next: RankDef = null
	for r: RankDef in ranks:
		if shift.money >= r.money:
			rank = r
		elif next == null:
			next = r
	(%Rank as Label).text = rank.name_key
	(%Rank as Label).modulate = rank.color
	(%Line as Label).text = rank.line_key
	(%Money as StatRow).set_value(shift.money)
	(%Deliveries as StatRow).set_value(deliveries)
	(%Pieces as StatRow).set_value(shift.pieces)
	(%Tips as StatRow).set_value(shift.tips)
	(%Smashes as StatRow).set_value(shift.smashes)
	(%Chain as StatRow).set_value(shift.best_chain)
	(%Next as Label).text = tr("UI_TOP_RANK") if next == null \
			else tr("UI_NEXT_RANK") % [CountUpLabel.format_number(next.money - shift.money), tr(next.name_key)]
	Sfx.play(&"rank")
	_guard()


func _guard() -> void:
	var buttons: Array[Button] = [%Again, %ToTitle]
	for b: Button in buttons:
		b.disabled = true
	await get_tree().create_timer(input_guard, true, false, true).timeout
	for b: Button in buttons:
		b.disabled = false
	if is_visible_in_tree():
		(%Again as Button).grab_focus()
