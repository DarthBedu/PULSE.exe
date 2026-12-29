extends PanelContainer
class_name AgentLoadoutPresetCard

signal loadout_selected(idx: int, is_corrupted: bool)

@onready var _select_btn: Button = %SelectBtn
@onready var _name_lbl: Label = %NameLbl
@onready var _prompts_lbl: Label = %PromptsLbl

var _idx: int = 0
var _is_corrupted: bool = false


func _ready() -> void:
	if _select_btn:
		_select_btn.pressed.connect(func(): loadout_selected.emit(_idx, _is_corrupted))


func get_select_button() -> Button:
	return _select_btn


func setup(idx: int, cur_lo: Dictionary, is_corrupted_slot: bool, is_active: bool, accent: Color) -> void:
	_idx = idx
	_is_corrupted = is_corrupted_slot

	var base_sb := get_theme_stylebox("panel")
	var card_sb: StyleBoxFlat = base_sb.duplicate() as StyleBoxFlat if base_sb is StyleBoxFlat else StyleBoxFlat.new()
	card_sb.bg_color = Color(0.16, 0.05, 0.07, 0.95) if is_corrupted_slot else (Color(0.08, 0.14, 0.24, 0.95) if is_active else Color(0.05, 0.08, 0.15, 0.9))
	card_sb.border_width_left = 3 if is_corrupted_slot else (2 if is_active else 1)
	card_sb.border_color = Color(1.0, 0.30, 0.30) if is_corrupted_slot else (accent if is_active else Color(0.2, 0.35, 0.55))
	add_theme_stylebox_override("panel", card_sb)

	if _select_btn:
		_select_btn.text = "▲ LOAD" if is_corrupted_slot else ("ACTIVE" if is_active else "EQUIP")
		if is_corrupted_slot:
			_select_btn.modulate = Color(1.0, 0.45, 0.35)
		elif is_active:
			_select_btn.modulate = accent
		else:
			_select_btn.modulate = Color.WHITE

	if _name_lbl:
		if is_corrupted_slot:
			_name_lbl.text = "1. %s  [▲ CORRUPTED]" % Global.shown_loadout_name(str(cur_lo.get("name", "Standard")))
			_name_lbl.modulate = Color(1.0, 0.55, 0.45)
		else:
			_name_lbl.text = "%d. %s" % [idx + 1, Global.shown_loadout_name(str(cur_lo.get("name", "Slot %d" % (idx + 1))))]
			_name_lbl.modulate = Color.WHITE

	if _prompts_lbl:
		if is_corrupted_slot:
			_prompts_lbl.text = "[ERROR: DEFAULT PROMPT SETUP UNUSABLE — VIRUS INTERFERENCE]"
			_prompts_lbl.modulate = Color(1.0, 0.40, 0.40)
		else:
			var raw_prompts: Array = cur_lo.get("prompts", [])
			var disp_prompts: Array[String] = []
			for rp in raw_prompts:
				disp_prompts.append(PromptData.normalize_name(str(rp)))
			_prompts_lbl.text = "(%d/10) [%s]" % [disp_prompts.size(), ", ".join(disp_prompts)]
			_prompts_lbl.modulate = Color(0.75, 0.85, 0.95)
