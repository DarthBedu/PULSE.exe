extends Button
class_name GridSubchapterBtn

signal subchapter_selected(sub_idx: int)

var _sub_idx: int = 1


func _ready() -> void:
	pressed.connect(func(): subchapter_selected.emit(_sub_idx))


func setup(ch: int, sub_idx: int, sub_name: String, is_unlocked: bool, is_cleared: bool, rank: String) -> void:
	_sub_idx = sub_idx
	disabled = not is_unlocked
	var badge := (" [%s]" % rank) if rank != "" else ""
	if not is_unlocked:
		text = "⊘ %d.%d" % [ch, sub_idx]
	elif not is_cleared:
		text = "▶ %d.%d %s" % [ch, sub_idx, sub_name]
	else:
		text = "%d.%d %s%s" % [ch, sub_idx, sub_name, badge]
