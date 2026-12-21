class_name ButtonFeel
extends JuiceNode
## Makes a button react to hover, focus, press and release. Child of any BaseButton.

## Size while hovered or focused.
@export_range(1.0, 1.5, 0.01) var hover_scale: float = 1.08
## Size while held down.
@export_range(0.5, 1.0, 0.01) var press_scale: float = 0.9
## Seconds for each change.
@export_range(0.01, 0.5, 0.01, "suffix:s") var duration: float = 0.1
## Sound id from sfx.json when hovered or focused. Empty is silent.
@export var hover_sound: StringName = &"ui_focus"
## Sound id from sfx.json when pressed. Empty is silent.
@export var press_sound: StringName = &"ui_press"

var _scale_now: float = 1.0
var _hot: bool = false


func _ready() -> void:
	super()
	var button: BaseButton = target as BaseButton
	if button == null:
		push_warning("ButtonFeel needs a button as its target: %s" % get_path())
		return
	button.mouse_entered.connect(_refresh.bind(button, true))
	button.focus_entered.connect(_refresh.bind(button, true))
	button.mouse_exited.connect(_refresh.bind(button, false))
	button.focus_exited.connect(_refresh.bind(button, false))
	button.button_down.connect(_on_down)
	button.button_up.connect(_refresh.bind(button, false))


func _refresh(button: BaseButton, may_sound: bool) -> void:
	var hot: bool = not button.disabled and (button.has_focus() or button.is_hovered())
	if hot and not _hot and may_sound and hover_sound != &"":
		Sfx.play(hover_sound)
	_hot = hot
	_go(hover_scale if hot else 1.0)


func _on_down() -> void:
	if press_sound != &"":
		Sfx.play(press_sound)
	_go(press_scale)


func _go(to: float) -> void:
	var goal: float = 1.0 + (to - 1.0) * _strength()
	var tween: Tween = _scale_tween()
	tween.tween_method(_step, _scale_now, goal, duration) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _step(value: float) -> void:
	_scale_now = value
	_apply_scale(Vector2.ONE * value)
