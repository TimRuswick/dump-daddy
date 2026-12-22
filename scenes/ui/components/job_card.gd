@tool
class_name JobCard
extends PanelContainer
## What a job is and what it pays. Shown for the arch ahead, before taking the job.

@export var job: JobDef:
	set(v):
		if v == job:
			return
		job = v
		_refresh()


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	if not is_node_ready() or job == null:
		return
	(%Icon as TextureRect).texture = job.trash.icon
	(%Name as Label).text = job.trash.name_key
	(%Name as Label).modulate = job.trash.color
	(%Pay as Label).text = "$" + CountUpLabel.format_number(job.base_pay())
	# The editor preview has no translations, so there is nothing to put the numbers in.
	var stops: String = tr("UI_STOPS_EXTRA")
	(%Stops as Label).text = stops % [job.quota, job.extras] if stops.contains("%") else stops
	(%Rule as Label).text = job.trash.rule_key
	(%Hood as Label).text = job.neighborhood.name_key
	(%HoodRule as Label).text = job.neighborhood.smash_rule_key
	(%HoodTag as Control).self_modulate = job.neighborhood.color
	if visible and not Engine.is_editor_hint():
		(%PopIn as PopIn).play()
