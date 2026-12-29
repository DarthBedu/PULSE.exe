extends Control
class_name PixelPopArcadeModal

## Interactive timing-ring Capsule Drop minigame for PixelPop Chip Arcade.
## Features daily free pull, win-streak Fever Mode, escalating payouts, and milestone rewards.

signal closed

const FONT_MONO: Font = preload("res://assets/fonts/JetBrainsMono-Bold.ttf")
const FONT_BODY: Font = preload("res://assets/fonts/Barlow-Medium.ttf")

const PLAY_COST: int = 40
const COMMON_POOL: Array[String] = ["Cannon", "Spread", "Heal"]
const RARE_POOL: Array[String] = ["Sword", "Spread", "Heal", "Barrier"]
const JACKPOT_POOL: Array[String] = ["Breaker", "Priority", "Lullaby", "Dawn", "Recall"]

var _panel: PanelContainer = null
var _panel_sb: StyleBoxFlat = null
var _tokens_lbl: Label = null
var _stats_lbl: Label = null
var _fever_lbl: Label = null
var _milestone_lbl: Label = null
var _status_lbl: Label = null
var _track_bg: Control = null
var _needle: ColorRect = null
var _stop_flash: ColorRect = null
var _action_btn: Button = null
var _close_btn: Button = null

var _spinning: bool = false
var _cursor: float = 0.0
var _dir: float = 1.0
var _speed: float = 1.65

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()

func _get_stats() -> Dictionary:
	var raw: Variant = Global.p2.get("pixelpop_stats", null)
	if raw is Dictionary:
		return raw as Dictionary
	var init: Dictionary = {
		"streak": 0,
		"best_streak": 0,
		"pulls": 0,
		"jackpots": 0,
		"claimed_milestones": [],
	}
	Global.p2["pixelpop_stats"] = init
	return init

func _is_free_pull_available() -> bool:
	return str(Global.p2.get("pixelpop_free_day", "")) != Global.today_key()

func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.015, 0.02, 0.045, 0.80)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	_panel = PanelContainer.new()
	_panel.set_meta("modal_opaque", true)
	_panel.set_meta("tk_skip", true)
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = Vector2(436.0, 470.0)
	_panel.offset_left = -218.0
	_panel.offset_top = -235.0
	_panel.offset_right = 218.0
	_panel.offset_bottom = 235.0
	_panel_sb = StyleBoxFlat.new()
	_panel_sb.bg_color = Color(0.08, 0.088, 0.135, 0.98)
	_panel_sb.border_color = Color(0.90, 0.42, 0.56, 0.95)
	_panel_sb.set_border_width_all(2)
	_panel_sb.set_corner_radius_all(12)
	_panel_sb.content_margin_left = 16
	_panel_sb.content_margin_right = 16
	_panel_sb.content_margin_top = 14
	_panel_sb.content_margin_bottom = 14
	_panel.add_theme_stylebox_override("panel", _panel_sb)
	add_child(_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_panel.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	var title := Label.new()
	title.text = "PIXELPOP CAPSULE DROP"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", FONT_MONO)
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.42))
	hdr.add_child(title)

	_tokens_lbl = Label.new()
	_tokens_lbl.add_theme_font_override("font", FONT_MONO)
	_tokens_lbl.add_theme_font_size_override("font_size", 14)
	_tokens_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.40))
	hdr.add_child(_tokens_lbl)

	# Stats & Fever Row
	var stats_row := HBoxContainer.new()
	stats_row.add_theme_constant_override("separation", 8)
	vb.add_child(stats_row)

	_stats_lbl = Label.new()
	_stats_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stats_lbl.add_theme_font_override("font", FONT_MONO)
	_stats_lbl.add_theme_font_size_override("font_size", 11)
	_stats_lbl.add_theme_color_override("font_color", Color(0.78, 0.82, 0.92))
	stats_row.add_child(_stats_lbl)

	_fever_lbl = Label.new()
	_fever_lbl.add_theme_font_override("font", FONT_MONO)
	_fever_lbl.add_theme_font_size_override("font_size", 11)
	_fever_lbl.add_theme_color_override("font_color", Color("#FFD078"))
	_fever_lbl.visible = false
	stats_row.add_child(_fever_lbl)

	var sub := Label.new()
	sub.text = "Land RARE or ★ MAX to build a Streak! Streak ×3 triggers FEVER MODE."
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_override("font", FONT_BODY)
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", Color(0.84, 0.89, 0.96))
	vb.add_child(sub)

	# Timing meter track
	_track_bg = Control.new()
	_track_bg.custom_minimum_size = Vector2(360.0, 48.0)
	vb.add_child(_track_bg)

	var base_bar := ColorRect.new()
	base_bar.color = Color(0.16, 0.38, 0.48, 0.96)
	base_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_track_bg.add_child(base_bar)

	var rare_band := ColorRect.new()
	rare_band.color = Color(0.85, 0.58, 0.20, 0.96)
	rare_band.anchor_left = 0.28
	rare_band.anchor_right = 0.72
	rare_band.anchor_top = 0.0
	rare_band.anchor_bottom = 1.0
	_track_bg.add_child(rare_band)

	var jack_band := ColorRect.new()
	jack_band.color = Color(1.0, 0.86, 0.36, 1.0)
	jack_band.anchor_left = 0.41
	jack_band.anchor_right = 0.59
	jack_band.anchor_top = 0.0
	jack_band.anchor_bottom = 1.0
	_track_bg.add_child(jack_band)

	var band_specs: Array = [
		[0.0, 0.28, "STD", Color(0.95, 0.97, 1.0)],
		[0.28, 0.41, "RARE", Color(0.08, 0.09, 0.14)],
		[0.41, 0.59, "★ MAX", Color(0.08, 0.09, 0.14)],
		[0.59, 0.72, "RARE", Color(0.08, 0.09, 0.14)],
		[0.72, 1.0, "STD", Color(0.95, 0.97, 1.0)],
	]
	for bs in band_specs:
		var blbl := Label.new()
		blbl.text = str(bs[2])
		blbl.anchor_left = float(bs[0])
		blbl.anchor_right = float(bs[1])
		blbl.anchor_top = 0.0
		blbl.anchor_bottom = 1.0
		blbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		blbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		blbl.add_theme_font_override("font", FONT_MONO)
		blbl.add_theme_font_size_override("font_size", 13)
		blbl.add_theme_color_override("font_color", bs[3])
		_track_bg.add_child(blbl)

	_stop_flash = ColorRect.new()
	_stop_flash.color = Color(1.0, 1.0, 1.0, 0.0)
	_stop_flash.size = Vector2(10.0, 52.0)
	_stop_flash.position = Vector2(0.0, -2.0)
	_track_bg.add_child(_stop_flash)

	_needle = ColorRect.new()
	_needle.color = Color(1.0, 1.0, 1.0, 0.98)
	_needle.size = Vector2(6.0, 52.0)
	_needle.position = Vector2(0.0, -2.0)
	_track_bg.add_child(_needle)

	_status_lbl = Label.new()
	_status_lbl.text = "Ready!"
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_lbl.custom_minimum_size = Vector2(0.0, 44.0)
	_status_lbl.add_theme_font_override("font", FONT_BODY)
	_status_lbl.add_theme_font_size_override("font_size", 14)
	_status_lbl.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
	vb.add_child(_status_lbl)

	# Milestone Progress Strip
	var ms_panel := PanelContainer.new()
	var ms_sb := StyleBoxFlat.new()
	ms_sb.bg_color = Color(0.11, 0.12, 0.17, 0.95)
	ms_sb.border_color = Color("#3D3B56")
	ms_sb.set_border_width_all(1)
	ms_sb.set_corner_radius_all(6)
	ms_sb.content_margin_left = 10.0
	ms_sb.content_margin_right = 10.0
	ms_sb.content_margin_top = 6.0
	ms_sb.content_margin_bottom = 6.0
	ms_panel.add_theme_stylebox_override("panel", ms_sb)
	vb.add_child(ms_panel)

	_milestone_lbl = Label.new()
	_milestone_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_milestone_lbl.add_theme_font_override("font", FONT_MONO)
	_milestone_lbl.add_theme_font_size_override("font_size", 11)
	_milestone_lbl.add_theme_color_override("font_color", Color("#7CE0DB"))
	ms_panel.add_child(_milestone_lbl)

	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 10)
	vb.add_child(btns)

	_action_btn = Button.new()
	_action_btn.text = "PLAY (%d Tk)" % PLAY_COST
	_action_btn.custom_minimum_size = Vector2(0.0, 52.0)
	_action_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_action_btn.focus_mode = Control.FOCUS_NONE
	_action_btn.add_theme_font_override("font", FONT_MONO)
	_action_btn.add_theme_font_size_override("font_size", 14)
	_action_btn.pressed.connect(_on_action_pressed)
	btns.add_child(_action_btn)

	_close_btn = Button.new()
	_close_btn.text = "✕ CLOSE"
	_close_btn.custom_minimum_size = Vector2(102.0, 52.0)
	_close_btn.focus_mode = Control.FOCUS_NONE
	_close_btn.add_theme_font_override("font", FONT_MONO)
	_close_btn.add_theme_font_size_override("font_size", 14)
	_close_btn.pressed.connect(close_modal)
	btns.add_child(_close_btn)

func open_modal() -> void:
	_spinning = false
	_cursor = 0.08
	_dir = 1.0
	_refresh_header_and_stats()
	_status_lbl.text = "Daily Free Pull ready! Tap FREE DAILY PULL to start!" if _is_free_pull_available() else ("Insert %d Tokens to start the capsule sweep!" % PLAY_COST)
	_action_btn.text = "FREE DAILY PULL!" if _is_free_pull_available() else ("PLAY (%d Tk)" % PLAY_COST)
	if _panel_sb:
		_panel_sb.border_color = Color(0.90, 0.42, 0.56, 0.95)
	visible = true
	UIManager.push_overlay(&"pixelpop_arcade", self, close_modal)

func close_modal() -> void:
	_spinning = false
	visible = false
	closed.emit()

func _refresh_header_and_stats() -> void:
	if _tokens_lbl:
		_tokens_lbl.text = "%d Tk" % Global.tokens
	var st: Dictionary = _get_stats()
	var streak: int = int(st.get("streak", 0))
	var best: int = int(st.get("best_streak", 0))
	var pulls: int = int(st.get("pulls", 0))
	if _stats_lbl:
		_stats_lbl.text = "STREAK ×%d  •  BEST ×%d  •  PULLS %d" % [streak, best, pulls]
	if _fever_lbl:
		if streak >= 5:
			_fever_lbl.text = "⚡ HYPER POP"
			_fever_lbl.add_theme_color_override("font_color", Color("#7CE0DB"))
			_fever_lbl.visible = true
		elif streak >= 3:
			_fever_lbl.text = "▲ FEVER MODE"
			_fever_lbl.add_theme_color_override("font_color", Color("#FFD078"))
			_fever_lbl.visible = true
		else:
			_fever_lbl.visible = false
	_refresh_milestone_lbl(st)

func _refresh_milestone_lbl(st: Dictionary) -> void:
	if _milestone_lbl == null:
		return
	var claimed: Array = st.get("claimed_milestones", []) if st.get("claimed_milestones") is Array else []
	if not claimed.has("streak_3"):
		_milestone_lbl.text = "NEXT MILESTONE: STREAK ×3 (%d/3) → +1 Breaker & +60 Tk" % mini(int(st.get("best_streak", 0)), 3)
	elif not claimed.has("pulls_5"):
		_milestone_lbl.text = "NEXT MILESTONE: 5 PULLS (%d/5) → +1 Priority & +80 EXP" % mini(int(st.get("pulls", 0)), 5)
	elif not claimed.has("jackpots_3"):
		_milestone_lbl.text = "NEXT MILESTONE: 3 JACKPOTS (%d/3) → +1 Dawn & +120 Tk" % mini(int(st.get("jackpots", 0)), 3)
	else:
		_milestone_lbl.text = "★ ALL ARCADE MILESTONES CLEARED!"

func _check_milestones(st: Dictionary) -> void:
	var claimed: Array = (st.get("claimed_milestones", []) as Array).duplicate() if st.get("claimed_milestones") is Array else []
	var best: int = int(st.get("best_streak", 0))
	var pulls: int = int(st.get("pulls", 0))
	var jackpots: int = int(st.get("jackpots", 0))

	if not claimed.has("streak_3") and best >= 3:
		claimed.append("streak_3")
		InventoryManager.add_prompt("Breaker", 1)
		InventoryManager.add_tokens(60, "pixelpop_milestone")
		SoundManager.play_victory()
		UIManager.show_toast("★ Arcade Milestone (Streak ×3): +1 Breaker & +60 Tk!")
	if not claimed.has("pulls_5") and pulls >= 5:
		claimed.append("pulls_5")
		InventoryManager.add_prompt("Priority", 1)
		Global.add_exp(80)
		SoundManager.play_victory()
		UIManager.show_toast("★ Arcade Milestone (5 Pulls): +1 Priority & +80 EXP!")
	if not claimed.has("jackpots_3") and jackpots >= 3:
		claimed.append("jackpots_3")
		InventoryManager.add_prompt("Dawn", 1)
		InventoryManager.add_tokens(120, "pixelpop_milestone")
		SoundManager.play_victory()
		UIManager.show_toast("★ Arcade Milestone (3 Jackpots): +1 Dawn & +120 Tk!")

	st["claimed_milestones"] = claimed
	Global.p2["pixelpop_stats"] = st

func _on_action_pressed() -> void:
	if not _spinning:
		var is_free: bool = _is_free_pull_available()
		if is_free:
			Global.p2["pixelpop_free_day"] = Global.today_key()
		elif not InventoryManager.spend_tokens(PLAY_COST):
			SoundManager.play_cancel()
			_status_lbl.text = "Need %d Tokens to play!" % PLAY_COST
			return
		var st: Dictionary = _get_stats()
		var streak: int = int(st.get("streak", 0))
		_refresh_header_and_stats()
		_spinning = true
		_cursor = randf_range(0.04, 0.22)
		_dir = 1.0
		_speed = randf_range(1.55, 1.80) + float(mini(streak, 6)) * 0.12
		_action_btn.text = "DROP CAPSULE!"
		_status_lbl.text = "Tap DROP CAPSULE when the needle hits the center!"
		SoundManager.play_select()
	else:
		_resolve_drop()

func _pick_prompt(pool: Array[String]) -> String:
	for _tries in 5:
		var cand: String = pool[randi() % pool.size()]
		if PromptData.PROMPTS.has(cand):
			return cand
	return "Cannon"

func _resolve_drop() -> void:
	_spinning = false
	if _stop_flash and _track_bg:
		_stop_flash.position.x = clampf(_cursor * _track_bg.size.x - 5.0, 0.0, maxf(0.0, _track_bg.size.x - 10.0))
		_stop_flash.color = Color(1.0, 0.96, 0.72, 0.92)
		var ftw := create_tween()
		ftw.tween_property(_stop_flash, "color:a", 0.0, 0.28)

	var st: Dictionary = _get_stats()
	var streak: int = int(st.get("streak", 0))
	var best: int = int(st.get("best_streak", 0))
	var pulls: int = int(st.get("pulls", 0)) + 1
	var jackpots: int = int(st.get("jackpots", 0))
	st["pulls"] = pulls

	var dist: float = absf(_cursor - 0.5)
	var won_id: String = "Cannon"
	var extra_id: String = ""
	var bonus_tk: int = 0
	var bonus_exp: int = 0
	var border_col := Color(0.90, 0.42, 0.56, 0.95)

	if dist <= 0.09:
		streak += 1
		jackpots += 1
		best = maxi(best, streak)
		won_id = _pick_prompt(JACKPOT_POOL)
		if streak >= 3:
			extra_id = _pick_prompt(RARE_POOL)
			bonus_tk = 40
		elif streak == 2:
			bonus_tk = 30
		else:
			bonus_tk = 20
		border_col = Color("#FFD078")
		SoundManager.play_victory()
		if extra_id != "":
			_status_lbl.text = "▲ FEVER JACKPOT! +1 %s, +1 %s & +%d Tk!" % [won_id, extra_id, bonus_tk]
			UIManager.show_toast("▲ FEVER JACKPOT! +1 %s, +1 %s & +%d Tk!" % [won_id, extra_id, bonus_tk])
		else:
			_status_lbl.text = "★ JACKPOT (×%d)! Won +1 %s & +%d Tk!" % [streak, won_id, bonus_tk]
			UIManager.show_toast("★ JACKPOT! +1 %s & +%d Tk!" % [won_id, bonus_tk])
	elif dist <= 0.22:
		streak += 1
		best = maxi(best, streak)
		if streak >= 5:
			won_id = _pick_prompt(JACKPOT_POOL)
			bonus_tk = 15
			bonus_exp = 50
			_status_lbl.text = "⚡ HYPER POP (×%d)! +1 %s, +%d Tk & +50 EXP!" % [streak, won_id, bonus_tk]
			UIManager.show_toast("⚡ HYPER POP! +1 %s, +%d Tk & +50 EXP!" % [won_id, bonus_tk])
		elif streak >= 3:
			won_id = _pick_prompt(RARE_POOL)
			bonus_tk = 15
			_status_lbl.text = "▲ FEVER RARE (×%d)! +1 %s & +%d Tk!" % [streak, won_id, bonus_tk]
			UIManager.show_toast("▲ FEVER RARE! +1 %s & +%d Tk!" % [won_id, bonus_tk])
		elif streak == 2:
			won_id = _pick_prompt(RARE_POOL)
			bonus_tk = 10
			_status_lbl.text = "✦ HOT RARE (×2)! +1 %s & +10 Tk!" % won_id
			UIManager.show_toast("✦ HOT RARE! +1 %s & +10 Tk!" % won_id)
		else:
			won_id = _pick_prompt(RARE_POOL)
			_status_lbl.text = "✦ RARE CAPSULE! Won +1 %s!" % won_id
			UIManager.show_toast("PixelPop: +1 %s!" % won_id)
		border_col = Color("#7CE0DB")
		SoundManager.play_tile_pickup()
	else:
		streak = 0
		won_id = _pick_prompt(COMMON_POOL)
		SoundManager.play_tile_pickup()
		_status_lbl.text = "STANDARD CAPSULE! Won +1 %s (Streak reset)." % won_id
		UIManager.show_toast("PixelPop: +1 %s!" % won_id)

	st["streak"] = streak
	st["best_streak"] = best
	st["jackpots"] = jackpots
	Global.p2["pixelpop_stats"] = st

	InventoryManager.add_prompt(won_id, 1)
	if extra_id != "":
		InventoryManager.add_prompt(extra_id, 1)
	if bonus_tk > 0:
		InventoryManager.add_tokens(bonus_tk, "pixelpop_bonus")
	if bonus_exp > 0:
		Global.add_exp(bonus_exp)
	_check_milestones(st)
	SaveManager.save_game()

	if _panel_sb:
		_panel_sb.border_color = border_col
	_refresh_header_and_stats()
	_action_btn.text = "FREE DAILY PULL!" if _is_free_pull_available() else ("PLAY AGAIN (%d Tk)" % PLAY_COST)

func _process(delta: float) -> void:
	if not visible or not _spinning:
		return
	_cursor += _dir * _speed * delta
	if _cursor >= 0.98:
		_cursor = 0.98
		_dir = -1.0
	elif _cursor <= 0.02:
		_cursor = 0.02
		_dir = 1.0
	if _needle and _track_bg:
		_needle.position.x = clampf(_cursor * _track_bg.size.x - 3.0, 0.0, maxf(0.0, _track_bg.size.x - 6.0))
