extends Button
class_name ModalChoicePill

## Reusable choice pill button for onboarding CharacterCreator.

signal choice_picked(choice_text: String)

var _choice_text: String = ""


func _ready() -> void:
	pressed.connect(func(): choice_picked.emit(_choice_text))


func setup(choice_text: String) -> void:
	_choice_text = choice_text
	text = choice_text
