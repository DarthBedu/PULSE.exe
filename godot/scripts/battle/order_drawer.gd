extends Panel

signal order_updated(new_hand: Array)
signal resume_battle_requested

@onready var slots_container: VBoxContainer = $Box/SlotsList
@onready var combo_badge: Label = $Box/ComboBadge
@onready var resume_btn: Button = $Box/ResumeBtn

var current_hand: Array = []
var selected_index: int = -1

func _ready() -> void:
	resume_btn.pressed.connect(_on_resume)

func open(hand: Array) -> void:
	current_hand = hand.duplicate()
	selected_index = -1
	visible = true
	_refresh_slots()

func _refresh_slots() -> void:
	for child in slots_container.get_children():
		child.queue_free()
	
	for i in range(current_hand.size()):
		var idx = i
		var pid = current_hand[idx]
		var pinfo = PromptData.get_prompt(pid)
		var p_tag = pinfo.get("tag", "Strike")
		var p_col = PromptData.TAG_COLORS.get(p_tag, Color.WHITE)
		
		var btn = Button.new()
		btn.custom_minimum_size = Vector2(0, 42)
		btn.add_theme_font_size_override("font_size", 11)
		
		var chip_tex = BnAtlas.get_chip_texture(pid)
		if chip_tex:
			btn.icon = chip_tex
			btn.expand_icon = true
		
		var p_name = pinfo.get("name", pid)
		var sel_mark = "▶ " if idx == selected_index else ""
		btn.text = " %sSlot %d: %s [%s] - %d DMG" % [sel_mark, idx + 1, p_name, p_tag, pinfo.get("damage", 0)]
		btn.add_theme_color_override("font_color", p_col)
		if idx == selected_index:
			btn.modulate = Color(1.2, 1.2, 0.4)
		
		btn.pressed.connect(func(): _on_slot_clicked(idx))
		slots_container.add_child(btn)
	
	_calculate_combos()

func _on_slot_clicked(idx: int) -> void:
	SoundManager.play_select()
	if selected_index == -1:
		selected_index = idx
	else:
		if selected_index != idx:
			# Swap slots
			var temp = current_hand[selected_index]
			current_hand[selected_index] = current_hand[idx]
			current_hand[idx] = temp
			SoundManager.play_confirm()
		selected_index = -1
	_refresh_slots()

func _calculate_combos() -> void:
	var combos_found = []
	for i in range(current_hand.size() - 1):
		var p1 = PromptData.get_prompt(current_hand[i])
		var p2 = PromptData.get_prompt(current_hand[i + 1])
		var t1 = p1.get("tag", "")
		var t2 = p2.get("tag", "")
		
		if t1 == "Boost" and t2 == "Strike":
			combos_found.append("BOOST > STRIKE (+20 DMG)")
		elif t1 == "Disrupt" and t2 == "Strike":
			combos_found.append("DISRUPT > STRIKE (VULNERABLE +15)")
		elif t1 == "Guard" and t2 == "Patch":
			combos_found.append("GUARD > PATCH (+50% HEAL)")
	
	if combos_found.size() > 0:
		combo_badge.text = "⚡ ACTIVE COMBOS:\n" + "\n".join(combos_found)
		combo_badge.modulate = Color(1.0, 0.85, 0.25)
	else:
		combo_badge.text = "No adjacent combo pairs in current sequence."
		combo_badge.modulate = Color(0.65, 0.75, 0.85)

func _on_resume() -> void:
	visible = false
	order_updated.emit(current_hand)
	resume_battle_requested.emit()
