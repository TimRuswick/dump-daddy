class_name Hud
extends Control
## Everything shown while driving. Reads the systems, never changes them.

@export var shift: Shift
@export var jobs: JobRunner
@export var chain: TipChain
@export var truck: Truck

@export_group("Colors")
@export var good: Color = Color(0.68, 0.86, 0.12)
@export var bad: Color = Color(1.0, 0.36, 0.3)
@export var plain: Color = Color(0.96, 0.97, 0.94)
## FRESH, RIPE and ROTTEN.
@export var rating_colors: Array[Color] = [Color(0.56, 0.72, 0.05), Color(0.88, 0.62, 0.1), Color(0.75, 0.22, 0.17)]

@export_group("Timing")
## How long the money line of a delivery stays. The game keeps running under it.
@export_range(0.5, 6.0, 0.1, "suffix:s") var delivery_stay: float = 2.4

@onready var _money: IconCounter = %Money
@onready var _clock: Label = %Clock
@onready var _clock_punch: Punch = %ClockPunch
@onready var _time_added: TipFeed = %TimeAdded
@onready var _job_panel: Control = %JobPanel
@onready var _fresh: MeterBar = %Fresh
@onready var _fuse: MeterBar = %Fuse
@onready var _count: Label = %Count
@onready var _count_punch: Punch = %CountPunch
@onready var _pay_now: Label = %PayNow
@onready var _boost: MeterBar = %Boost
@onready var _preview: JobCard = %Preview
@onready var _banner: Banner = %Banner
@onready var _feed: TipFeed = %Feed
@onready var _chain_box: Control = %ChainBox
@onready var _chain_text: Label = %ChainText
@onready var _chain_bar: MeterBar = %ChainBar
@onready var _chain_punch: Punch = %ChainPunch
@onready var _flash: Flash = %Flash

var _shown_pay: int = -1
var _shown_clock: String = ""


func _ready() -> void:
	shift.money_changed.connect(func(money: int) -> void: _money.set_value(money))
	shift.time_added.connect(_on_time_added)
	shift.second_passed.connect(_on_second)
	jobs.offers_shown.connect(_on_offers)
	jobs.job_taken.connect(_on_job_taken)
	jobs.grabbed.connect(_on_grabbed)
	jobs.quota_met.connect(_on_quota_met)
	jobs.delivered.connect(_on_delivered)
	jobs.load_exploded.connect(_on_exploded)
	jobs.goods_broken.connect(func(amount: int) -> void: _feed.add_line("%s  -$%d" % [tr("TIP_BROKEN"), amount], bad))
	jobs.fined.connect(func(amount: int, thing: Smashable) -> void: _feed.add_line("%s  -$%d" % [tr("TIP_FINE") % tr(thing.def.name_key), amount], bad))
	chain.added.connect(_on_tip)
	chain.banked.connect(_on_banked)


## Clean slate for a new shift.
func begin() -> void:
	_money.set_value(0, true)
	_feed.clear()
	_time_added.clear()
	_banner.dismiss()
	_job_panel.visible = false
	_chain_box.visible = false
	_preview.visible = false


func _process(_delta: float) -> void:
	if not visible or get_tree().paused:
		return
	var left: float = shift.time_left
	var text: String = "%.1f" % left if left < shift.rules.hurry_seconds else str(ceili(left))
	if text != _shown_clock:
		_shown_clock = text
		_clock.text = text
	_clock.modulate = bad if left < shift.rules.hurry_seconds else plain
	_boost.value = truck.tank
	if chain.count > 0:
		_chain_bar.value = chain.left / chain.rules.chain_seconds
	if jobs.job == null:
		var arch: JobArch = jobs.arch_ahead()
		_preview.job = arch.job if arch != null else null
		_preview.visible = arch != null
		return
	_preview.visible = false
	_update_job()


func _update_job() -> void:
	var job: JobDef = jobs.job
	var rating: Receipt.Rating = jobs.rating()
	var ripe_end: float = job.fresh_seconds * jobs.rules.ripe_share
	match rating:
		Receipt.Rating.FRESH:
			_fresh.value = 1.0 - jobs.job_time / job.fresh_seconds
		Receipt.Rating.RIPE:
			_fresh.value = 1.0 - (jobs.job_time - job.fresh_seconds) / (ripe_end - job.fresh_seconds)
		_:
			_fresh.value = 1.0
	_fresh.label_key = Receipt.RATING_KEYS[rating]
	_fresh.fill_color = rating_colors[rating]
	var fuse: float = jobs.fuse_left()
	_fuse.visible = fuse >= 0.0
	if fuse >= 0.0:
		_fuse.value = fuse / job.trash.fuse_seconds
	var pay: int = jobs.pay_now()
	if pay != _shown_pay:
		_shown_pay = pay
		_pay_now.text = "$" + CountUpLabel.format_number(pay)


func _show_count() -> void:
	var job: JobDef = jobs.job
	var over: int = jobs.pieces - job.quota
	_count.text = tr("UI_COUNT") % [jobs.pieces, job.quota] if over <= 0 else tr("UI_COUNT_EXTRA") % [job.quota, job.quota, over]


func _on_second(left: int) -> void:
	if left <= shift.rules.hurry_seconds:
		_clock_punch.play()


func _on_time_added(seconds: float) -> void:
	_time_added.add_line("+%s s" % String.num(seconds, 1).trim_suffix(".0"), good)
	_clock_punch.play(1.0 if seconds < 5.0 else 2.0)


func _on_offers() -> void:
	_job_panel.visible = false
	if jobs.deliveries == 0:
		_banner.show_message(tr("BANNER_PICK"), tr("BANNER_PICK_SUB"), plain)


func _on_job_taken(job: JobDef) -> void:
	(%JobIcon as TextureRect).texture = job.trash.icon
	(%JobName as Label).text = job.trash.name_key
	(%JobName as Label).modulate = job.trash.color
	_job_panel.visible = true
	_show_count()
	_banner.show_message(tr(job.trash.name_key), tr(job.trash.rule_key), job.trash.color)


func _on_grabbed(_total: int, worth: int, step: int) -> void:
	_show_count()
	_count_punch.play()
	if step > 0:
		_feed.add_line("%s  $%d" % [tr("TIP_STREAK") % (step + 1), worth], jobs.job.trash.color)


func _on_quota_met() -> void:
	var more: int = jobs.waiting().size()
	_banner.show_message(tr("BANNER_QUOTA"), tr("BANNER_QUOTA_SUB") % more if more > 0 else tr("BANNER_QUOTA_ALL"), plain)
	_count_punch.play(2.0)


func _on_delivered(r: Receipt) -> void:
	var rating: String = tr(Receipt.RATING_KEYS[r.rating])
	var sign_text: String = "+" if r.rating_pay >= 0 else "-"
	var sub: String = tr("UI_LOAD") + " $" + CountUpLabel.format_number(r.load_pay)
	if r.rating_pay != 0:
		sub += "   %s %s$%s" % [rating, sign_text, CountUpLabel.format_number(absi(r.rating_pay))]
	if r.broken > 0:
		sub += tr("BANNER_LINE_BROKEN") % CountUpLabel.format_number(r.broken)
	if r.fines > 0:
		sub += tr("BANNER_LINE_FINES") % CountUpLabel.format_number(r.fines)
	_banner.show_message(tr("BANNER_DELIVERED") % [rating, CountUpLabel.format_number(r.total)], sub, rating_colors[r.rating].lightened(0.25), delivery_stay)
	_flash.play()


func _on_exploded() -> void:
	_banner.show_message(tr("BANNER_EXPLODED"), tr("BANNER_EXPLODED_SUB"), bad, delivery_stay)
	_flash.play()


func _on_tip(name_key: String, value: int, _total: int) -> void:
	_feed.add_line("%s  $%d" % [tr(name_key), value], plain)
	_chain_box.visible = true
	_chain_text.text = "$%d  x%.1f" % [chain.sum, chain.multiplier()]
	_chain_punch.play()


func _on_banked(amount: int, steps: int) -> void:
	_chain_box.visible = false
	if steps > 1:
		_feed.add_line("%s  $%d" % [tr("TIP_CHAIN") % steps, amount], good)
