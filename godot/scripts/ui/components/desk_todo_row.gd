extends HBoxContainer
class_name DeskTodoRow

## Reusable to-do / daily quest row for MainTab and its TodoSheet.

signal toggled_item(index: int)

@onready var _chk: CheckBox = %CheckBox
@onready var _lbl: Label = %TaskLabel
@onready var _badge: Label = %WeightBadge

var _item_index: int = -1
var _binding: bool = false

func _ready() -> void:
	if _chk:
		_chk.toggled.connect(func(_pressed: bool):
			if not _binding and _item_index >= 0:
				toggled_item.emit(_item_index)
		)
	if _lbl:
		_lbl.gui_input.connect(func(ev: InputEvent):
			if (ev is InputEventScreenTouch and ev.pressed) or (ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed):
				if _chk and not _chk.disabled:
					_chk.button_pressed = not _chk.button_pressed
		)

func setup(item: Dictionary, idx: int, is_next: bool, row_height: int) -> void:
	_item_index = idx
	custom_minimum_size = Vector2(0, row_height)

	var chk: CheckBox = _chk if _chk != null else get_node_or_null("%CheckBox") as CheckBox
	var lbl: Label = _lbl if _lbl != null else get_node_or_null("%TaskLabel") as Label
	var badge: Label = _badge if _badge != null else get_node_or_null("%WeightBadge") as Label

	var is_done: bool = bool(item.get("done", false))
	if chk:
		_binding = true
		chk.button_pressed = is_done
		chk.disabled = item.has("kind")
		_binding = false

	if lbl:
		var q_txt := str(item.get("text", ""))
		if item.has("kind") and item.has("target"):
			q_txt += " (%d/%d)" % [int(item.get("progress", 0)), int(item.get("target", 1))]
		if is_done:
			lbl.text = q_txt
			lbl.modulate = Color(0.66, 0.7, 0.76)
		elif is_next:
			lbl.text = "▶ " + q_txt
			lbl.modulate = Color(0.55, 0.95, 1.0)
		else:
			lbl.text = q_txt
			lbl.modulate = Color(0.9, 0.95, 1.0)

	if badge:
		var w := int(item.get("weight", 2))
		var w_str := "MED"
		var w_col := Color(0.3, 0.8, 1.0)
		if w >= 3:
			w_str = "HIGH"
			w_col = Color(1.0, 0.4, 0.4)
		elif w <= 1:
			w_str = "LOW"
			w_col = Color(0.5, 0.7, 0.5)
		badge.text = "[%s]" % w_str
		badge.modulate = w_col
