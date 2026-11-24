extends Control
class_name VictoryBanner

signal continue_pressed
signal return_to_pet_pressed

@onready var backdrop: ColorRect = get_node_or_null("Backdrop")
@onready var panel_container: PanelContainer = get_node_or_null("CenterContainer/PanelContainer")
@onready var title_label: Label = get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/TitleLabel")
@onready var subtitle_label: Label = get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/SubtitleLabel")
@onready var tokens_label: Label = get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/RewardsVBox/TokensLabel")
@onready var exp_label: Label = get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/RewardsVBox/ExpLabel")
@onready var level_up_label: Label = get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/RewardsVBox/LevelUpLabel")
@onready var chip_label: Label = get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/RewardsVBox/ChipLabel")
@onready var action_button: Button = get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/ActionButton")
@onready var exit_button: Button = get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/ExitButton")
@onready var rank_hbox: HBoxContainer = get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/RankHBox")
@onready var rank_badge: Label = get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/RankHBox/RankBadge")
@onready var stats_label: Label = get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/StatsLabel")

var is_defeat_mode: bool = false
var pulse_tween: Tween = null
var _fade_tween: Tween = null
var _is_closing: bool = false

func _ready() -> void:
	visible = false
	SheetKit.dock_bottom(self)   # bottom sheet: the main button is under the thumb
	if action_button:
		action_button.custom_minimum_size.y = maxf(action_button.custom_minimum_size.y, 60.0)   # the main button is the biggest
		action_button.pressed.connect(_on_action_pressed)
	if exit_button:
		exit_button.pressed.connect(_on_exit_pressed)

func show_victory(wave_index: int, total_waves: int, tokens_earned: int, chip_drop: String, is_final: bool = false, buster_rank: String = "S", stats: Dictionary = {}) -> void:
	is_defeat_mode = false
	_is_closing = false
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
		_fade_tween = null
	if action_button:
		action_button.disabled = false
	if exit_button:
		exit_button.disabled = false
	visible = true
	modulate.a = 0.0

	if pulse_tween:
		pulse_tween.kill()

	# Cyber victory panel frame styling
	_style_banner_panel(false, buster_rank == "S")

	var encounter_name := str(stats.get("name", ""))
	var is_tut := bool(stats.get("is_tutorial", false))

	if title_label:
		if is_final:
			title_label.text = "⚡ BOSS ROUTED: SECTOR SECURED! ⚡"
			title_label.modulate = Color(1.5, 1.3, 0.4)
		elif is_tut:
			title_label.text = "🏆 CALIBRATION COMPLETE!"
			title_label.modulate = Color(0.3, 1.2, 1.4)
		else:
			title_label.text = "🏆 ENCOUNTER CLEARED!"
			title_label.modulate = Color(0.3, 1.2, 1.4)

	if subtitle_label:
		if is_final:
			subtitle_label.text = "%s Neutralized!" % (encounter_name if encounter_name != "" else "Sector Boss")
		elif is_tut:
			subtitle_label.text = "First Boot Trojan Eradicated"
		elif encounter_name != "":
			subtitle_label.text = "%s Secured" % encounter_name
		else:
			subtitle_label.text = "Sector Wave %d of %d Secured" % [wave_index + 1, total_waves]

	if rank_hbox:
		rank_hbox.visible = true
	if rank_badge:
		rank_badge.text = "RANK %s" % buster_rank
		match buster_rank:
			"S":
				rank_badge.modulate = Color(1.8, 1.5, 0.2)
				# Golden breathing pulse for S-Rank!
				_center_pivot(rank_badge)
				pulse_tween = create_tween().set_loops()
				pulse_tween.tween_property(rank_badge, "scale", Vector2(1.15, 1.15), 0.4).set_trans(Tween.TRANS_SINE)
				pulse_tween.tween_property(rank_badge, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_SINE)
			"9":
				rank_badge.modulate = Color(0.3, 1.3, 1.5)
			"7":
				rank_badge.modulate = Color(0.3, 1.2, 0.6)
			"5":
				rank_badge.modulate = Color(1.3, 0.85, 0.3)
			_:
				rank_badge.modulate = Color(0.7, 0.75, 0.8)

	if stats_label:
		stats_label.visible = true
		var t = stats.get("time", 10.0)
		var d = stats.get("damage", 0)
		var m = stats.get("moves", 0)
		var p = int(stats.get("parries", 0))
		var c = int(stats.get("counters", 0))
		var dmg_str = "0 (FLAWLESS!)" if d == 0 else ("%d" % d)
		stats_label.text = "⏱️ TIME: %.1fs  |  💔 DMG: %s  |  👟 MOVES: %d" % [t, dmg_str, m]
		if p > 0 or c > 0:
			stats_label.text += "  |  🛡️ %d  |  💥 %d" % [p, c]

	var earned_exp: int = 0
	var rank_mult: float = 1.0
	var lvl_res: Dictionary = {}
	if stats.has("lvl_res"):
		earned_exp = int(stats.get("exp", 0))
		rank_mult = float(stats.get("rank_mult", 1.0))
		lvl_res = stats.get("lvl_res", {})
	else:
		# Legacy caller fallback when arena did not award EXP itself
		var base_exp = 35 + wave_index * 25
		if is_final or wave_index >= 4:
			base_exp = 200
		match buster_rank:
			"S": rank_mult = 2.0
			"9": rank_mult = 1.5
			"7": rank_mult = 1.2
			"5": rank_mult = 1.0
			"2": rank_mult = 0.8
		earned_exp = int(base_exp * rank_mult)
		lvl_res = Global.add_exp(earned_exp)

	if tokens_label:
		if tokens_earned <= 0 and earned_exp <= 0:
			tokens_label.text = "🧪 SANDBOX COMPLETE"
		else:
			tokens_label.text = "🪙 REWARD: +%d Tokens" % tokens_earned

	if exp_label:
		exp_label.visible = earned_exp > 0
		if earned_exp > 0:
			exp_label.text = "⭐ EXP: +%d (RANK %s x%.1f)" % [earned_exp, buster_rank, rank_mult]

	if level_up_label:
		if lvl_res.get("leveled_up", false):
			level_up_label.visible = true
			var op_disp := Global.operator_name.to_upper()
			var ag_disp := (Global.agent_name if Global.agent_name != "" else Global.persona_name).to_upper()
			level_up_label.text = "🎉 LEVEL UP! %s & %s LV. %d! (+%d HP)" % [op_disp, ag_disp, lvl_res["new_level"], lvl_res["hp_gained"]]
		else:
			level_up_label.visible = false

	if chip_label:
		chip_label.text = "💾 DATA DROP: [%s]" % chip_drop
		chip_label.visible = not chip_drop.is_empty()

	if action_button:
		if is_tut:
			action_button.text = "CONTINUE TO PET SHELL ➔"
		else:
			action_button.text = "BATTLE AGAIN ➔"
		_style_action_button(action_button, Color(0.25, 0.85, 1.0))

	if exit_button:
		exit_button.visible = true
		_style_secondary_button(exit_button)

	_fade_tween = create_tween().set_parallel(true)
	_fade_tween.tween_property(self, "modulate:a", 1.0, 0.25)
	if panel_container:
		_center_pivot(panel_container)
		panel_container.scale = Vector2(0.9, 0.9)
		_fade_tween.tween_property(panel_container, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func show_defeat() -> void:
	is_defeat_mode = true
	_is_closing = false
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
		_fade_tween = null
	if action_button:
		action_button.disabled = false
	if exit_button:
		exit_button.disabled = false
	visible = true
	modulate.a = 0.0
	SoundManager.play_hit()

	if pulse_tween:
		pulse_tween.kill()

	# Red alert panel frame
	_style_banner_panel(true, false)

	if title_label:
		title_label.text = "⚠️ EMERGENCY PORT-OUT ⚠️"
		title_label.modulate = Color(1.8, 0.3, 0.3)
	if subtitle_label:
		subtitle_label.text = "PET HP Reached 0 - Auto Eject Initiated"
	if rank_hbox:
		rank_hbox.visible = false
	if stats_label:
		stats_label.visible = false
	if tokens_label:
		tokens_label.text = "Core memory intact. No tokens lost."
	if exp_label:
		exp_label.visible = false
	if level_up_label:
		level_up_label.visible = false
	if chip_label:
		chip_label.visible = false

	if action_button:
		action_button.text = "REPAIR & RETRY SECTOR ➔"
		_style_action_button(action_button, Color(1.5, 0.35, 0.4))
	if exit_button:
		exit_button.visible = true
		_style_secondary_button(exit_button)

	_fade_tween = create_tween().set_parallel(true)
	_fade_tween.tween_property(self, "modulate:a", 1.0, 0.25)
	if panel_container:
		_center_pivot(panel_container)
		panel_container.scale = Vector2(0.9, 0.9)
		_fade_tween.tween_property(panel_container, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _center_pivot(ctrl: Control) -> void:
	if not ctrl:
		return
	var sz := ctrl.size if ctrl.size.x > 0.0 and ctrl.size.y > 0.0 else ctrl.get_combined_minimum_size()
	ctrl.pivot_offset = sz * 0.5

func _style_banner_panel(is_defeat: bool, is_s_rank: bool) -> void:
	if not panel_container:
		return
	var sb = StyleBoxFlat.new()
	sb.set_corner_radius_all(10)
	sb.border_width_left = 3
	sb.border_width_top = 3
	sb.border_width_right = 3
	sb.border_width_bottom = 3

	if is_defeat:
		sb.bg_color = Color(0.12, 0.03, 0.05, 0.98)
		sb.border_color = Color(1.8, 0.25, 0.35)
		sb.shadow_color = Color(1.0, 0.1, 0.2, 0.4)
		sb.shadow_size = 12
	elif is_s_rank:
		sb.bg_color = Color(0.08, 0.09, 0.14, 0.98)
		sb.border_color = Color(1.8, 1.5, 0.3)
		sb.shadow_color = Color(1.0, 0.8, 0.1, 0.4)
		sb.shadow_size = 14
	else:
		sb.bg_color = Color(0.05, 0.08, 0.14, 0.98)
		sb.border_color = Color(0.2, 0.8, 1.0)
		sb.shadow_color = Color(0.1, 0.5, 0.9, 0.3)
		sb.shadow_size = 10
	panel_container.add_theme_stylebox_override("panel", sb)

func _style_action_button(btn: Button, accent: Color) -> void:
	var sb = StyleBoxFlat.new()
	sb.bg_color = accent.lerp(Color.BLACK, 0.6)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = accent
	sb.set_corner_radius_all(6)
	btn.add_theme_stylebox_override("normal", sb)

	var hsb = StyleBoxFlat.new()
	hsb.bg_color = accent.lerp(Color.BLACK, 0.3)
	hsb.border_width_left = 2
	hsb.border_width_top = 2
	hsb.border_width_right = 2
	hsb.border_width_bottom = 2
	hsb.border_color = Color.WHITE
	hsb.set_corner_radius_all(6)
	btn.add_theme_stylebox_override("hover", hsb)
	btn.add_theme_stylebox_override("pressed", hsb)
	btn.add_theme_color_override("font_color", Color.WHITE)

func _style_secondary_button(btn: Button) -> void:
	# Quiet button: no fill, thin border, dim text. The main button above it is the loud one.
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = Color(0.4, 0.5, 0.6, 0.55)
	sb.set_corner_radius_all(6)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_color_override("font_color", Color(0.62, 0.68, 0.75))

func hide_banner() -> void:
	if pulse_tween:
		pulse_tween.kill()
		pulse_tween = null
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
		_fade_tween = null
	if action_button:
		action_button.disabled = true
	if exit_button:
		exit_button.disabled = true
	visible = false

func _on_action_pressed() -> void:
	if _is_closing:
		return
	_is_closing = true
	hide_banner()
	continue_pressed.emit()

func _on_exit_pressed() -> void:
	if _is_closing:
		return
	_is_closing = true
	hide_banner()
	return_to_pet_pressed.emit()
