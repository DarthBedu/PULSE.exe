extends PanelContainer
class_name TodoCard

signal item_completed(item_text: String)

@onready var check_box: CheckBox = $HBox/CheckBox
@onready var label: RichTextLabel = $HBox/Label
@onready var reward_label: Label = $HBox/RewardLabel

var todo_text: String = ""
var is_done: bool = false

func setup(index: int, text: String) -> void:
	todo_text = text
	if label:
		label.text = "%d. %s" % [index, text]

func _ready() -> void:
	if check_box:
		check_box.toggled.connect(_on_toggled)

func _on_toggled(pressed: bool) -> void:
	if pressed and not is_done:
		is_done = true
		check_box.disabled = true
		if label:
			label.text = "[s]" + label.text + "[/s]"
			label.modulate = Color(0.6, 0.6, 0.6)
		if reward_label:
			reward_label.visible = true
			reward_label.text = "+10 🪙"

		PulseBridge.mark_todo_done(todo_text, func(success: bool):
			if success:
				item_completed.emit(todo_text)
		)
