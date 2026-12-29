extends HBoxContainer
class_name GridSandboxOptionRow

@export var label_text: String = "OPTION"

@onready var _label: Label = %Label
@onready var _option: OptionButton = %Option


func _ready() -> void:
	if _label and label_text != "":
		_label.text = label_text


func setup(p_label: String, items: Array, selected: int) -> void:
	label_text = p_label
	_label.text = p_label
	_option.clear()
	for it in items:
		_option.add_item(str(it))
	_option.select(clampi(selected, 0, maxi(0, items.size() - 1)))


func get_selected() -> int:
	return _option.selected
