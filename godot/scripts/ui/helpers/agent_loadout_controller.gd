extends RefCounted
class_name AgentLoadoutController

## Lazy-bound helper owning AgentTab's Loadouts sub-page:
## active prompt slots, Super Combo hints, presets, and slot picker modal.

const SLOT_BTN_SCENE: PackedScene = preload("res://scenes/ui/components/agent_loadout_slot_btn.tscn")
const PRESET_CARD_SCENE: PackedScene = preload("res://scenes/ui/components/agent_loadout_preset_card.tscn")
const PICKER_ROW_SCENE: PackedScene = preload("res://scenes/ui/components/agent_picker_row.tscn")
const SlotBtnScript = preload("res://scripts/ui/components/agent_loadout_slot_btn.gd")
const PresetCardScript = preload("res://scripts/ui/components/agent_loadout_preset_card.gd")
const PickerRowScript = preload("res://scripts/ui/components/agent_picker_row.gd")

var _host: Control = null
var _editing_slot_idx: int = -1
var _loadout1_btn: Button = null

func _init(host: Control = null) -> void:
	_host = host

func get_loadout1_button() -> Button:
	return _loadout1_btn

func cancel_picker() -> void:
	_editing_slot_idx = -1
	if _host == null:
		return
	var picker_panel: PanelContainer = _host.picker_panel as PanelContainer
	if picker_panel:
		picker_panel.visible = false

func get_normalized_active_prompts() -> Array:
	var raw: Array = Global.get_active_loadout_prompts()
	var out: Array = []
	for p in raw:
		if out.size() >= Global.MAX_LOADOUT_PROMPTS:
			break
		out.append(PromptData.normalize_name(str(p)))
	if out.is_empty():
		out.append("Cannon")
	return out

func build_pick_editor(prompts: Array) -> void:
	if _host == null:
		return
	var picker_panel: PanelContainer = _host.picker_panel as PanelContainer
	var loadouts_title: Label = _host._loadouts_title as Label
	var slot_grid: GridContainer = _host._slot_grid as GridContainer
	var add_prompt_btn: Button = _host._add_prompt_btn as Button
	var slots_full_lbl: Label = _host._slots_full_lbl as Label
	if picker_panel:
		picker_panel.visible = false
	if loadouts_title:
		loadouts_title.text = "BATTLE PROMPT LOADOUT (%d / %d)" % [prompts.size(), Global.MAX_LOADOUT_PROMPTS]
	_host._clear_children(slot_grid)

	var seen_copies: Dictionary = {}
	for i in range(prompts.size()):
		var pid: String = str(prompts[i])
		seen_copies[pid] = int(seen_copies.get(pid, 0)) + 1
		var btn: SlotBtnScript = SLOT_BTN_SCENE.instantiate() as SlotBtnScript
		slot_grid.add_child(btn)
		btn.setup(i, pid, int(seen_copies[pid]))
		btn.slot_pressed.connect(open_slot_picker)

	var can_add: bool = prompts.size() < Global.MAX_LOADOUT_PROMPTS
	if add_prompt_btn:
		add_prompt_btn.visible = can_add
		if can_add:
			add_prompt_btn.text = "+ ADD PROMPT (%d / %d)" % [prompts.size(), Global.MAX_LOADOUT_PROMPTS]
	if slots_full_lbl:
		slots_full_lbl.visible = not can_add

func refresh_loadouts_page() -> void:
	if _host == null:
		return
	var prompts: Array = get_normalized_active_prompts()
	var synergy_label: Label = _host.synergy_label as Label
	if synergy_label:
		var low_stock_any: bool = false
		var cnt_map: Dictionary = {}
		for rp in prompts:
			var spid: String = str(rp)
			cnt_map[spid] = int(cnt_map.get(spid, 0)) + 1
			if int(cnt_map[spid]) > Global.get_prompt_stock(spid):
				low_stock_any = true
				break
		if low_stock_any:
			synergy_label.text = "⚠ Low stock on some slots — only stocked copies spawn in battle! Restock at Kairo's."
			synergy_label.modulate = Color(1.0, 0.72, 0.30)
		else:
			var pa: Dictionary = ProgramAdvanceEngine.check_head_stack(prompts)
			if not pa.is_empty():
				synergy_label.text = "★ SUPER COMBO (IF DRAWN 1-3): %s (%d DMG) — %s" % [str(pa["title"]), int(pa["dmg"]), str(pa["description"])]
				synergy_label.modulate = Color(1.0, 0.85, 0.2)
			else:
				var hint: String = PromptData.pair_hint(str(prompts[0]), str(prompts[1])) if prompts.size() >= 2 else ""
				if hint != "":
					synergy_label.text = "⚡ %s (Deck shuffles each fight!)" % hint
					synergy_label.modulate = Color(0.3, 0.9, 1.0)
				else:
					synergy_label.text = "Max 3 copies/Prompt. Deck shuffles each fight — use MY PROMPTS slow-time to line up combos!"
					synergy_label.modulate = Color(0.7, 0.82, 0.92)

	var slot_grid: GridContainer = _host._slot_grid as GridContainer
	if slot_grid:
		build_pick_editor(prompts)

	var loadout_list: VBoxContainer = _host.loadout_list as VBoxContainer
	_host._clear_children(loadout_list)
	_loadout1_btn = null
	var accent: Color = _host._get_accent_color() as Color
	for i in range(Global.loadouts.size()):
		var idx: int = i
		var cur_lo: Dictionary = Global.loadouts[idx]
		var is_corrupted_slot: bool = (idx == 0 and Global.is_loadout1_corrupted())
		var is_active: bool = (idx == Global.active_loadout_index) and not is_corrupted_slot
		var card: PresetCardScript = PRESET_CARD_SCENE.instantiate() as PresetCardScript
		loadout_list.add_child(card)
		card.setup(idx, cur_lo, is_corrupted_slot, is_active, accent)
		if idx == 0:
			_loadout1_btn = card.get_select_button()
		card.loadout_selected.connect(on_loadout_preset_selected)
	var page_loadouts: VBoxContainer = _host.page_loadouts as VBoxContainer
	_host._finalize_scroll_page(page_loadouts)

func on_loadout_preset_selected(idx: int, is_corrupted_slot: bool) -> void:
	if _host == null:
		return
	if is_corrupted_slot:
		SoundManager.play_hurt()
		_host.corrupted_loadout_tapped.emit()
		return
	Global.set_active_loadout(idx)
	SoundManager.play_confirm()
	cancel_picker()
	refresh_loadouts_page()

func open_slot_picker(slot_idx: int) -> void:
	if _host == null:
		return
	var picker_panel: PanelContainer = _host.picker_panel as PanelContainer
	var picker_list: VBoxContainer = _host.picker_list as VBoxContainer
	var picker_title: Label = _host.picker_title as Label
	var remove_slot_btn: Button = _host._remove_slot_btn as Button
	if not picker_panel or not picker_list:
		return
	Global.normalize_collection()
	_editing_slot_idx = slot_idx
	if picker_title:
		picker_title.text = "CHOOSE PROMPT FOR SLOT #%d:" % (slot_idx + 1)
	_host._clear_children(picker_list)

	PromptUpgradeService.ensure_unlocked_from_inventory()
	var cur_prompts: Array = get_normalized_active_prompts()
	var current_pid: String = str(cur_prompts[slot_idx]) if slot_idx < cur_prompts.size() else ""
	for pid in PromptUpgradeService.get_unlocked_ids():
		var owned: int = int(Global.collection.get(pid, 0))
		var used_elsewhere: int = 0
		for j in range(cur_prompts.size()):
			if j != slot_idx and str(cur_prompts[j]) == pid:
				used_elsewhere += 1
		var is_cur_slot: bool = (current_pid == pid)
		var row: PickerRowScript = PICKER_ROW_SCENE.instantiate() as PickerRowScript
		picker_list.add_child(row)
		row.setup(pid, owned, used_elsewhere, is_cur_slot)
		row.picked.connect(on_picker_prompt_selected)

	if remove_slot_btn:
		var can_remove: bool = (slot_idx < cur_prompts.size() and cur_prompts.size() > 1)
		remove_slot_btn.visible = can_remove
		if can_remove:
			remove_slot_btn.text = "✕ REMOVE SLOT #%d" % (slot_idx + 1)

	picker_panel.visible = true
	_host._finalize_scroll_page(picker_panel)
	SoundManager.play_select()

func on_picker_prompt_selected(pid: String) -> void:
	if _host == null:
		return
	var slot_idx: int = _editing_slot_idx
	if slot_idx < 0:
		return
	var lo: Dictionary = Global.get_active_loadout()
	var lo_name: String = str(lo.get("name", "Standard"))
	var updated: Array = get_normalized_active_prompts()
	if slot_idx < updated.size():
		updated[slot_idx] = pid
	elif updated.size() < Global.MAX_LOADOUT_PROMPTS:
		updated.append(pid)
	Global.save_loadout(Global.active_loadout_index, lo_name, updated)
	SoundManager.play_confirm()
	cancel_picker()
	refresh_loadouts_page()

func on_remove_slot_pressed() -> void:
	if _host == null:
		return
	var slot_idx: int = _editing_slot_idx
	if slot_idx < 0:
		return
	var lo: Dictionary = Global.get_active_loadout()
	var lo_name: String = str(lo.get("name", "Standard"))
	var updated: Array = get_normalized_active_prompts()
	if slot_idx < updated.size() and updated.size() > 1:
		updated.remove_at(slot_idx)
		Global.save_loadout(Global.active_loadout_index, lo_name, updated)
	SoundManager.play_select()
	cancel_picker()
	refresh_loadouts_page()
