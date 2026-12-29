extends Button
class_name DeskQuickChip

## Quick-command chip button for TalkTab.

signal chip_pressed(prompt: String, auto_send: bool)

var _prompt: String = ""
var _auto_send: bool = false

func _ready() -> void:
	pressed.connect(func(): chip_pressed.emit(_prompt, _auto_send))

func setup(label_text: String, prompt_text: String, is_auto_send: bool) -> void:
	text = label_text
	_prompt = prompt_text
	_auto_send = is_auto_send
