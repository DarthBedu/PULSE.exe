extends Button
class_name AgentPickerRow

signal picked(prompt_id: String)

var _prompt_id: String = ""


func _ready() -> void:
	pressed.connect(func(): picked.emit(_prompt_id))


func setup(prompt_id: String, owned: int, used_elsewhere: int = 0, is_current_slot: bool = false) -> void:
	_prompt_id = prompt_id
	var pinfo: Dictionary = PromptData.get_effective_prompt(prompt_id)
	var tag: String = str(pinfo.get("tag", "Strike"))
	var cost: int = int(round(float(pinfo.get("compute_cost", 70.0))))
	var g_label: String = str(pinfo.get("grade_label", "Mk I"))
	var max_copies: int = Global.MAX_COPIES_PER_PROMPT
	var slot_count: int = mini(max_copies, used_elsewhere + (1 if is_current_slot else 0))
	var maxed: bool = (used_elsewhere >= max_copies) and not is_current_slot
	disabled = maxed
	var warn: String = " [RESTOCK]" if (used_elsewhere + 1 > owned and not maxed) else ""
	var suffix: String = " [MAX 3]" if maxed else warn
	text = "%s %s [%s · %d%%]  Slots:%d/%d  Stock:%d%s" % [
		str(pinfo.get("name", prompt_id)), g_label, tag.to_upper(), cost, slot_count, max_copies, owned, suffix
	]
	var base_col: Color = PromptData.TAG_COLORS.get(tag, Color.WHITE)
	modulate = Color(base_col.r, base_col.g, base_col.b, 0.48) if maxed else base_col
