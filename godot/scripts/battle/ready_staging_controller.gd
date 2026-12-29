extends Control
class_name ReadyStagingController

## Pre-Port In Tactical Staging & Loadout Check Modal
signal port_in_confirmed(sector_idx: int, wave_idx: int, sector_name: String)
signal edit_folder_requested
signal go_to_desk_requested
signal canceled

const CHIP_BADGE_SCENE: PackedScene = preload("res://scenes/ui/components/modal_staging_chip_badge.tscn")

@onready var modal_panel: PanelContainer = %PanelContainer
@onready var sector_title_label: Label = %SectorTitleLabel
@onready var threat_label: Label = %ThreatLabel
@onready var enemies_label: Label = %EnemiesLabel
@onready var drops_label: Label = %DropsLabel

@onready var folder_name_label: Label = %FolderNameLabel
@onready var chips_container: HBoxContainer = %ChipsContainer
@onready var combo_label: Label = %ComboLabel
@onready var edit_folder_btn: Button = %EditFolderBtn

@onready var _vitals_lbl: Label = %StagingVitalsLabel
@onready var cancel_btn: Button = %CancelBtn
@onready var port_in_btn: Button = %PortInBtn

var target_sector_idx: int = 0
var target_wave_idx: int = 0
var target_sector_name: String = "Task Sector"
var current_config: Dictionary = {}
var _is_closing: bool = false
var _low_hp_redirect: bool = false
var _fade_tween: Tween = null


func open(config: Dictionary) -> void:
	current_config = config
	var sec_name = str(config.get("name", "Task Sector"))
	var tokens = int(config.get("tokens", 40))
	var threat = "BOSS" if config.get("boss", false) else "NORMAL"
	var enemies = config.get("enemies", [])
	var desc := _format_enemy_summary(enemies)
	open_staging(0, 0, sec_name, desc, threat, tokens)
	var wk := str(current_config.get("wave_key", ""))
	if wk != "" and Global.SECTOR_FIRST_CLEAR_BOUNTIES.has(wk) and not Global.is_sector_first_clear_claimed(wk) and drops_label:
		drops_label.text += "\n★ FIRST CLEAR: %s" % str(Global.SECTOR_FIRST_CLEAR_BOUNTIES[wk].get("label", ""))
	var is_free := bool(current_config.get("is_tutorial", false)) or bool(current_config.get("is_chip_tutorial", false)) or bool(current_config.get("is_tile_tutorial", false)) or bool(current_config.get("is_element_tutorial", false))
	_low_hp_redirect = false
	if _vitals_lbl:
		_vitals_lbl.visible = true
		var stake_str := "FREE" if is_free else ("-%d EN" % Global.get_port_in_stake())
		var sync_str := "+15% CHARGE" if Global.sync_rate >= 80.0 else ("-15% LOW" if Global.sync_rate < 50.0 else "NORMAL")
		_vitals_lbl.text = "PET ENERGY: %d/%d (Stake: %s)  |  SYNAPSE: %d%% (%s)" % [Global.pet_hp, Global.max_hp, stake_str, int(Global.sync_rate), sync_str]
		if not is_free and not Global.can_afford_port_in():
			_vitals_lbl.modulate = Color(1.0, 0.50, 0.35)
		elif Global.sync_rate >= 80.0:
			_vitals_lbl.modulate = Color(0.35, 1.0, 0.85)
		else:
			_vitals_lbl.modulate = Color(0.85, 0.92, 1.0)
	if port_in_btn:
		if is_free:
			port_in_btn.disabled = false
			port_in_btn.text = "PORT IN (FREE)"
		elif Global.can_afford_port_in():
			port_in_btn.disabled = false
			port_in_btn.text = "PORT IN (-%d ENERGY STAKE)" % Global.get_port_in_stake()
		else:
			_low_hp_redirect = true
			port_in_btn.disabled = false
			port_in_btn.text = "⊕ LOW PET ENERGY (%d/%d) — FEED SNACK" % [Global.pet_hp, Global.max_hp]


func _format_enemy_summary(enemies: Array) -> String:
	if enemies.is_empty():
		return "Standard Sector Viruses"
	var counts: Dictionary = {}
	var order: Array[String] = []
	for entry in enemies:
		var vid := ""
		if entry is Array and entry.size() > 0:
			vid = str(entry[0])
		elif entry is Dictionary:
			vid = str(entry.get("id", entry.get("name", "")))
		else:
			vid = str(entry)
		if vid == "":
			continue
		var label := vid.to_upper()
		if VirusDatabase.TYPES.has(vid):
			label = str(VirusDatabase.TYPES[vid].get("name", vid)).to_upper()
		var badge := VirusDatabase.format_weakness_badge(vid)
		if badge != "":
			label = "%s [%s]" % [label, badge]
		if not counts.has(label):
			counts[label] = 0
			order.append(label)
		counts[label] += 1
	var parts: Array[String] = []
	for label in order:
		var c: int = int(counts[label])
		parts.append("%s x%d" % [label, c] if c > 1 else label)
	return ", ".join(parts) if not parts.is_empty() else "Standard Sector Viruses"


func _ready() -> void:
	visible = false
	SheetKit.dock_bottom(self)   # bottom sheet: PORT IN and CANCEL are under the thumb
	if cancel_btn:
		cancel_btn.pressed.connect(_on_cancel_pressed)
	if port_in_btn:
		port_in_btn.pressed.connect(_on_port_in_pressed)
	if edit_folder_btn:
		edit_folder_btn.pressed.connect(_on_edit_folder_pressed)
	Global.theme_changed.connect(_apply_theme)
	_apply_theme(Global.theme_id)


func _apply_theme(_theme_id: String = "") -> void:
	var th: Dictionary = Global.get_current_theme()
	var pri: Color = th.get("primary", Color(0.25, 0.8, 1.0))
	var bg: Color = th.get("bg", Color(0.04, 0.07, 0.14))
	if modal_panel:
		var sb := ThemeKit.unwrap(modal_panel.get_theme_stylebox("panel"))
		if sb is StyleBoxFlat:
			var dup := sb.duplicate() as StyleBoxFlat
			dup.bg_color = bg.lerp(Color(0.01, 0.02, 0.05), 0.35)
			dup.border_color = pri
			modal_panel.add_theme_stylebox_override("panel", dup)
	if sector_title_label:
		sector_title_label.add_theme_color_override("font_color", pri)


func open_staging(sector_idx: int, wave_idx: int, sector_name: String, enemies_desc: String = "", threat_level: String = "NORMAL", token_est: int = 40) -> void:
	_is_closing = false
	_apply_theme(Global.theme_id)
	if cancel_btn: cancel_btn.disabled = false
	if port_in_btn: port_in_btn.disabled = false
	if edit_folder_btn: edit_folder_btn.disabled = false
	if _vitals_lbl: _vitals_lbl.visible = false

	target_sector_idx = sector_idx
	target_wave_idx = wave_idx
	target_sector_name = sector_name

	if sector_title_label:
		sector_title_label.text = "READY TO PORT IN // %s" % sector_name.to_upper()   # the header Icon already shows ⚡ (was shown twice)
	if threat_label:
		threat_label.text = "THREAT: %s" % threat_level
		threat_label.modulate = Color(1.0, 0.4, 0.4) if threat_level == "BOSS" else Color(0.3, 1.2, 0.8)
	if enemies_label:
		enemies_label.text = "◈ %s" % (enemies_desc if not enemies_desc.is_empty() else "Standard Sector Viruses")
	if drops_label:
		if token_est <= 0:
			drops_label.text = "◈ BATTLE SIMULATION (NO REWARDS)"
		else:
			drops_label.text = "◈ REWARD: ~%d Tokens + MEMORY SCRAP" % token_est

	_render_deck_preview()

	visible = true
	modulate.a = 0.0
	SoundManager.play_confirm()

	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
		_fade_tween = null
	_fade_tween = create_tween().set_parallel(true)
	_fade_tween.tween_property(self, "modulate:a", 1.0, 0.18)
	if modal_panel:
		var psz := modal_panel.size if modal_panel.size.x > 0.0 and modal_panel.size.y > 0.0 else modal_panel.get_combined_minimum_size()
		modal_panel.pivot_offset = psz * 0.5
		modal_panel.scale = Vector2(0.9, 0.9)
		_fade_tween.tween_property(modal_panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _render_deck_preview() -> void:
	var active_lo: Dictionary = Global.get_active_loadout()
	var lo_name: String = str(active_lo.get("name", "Active Loadout"))
	var full_prompts: Array = Global.get_active_loadout_prompts()
	var hand_preview: Array = full_prompts.slice(0, 5)
	if hand_preview.is_empty():
		hand_preview = ["Cannon", "QuickShot", "Spread", "Sword", "Barrier"]

	if folder_name_label:
		folder_name_label.text = "LOADOUT: %s (%d/%d PROMPTS)" % [Global.shown_loadout_name(lo_name).to_upper(), full_prompts.size(), Global.MAX_LOADOUT_PROMPTS]

	if chips_container:
		for c in chips_container.get_children():
			c.queue_free()

		var tags_found: Array[String] = []
		var norm_names: Array[String] = []

		for chip_entry in hand_preview:
			var chip_id: String = str(chip_entry["name"]) if chip_entry is Dictionary else str(chip_entry)
			var pinfo: Dictionary = PromptData.get_prompt(chip_id)
			var display_name: String = str(pinfo.get("name", chip_id))
			var tag: String = PromptData.tag_of(chip_id)
			if tag == "":
				tag = "Strike"
			norm_names.append(chip_id)
			tags_found.append(tag)

			var badge := CHIP_BADGE_SCENE.instantiate()
			chips_container.add_child(badge)
			badge.call("setup", display_name, tag, PromptData.TAG_COLORS.get(tag, Color(0.3, 0.8, 1.0, 0.7)))

		if combo_label:
			var pa: Dictionary = ProgramAdvanceEngine.check_head_stack(norm_names)
			if not pa.is_empty():
				combo_label.text = "★ SUPER COMBO READY: %s!" % str(pa.get("title", "COMBO"))
				combo_label.modulate = Color(1.0, 0.90, 0.25)
			else:
				var combo_text := ""
				for i in range(tags_found.size() - 1):
					var t1 := tags_found[i]
					var t2 := tags_found[i + 1]
					if t1 == "Boost" and t2 == "Strike":
						combo_text = "⚡ COMBO READY: BOOST > STRIKE (+50% DMG)"
						break
					elif t1 == "Disrupt" and t2 == "Strike":
						combo_text = "⚡ COMBO READY: DISRUPT > STRIKE (+30% DMG + STUN)"
						break
					elif t1 == "Guard" and t2 == "Patch":
						combo_text = "⚡ COMBO READY: GUARD > PATCH (+25 HP)"
						break
				if combo_text != "":
					combo_label.text = combo_text
					combo_label.modulate = Color(0.4, 1.3, 0.8)
				else:
					combo_label.text = "TIP: Your first 3 prompts play first. In battle, tap MY PROMPTS to pick your next 3."
					combo_label.modulate = Color(0.7, 0.8, 0.9)


func close() -> void:
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
		_fade_tween = null
	_fade_tween = create_tween()
	_fade_tween.tween_property(self, "modulate:a", 0.0, 0.15)
	await _fade_tween.finished
	if _is_closing:
		visible = false


func _on_cancel_pressed() -> void:
	if _is_closing:
		return
	_is_closing = true
	if cancel_btn: cancel_btn.disabled = true
	if port_in_btn: port_in_btn.disabled = true
	if edit_folder_btn: edit_folder_btn.disabled = true
	SoundManager.play_confirm()
	close()
	canceled.emit()


func _on_port_in_pressed() -> void:
	if _is_closing:
		return
	_is_closing = true
	if cancel_btn: cancel_btn.disabled = true
	if port_in_btn: port_in_btn.disabled = true
	if edit_folder_btn: edit_folder_btn.disabled = true
	if _low_hp_redirect:
		SoundManager.play_confirm()
		close()
		go_to_desk_requested.emit()
		return
	SoundManager.play_advance()
	close()
	port_in_confirmed.emit(target_sector_idx, target_wave_idx, target_sector_name)


func _on_edit_folder_pressed() -> void:
	if _is_closing:
		return
	_is_closing = true
	if cancel_btn: cancel_btn.disabled = true
	if port_in_btn: port_in_btn.disabled = true
	if edit_folder_btn: edit_folder_btn.disabled = true
	SoundManager.play_confirm()
	close()
	edit_folder_requested.emit()
