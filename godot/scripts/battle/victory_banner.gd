extends Control
class_name VictoryBanner

signal continue_pressed
signal return_to_pet_pressed

@onready var backdrop: ColorRect = %Backdrop
@onready var panel_container: PanelContainer = %PanelContainer
@onready var title_label: Label = %TitleLabel
@onready var subtitle_label: Label = %SubtitleLabel
@onready var tokens_label: Label = %TokensLabel
@onready var exp_label: Label = %ExpLabel
@onready var level_up_label: Label = %LevelUpLabel
@onready var chip_label: Label = %ChipLabel
@onready var action_button: Button = %ActionButton
@onready var exit_button: Button = %ExitButton
@onready var rank_hbox: HBoxContainer = %RankHBox
@onready var rank_badge: Label = %RankBadge
@onready var stats_label: Label = %StatsLabel
@onready var _next_steps_label: Label = %NextStepsLabel
@onready var _celeb_model: CharacterModel = %VictoryCelebModel

var is_defeat_mode: bool = false
var pulse_tween: Tween = null
var _fade_tween: Tween = null
var _is_closing: bool = false

func _setup_victory_celebration(show_celeb: bool) -> void:
	if _celeb_model == null:
		return
	if show_celeb:
		_celeb_model.set_character("active")
		_celeb_model.play_celebrate(true)
		_celeb_model.visible = true
	else:
		_celeb_model.visible = false

func _ready() -> void:
	visible = false
	SheetKit.dock_bottom(self)   # bottom sheet: the main button is under the thumb
	if action_button:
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
	_setup_victory_celebration(true)

	var encounter_name := str(stats.get("name", ""))
	var is_tut := bool(stats.get("is_tutorial", false))

	if title_label:
		title_label.remove_theme_color_override("font_color")
		if is_final:
			title_label.text = "⚡ BOSS ROUTED: SECTOR SECURED! ⚡"
			title_label.modulate = Color(1.5, 1.3, 0.4)
		elif is_tut:
			title_label.text = "★ CALIBRATION COMPLETE!"
			title_label.modulate = Color(0.3, 1.2, 1.4)
		else:
			title_label.text = "★ ENCOUNTER CLEARED!"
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
		var sty = int(stats.get("style_events", 0))
		var dmg_str = "0 (FLAWLESS!)" if d == 0 else ("%d" % d)
		stats_label.text = "▸ TIME: %.1fs  |  ✕ DMG: %s  |  ▸ MOVES: %d" % [t, dmg_str, m]
		if p > 0 or c > 0 or sty > 0:
			stats_label.text += "  |  ◇ %d  |  ▲ %d  |  🔥 %d" % [p, c, sty]
		var medals: Array[String] = []
		if t <= (60.0 if is_final else 25.0):
			medals.append("⚡SPEED")
		if d == 0:
			medals.append("🛡UNTOUCHED")
		if p > 0:
			medals.append("✦PARRY")
		if sty > 0:
			medals.append("🔥STYLE×%d" % sty)
		if not medals.is_empty():
			stats_label.text += "\n" + " · ".join(medals)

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
			tokens_label.text = "◈ PRACTICE: NO REWARDS"   # sandbox, or a replay that already paid
		else:
			tokens_label.text = "◈ REWARD: +%d Tokens" % tokens_earned

	if exp_label:
		exp_label.visible = earned_exp > 0
		if earned_exp > 0:
			exp_label.text = "★ EXP: +%d (RANK %s x%.1f)" % [earned_exp, buster_rank, rank_mult]

	if level_up_label:
		if lvl_res.get("leveled_up", false):
			level_up_label.visible = true
			var op_disp := Global.shown_operator_name().to_upper()
			var ag_disp := Global.shown_agent_name().to_upper()
			level_up_label.text = "✦ LEVEL UP! %s & %s LV. %d! (+%d HP)" % [op_disp, ag_disp, lvl_res["new_level"], lvl_res["hp_gained"]]
		else:
			level_up_label.visible = false

	var scrap_title := str(stats.get("unlocked_scrap_title", ""))
	var unlocked_ch := int(stats.get("unlocked_chapter", 0))
	if chip_label:
		var drop_lines: Array[String] = []
		if bool(stats.get("keepsake_active", false)):
			drop_lines.append("★ KEEPSAKE BONUS: 2× TOKENS!")
		if not chip_drop.is_empty():
			drop_lines.append("≡ DATA DROP: [%s]" % chip_drop)
		var mat_drops_var: Variant = stats.get("materials", {})
		if mat_drops_var is Dictionary and not (mat_drops_var as Dictionary).is_empty():
			var mp: Array[String] = []
			for mk in (mat_drops_var as Dictionary).keys():
				mp.append("+%d %s" % [int(mat_drops_var[mk]), PromptUpgradeService.get_material_name(str(mk))])
			drop_lines.append("◈ MATERIALS: %s" % ", ".join(mp))
		var b_loot: String = str(stats.get("bonus_loot_label", ""))
		if b_loot != "":
			drop_lines.append("★ BONUS LOOT: %s" % b_loot)
		if not scrap_title.is_empty():
			drop_lines.append("≡ SCRAP DECODED: %s (+15 Tk)" % scrap_title)
		if unlocked_ch > 0:
			drop_lines.append("≡ STORY CHAPTER %d UNLOCKED!" % unlocked_ch)
		var fc_lbl := str(stats.get("first_clear_label", ""))
		if not fc_lbl.is_empty():
			drop_lines.append("★ FIRST-CLEAR BOUNTY: %s" % fc_lbl)
		var s_bounty := int(stats.get("s_rank_bounty", 0))
		if s_bounty > 0:
			drop_lines.append("◆ S-RANK MASTERY BOUNTY: +%d Tk!" % s_bounty)
		var stake_cost := int(stats.get("stake_cost", 0))
		var stake_ret := int(stats.get("stake_returned", 0))
		if stake_cost > 0:
			if stake_ret >= stake_cost:
				drop_lines.append("⊕ PET HP STAKE: FULL RETURN (+%d HP) • PET HP %d/%d" % [stake_ret, Global.pet_hp, Global.max_hp])
			else:
				drop_lines.append("⊕ PET HP STAKE: +%d / %d RETURNED • PET HP %d/%d" % [stake_ret, stake_cost, Global.pet_hp, Global.max_hp])
		chip_label.text = "\n".join(drop_lines)
		chip_label.visible = not drop_lines.is_empty()

	var is_story_adv := bool(stats.get("is_story_advance", false))
	var is_net_ret := bool(stats.get("is_net_return", false))
	if action_button:
		if is_tut:
			action_button.text = "CONTINUE TO PET DESK ➔"
		elif unlocked_ch > 0:
			action_button.text = ("≡ PLAY CHAPTER %d ➔" % unlocked_ch) if StoryManager.is_chapter_released(unlocked_ch) else ("★ CHAPTER %d COMPLETE ➔" % (unlocked_ch - 1))
		elif is_story_adv:
			action_button.text = "CONTINUE STORY ➔"
		elif is_net_ret:
			action_button.text = "RETURN TO NET ➔"
		else:
			action_button.text = "BATTLE AGAIN ➔"
		_style_action_button(action_button, Color(0.25, 0.85, 1.0))

	if exit_button:
		# After the tutorial or a Net encounter win, keep only the main return button.
		exit_button.visible = not is_tut and not is_net_ret

	_show_next_steps(is_tut)

	_fade_tween = create_tween().set_parallel(true)
	_fade_tween.tween_property(self, "modulate:a", 1.0, 0.25)
	if panel_container:
		_center_pivot(panel_container)
		panel_container.scale = Vector2(0.9, 0.9)
		_fade_tween.tween_property(panel_container, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# Celebration: bigger for the tutorial, boss wins and S rank
	_celebrate(is_final or is_tut or buster_rank == "S", lvl_res.get("leveled_up", false))

# ---------- Celebration (confetti, side bursts, flash, title pop) ----------
var _fx_nodes: Array = []
var _rain: CPUParticles2D = null

func _stop_rain() -> void:
	if _rain != null and is_instance_valid(_rain):
		_rain.emitting = false

func _clear_fx() -> void:
	_rain = null
	for n in _fx_nodes:
		if is_instance_valid(n):
			n.queue_free()
	_fx_nodes.clear()

func _make_confetti(pos: Vector2, amount: int, one_shot: bool) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = pos
	p.amount = amount
	p.one_shot = one_shot
	p.local_coords = false
	p.z_index = 20
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8, 1.0])
	g.colors = PackedColorArray([
		Color(0.2, 0.9, 1.0), Color(1.0, 0.85, 0.2), Color(1.0, 0.35, 0.7),
		Color(0.5, 1.0, 0.5), Color(1.0, 1.0, 1.0), Color(0.6, 0.5, 1.0)])
	p.color_initial_ramp = g
	p.scale_amount_min = 5.0
	p.scale_amount_max = 11.0
	p.angular_velocity_min = -360.0
	p.angular_velocity_max = 360.0
	p.angle_min = 0.0
	p.angle_max = 360.0
	add_child(p)
	_fx_nodes.append(p)
	return p

func _celebrate(strong: bool, leveled_up: bool) -> void:
	_clear_fx()
	var vs := get_viewport_rect().size
	var w := vs.x
	var h := vs.y

	# 1. Confetti rain from the top edge
	var rain := _make_confetti(Vector2(w * 0.5, -24.0), 140 if strong else 70, false)
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.emission_rect_extents = Vector2(w * 0.5, 4.0)
	rain.direction = Vector2(0, 1)
	rain.spread = 22.0
	rain.gravity = Vector2(0, 260)
	rain.initial_velocity_min = 140.0
	rain.initial_velocity_max = 320.0
	rain.lifetime = 4.5
	rain.emitting = true
	# stop the rain after a few seconds so it does not run forever
	_rain = rain
	get_tree().create_timer(3.5 if strong else 2.2).timeout.connect(_stop_rain)

	# 2. Two confetti cannons from the bottom corners
	for side in [-1.0, 1.0]:
		var bx: float = 40.0 if side < 0.0 else w - 40.0
		var burst := _make_confetti(Vector2(bx, h * 0.78), 60 if strong else 30, true)
		burst.direction = Vector2(-side * 0.55, -1.0).normalized()
		burst.spread = 28.0
		burst.gravity = Vector2(0, 900)
		burst.initial_velocity_min = 520.0
		burst.initial_velocity_max = 900.0
		burst.lifetime = 2.6
		burst.explosiveness = 0.95
		burst.emitting = true

	# 3. Quick white flash
	var flash := ColorRect.new()
	flash.color = Color(1, 1, 1, 0.55 if strong else 0.3)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.z_index = 19
	add_child(flash)
	_fx_nodes.append(flash)
	var ft := create_tween()
	ft.tween_property(flash, "color:a", 0.0, 0.45)

	# 4. Title pop (and rank badge pop)
	if title_label:
		_center_pivot(title_label)
		title_label.scale = Vector2(0.4, 0.4)
		var tt := create_tween()
		tt.tween_property(title_label, "scale", Vector2(1.18, 1.18), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tt.tween_property(title_label, "scale", Vector2.ONE, 0.18)
	if leveled_up and level_up_label:
		_center_pivot(level_up_label)
		level_up_label.scale = Vector2(0.6, 0.6)
		var lt := create_tween()
		lt.tween_interval(0.35)
		lt.tween_property(level_up_label, "scale", Vector2(1.15, 1.15), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		lt.tween_property(level_up_label, "scale", Vector2.ONE, 0.15)

	# 5. Cleanup the particle nodes after they finish
	get_tree().create_timer(6.0).timeout.connect(_clear_fx)

func show_defeat(stake_lost: int = 0) -> void:
	is_defeat_mode = true
	_is_closing = false
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
		_fade_tween = null
	if action_button:
		action_button.disabled = false
	if exit_button:
		exit_button.disabled = false
	_clear_fx()
	visible = true
	modulate.a = 0.0
	SoundManager.play_hit()

	if pulse_tween:
		pulse_tween.kill()

	# Red alert panel frame
	_style_banner_panel(true, false)
	_setup_victory_celebration(false)

	if title_label:
		title_label.text = "▲ EMERGENCY PORT-OUT ▲"
		title_label.modulate = Color.WHITE
		title_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45))   # bright enough to read on the dark red sheet
	if subtitle_label:
		subtitle_label.text = "Battle HP Reached 0 — Emergency Port-Out"
	if rank_hbox:
		rank_hbox.visible = false
	if stats_label:
		stats_label.visible = true
		stats_label.text = "TIP: tap PARRY when the ring turns green, and keep your CAST ready."
	if tokens_label:
		if stake_lost > 0:
			tokens_label.text = "✕ PET HP STAKE LOST: -%d HP  (PET HP: %d/%d)" % [stake_lost, Global.pet_hp, Global.max_hp]
		else:
			tokens_label.text = "Core memory intact. No tokens or PET HP lost."
	if exp_label:
		exp_label.visible = false
	if level_up_label:
		level_up_label.visible = false
	if chip_label:
		chip_label.visible = false
	_show_next_steps(false)

	if action_button:
		if stake_lost > 0 and not Global.can_afford_port_in():
			action_button.text = "⊕ GO TO DESK — FEED SNACK ➔"
			_style_action_button(action_button, Color(1.0, 0.72, 0.25))
		else:
			action_button.text = "REPAIR & RETRY SECTOR ➔"
			_style_action_button(action_button, Color(1.5, 0.35, 0.4))
	if exit_button:
		exit_button.visible = true

	_fade_tween = create_tween().set_parallel(true)
	_fade_tween.tween_property(self, "modulate:a", 1.0, 0.25)
	if panel_container:
		_center_pivot(panel_container)
		panel_container.scale = Vector2(0.9, 0.9)
		_fade_tween.tween_property(panel_container, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Short guide after the first (tutorial) win, so a new player knows where to go next.
func _show_next_steps(show_it: bool) -> void:
	if _next_steps_label:
		_next_steps_label.visible = show_it

func _center_pivot(ctrl: Control) -> void:
	if not ctrl:
		return
	var sz := ctrl.size if ctrl.size.x > 0.0 and ctrl.size.y > 0.0 else ctrl.get_combined_minimum_size()
	ctrl.pivot_offset = sz * 0.5

func _style_banner_panel(is_defeat: bool, is_s_rank: bool) -> void:
	if not panel_container:
		return
	var sb := ThemeKit.unwrap(panel_container.get_theme_stylebox("panel")) as StyleBoxFlat
	if not sb:
		return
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

func _style_action_button(btn: Button, accent: Color) -> void:
	var sb := ThemeKit.unwrap(btn.get_theme_stylebox("normal")) as StyleBoxFlat
	if sb:
		sb.bg_color = accent.lerp(Color.BLACK, 0.6)
		sb.border_color = accent
	var hsb := ThemeKit.unwrap(btn.get_theme_stylebox("hover")) as StyleBoxFlat
	if hsb:
		hsb.bg_color = accent.lerp(Color.BLACK, 0.3)

func hide_banner() -> void:
	_clear_fx()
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
