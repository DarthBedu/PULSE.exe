extends HBoxContainer
class_name BattleCamAxisRow

## Axis slider row component for BattleHUD's CameraDebugPanel.

signal axis_changed(val: float)

@export var axis_key: String = "x"
@export var axis_label: String = "X"
@export var min_val: float = -10.0
@export var max_val: float = 10.0
@export var step_val: float = 0.1
@export var fmt_str: String = "%.1f"

@onready var _name_lbl: Label = %NameLbl
@onready var _minus_btn: Button = %MinusBtn
@onready var _slider: HSlider = %Slider
@onready var _plus_btn: Button = %PlusBtn
@onready var _val_lbl: Label = %ValLbl


func _ready() -> void:
	if _name_lbl:
		_name_lbl.text = axis_label
	if _slider:
		_slider.min_value = min_val
		_slider.max_value = max_val
		_slider.step = step_val
		_slider.value_changed.connect(func(v: float):
			update_label()
			axis_changed.emit(v)
		)
	if _minus_btn:
		_minus_btn.pressed.connect(func():
			if _slider:
				_slider.value = clampf(_slider.value - step_val, min_val, max_val)
		)
	if _plus_btn:
		_plus_btn.pressed.connect(func():
			if _slider:
				_slider.value = clampf(_slider.value + step_val, min_val, max_val)
		)
	update_label()


func set_value_silent(v: float) -> void:
	if _slider:
		_slider.set_value_no_signal(v)
	update_label()


func get_value() -> float:
	return _slider.value if _slider else 0.0


func update_label() -> void:
	if _val_lbl and _slider:
		_val_lbl.text = fmt_str % _slider.value
