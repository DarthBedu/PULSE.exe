extends Control
class_name DeepScanOverlay

## Interactive 4x4 Deep Scan Field:
## - Story Mode (ch1_stage == "1.2_scan"): sweep the App Core to locate the Worm backdoor.
## - Free-Roam Mode: chill radar time-waster with Signal-Lock streaks, dry agent banter,
##   1x/day +3% Sync & hazard forecast, and optional 0-reward Bestiary intercepts.

signal worm_anomaly_found
signal intercept_battle_requested(config: Dictionary)
signal closed

const LORE_LOGS: Array[String] = [
	"TRACE: Old reminder timestamp from 2023—snoozed 412 times.",
	"TRACE: Residual cache fragment: 'Don't forget to back up the desk.'",
	"TRACE: Empty socket ping on port 5100. Local vault intact.",
	"TRACE: Orphaned subroutine sleeping in sector 0x04. Harmless.",
	"TRACE: Boot checksum verified. No external handshake detected."
]

const INTERCEPT_POOL: Array[String] = ["worm", "blob", "phishing", "snoozle", "drone", "spike", "tank", "overlord"]

@onready var _panel: PanelContainer = %Panel
@onready var _back_btn: Button = %BackBtn
@onready var _streak_lbl: Label = %StreakLbl
@onready var _daily_lbl: Label = %DailyLbl
@onready var _log_lbl: Label = %LogLbl
@onready var _intercept_btn: Button = %InterceptBtn
@onready var _grid: GridContainer = %RadarGrid
@onready var _sweep_btn: Button = %SweepBtn
var _cells: Array[Button] = []

var _anomaly_idx: int = -1
var _signal_idx: int = -1
var _streak: int = 0
var _pending_virus_id: String = ""
var _story_found: bool = false
var _board_scan_recorded: bool = false

func _ready() -> void:
	visible = false
	_back_btn.pressed.connect(close)
	_intercept_btn.pressed.connect(_on_intercept_pressed)
	_sweep_btn.pressed.connect(func():
		SoundManager.play_select()
		_reset_board()
	)
	_cells.clear()
	for child in _grid.get_children():
		if child is Button:
			var idx := _cells.size()
			var cell := child as Button
			cell.pressed.connect(func(): _on_cell_tapped(idx))
			_cells.append(cell)
	Global.theme_changed.connect(_apply_theme)
	_apply_theme(Global.theme_id)

func _apply_theme(_theme_id: String = "") -> void:
	if not _panel:
		return
	var th: Dictionary = Global.get_current_theme()
	var pri: Color = th.get("primary", Color(0.2, 0.85, 1.0))
	var bg: Color = th.get("bg", Color(0.04, 0.06, 0.10))
	var unwrapped := ThemeKit.unwrap(_panel.get_theme_stylebox("panel"))
	var sb: StyleBoxFlat = unwrapped.duplicate() if unwrapped is StyleBoxFlat else StyleBoxFlat.new()
	sb.bg_color = bg.lerp(Color(0.01, 0.02, 0.05), 0.35)
	sb.border_color = pri
	_panel.add_theme_stylebox_override("panel", sb)
	if _panel.is_inside_tree():
		ThemeKit.apply_node(_panel)

func open() -> void:
	SoundManager.play_confirm()
	visible = true
	_story_found = false
	_streak = 0
	_reset_board()

func close() -> void:
	SoundManager.play_confirm()
	visible = false
	closed.emit()

func _reset_board() -> void:
	_pending_virus_id = ""
	_board_scan_recorded = false
	if _intercept_btn:
		_intercept_btn.visible = false
	var is_story := (Global.get_ch1_stage() == "1.2_scan")
	_anomaly_idx = randi() % 16 if is_story else -1
	_signal_idx = -1 if is_story else (randi() % 16)
	for i in range(_cells.size()):
		var c := _cells[i]
		c.disabled = false
		c.text = "·"
		_style_cell(c, Color(0.16, 0.28, 0.42))
	if is_story:
		_log_lbl.text = "%s: \"Sweeping App Core... Tap radar nodes to triangulate the hidden port anomaly.\"" % Global.shown_agent_name()
	else:
		_log_lbl.text = "%s: \"Deep Scan Field online. Tap radar nodes to triangulate the hidden hostile!\"" % Global.shown_agent_name()
	_refresh_labels()

const MAX_SCAN_SWEEPS: int = 3
const SCAN_REFRESH_SECONDS: int = 3600

func _is_ch1_training_free() -> bool:
	return int(Global.p2.get("story_chapter", 1)) == 1 and Global.level < Global.STORY_GATE_LEVEL

func _get_sweep_state() -> Dictionary:
	if _is_ch1_training_free():
		return {"left": MAX_SCAN_SWEEPS, "used": 0, "secs_left": 0, "unlimited": true}
	var now := int(Time.get_unix_time_from_system())
	var reset_at := int(Global.p2.get("scan_reset_unix", 0))
	var used := int(Global.p2.get("scan_sweeps_used", 0))
	if reset_at > 0 and now >= reset_at:
		used = 0
		reset_at = 0
		Global.p2["scan_sweeps_used"] = 0
		Global.p2["scan_reset_unix"] = 0
		SaveManager.save_game()
	var left := maxi(0, MAX_SCAN_SWEEPS - used)
	var secs_left := maxi(0, reset_at - now) if reset_at > 0 else 0
	return {"left": left, "used": used, "secs_left": secs_left, "unlimited": false}

func _refresh_labels() -> void:
	var best := int(Global.p2.get("best_scan_streak", 0))
	if _streak_lbl:
		_streak_lbl.text = "STREAK: %d (BEST: %d)" % [_streak, best]
	if _daily_lbl:
		if Global.get_ch1_stage() == "1.2_scan":
			_daily_lbl.text = "OBJECTIVE: Locate the App Core anomaly"
		elif _is_ch1_training_free():
			_daily_lbl.text = "CH 1 TRAINING: UNLIMITED SWEEPS UNTIL LV %d" % Global.STORY_GATE_LEVEL
		else:
			var st := _get_sweep_state()
			var left: int = int(st["left"])
			if left > 0:
				_daily_lbl.text = "SWEEPS LEFT: %d / %d (1 encounter/sweep • Refreshes every 1h)" % [left, MAX_SCAN_SWEEPS]
			else:
				var mins := maxi(1, int(ceil(float(int(st["secs_left"])) / 60.0)))
				_daily_lbl.text = "SWEEPS: 0 / %d • Refreshes in %dm" % [MAX_SCAN_SWEEPS, mins]

func _style_cell(btn: Button, border_col: Color, fill_col: Color = Color(0.05, 0.09, 0.15, 0.95)) -> void:
	var base := ThemeKit.unwrap(btn.get_theme_stylebox("normal"))
	var sb: StyleBoxFlat = base.duplicate() if base is StyleBoxFlat else StyleBoxFlat.new()
	sb.bg_color = fill_col
	sb.border_color = border_col
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)
	btn.add_theme_stylebox_override("disabled", sb)
	if btn.is_inside_tree():
		ThemeKit.apply_node(btn)

func _on_cell_tapped(idx: int) -> void:
	if _story_found:
		return
	if Global.get_ch1_stage() == "1.2_scan":
		if idx == _anomaly_idx:
			_story_found = true
			SoundManager.play_trojan_alarm()
			_cells[idx].text = "▲ CORE"
			_style_cell(_cells[idx], Color(1.0, 0.25, 0.35), Color(0.32, 0.05, 0.08, 0.96))
			_log_lbl.text = "▲ ANOMALY LOCKED AT NODE %d! Unauthorized process nested on network port." % (idx + 1)
			Global.set_ch1_stage("1.2_worm")
			get_tree().create_timer(0.55).timeout.connect(func():
				if is_instance_valid(self) and visible:
					visible = false
					worm_anomaly_found.emit()
			)
			return
		var r1 := idx / 4
		var c1 := idx % 4
		var r2 := _anomaly_idx / 4
		var c2 := _anomaly_idx % 4
		var dist := absi(r1 - r2) + absi(c1 - c2)
		SoundManager.play_select()
		if dist == 1:
			_cells[idx].text = "1 STEP"
			_style_cell(_cells[idx], Color(1.0, 0.72, 0.22))
			_log_lbl.text = "Node %d: 1 STEP away — anomaly is right next to this node!" % (idx + 1)
		elif dist == 2:
			_cells[idx].text = "2 STEPS"
			_style_cell(_cells[idx], Color(0.35, 0.85, 1.0))
			_log_lbl.text = "Node %d: 2 STEPS away." % (idx + 1)
		else:
			_cells[idx].text = "%d STEPS" % dist
			_style_cell(_cells[idx], Color(0.22, 0.30, 0.40))
			_log_lbl.text = "Node %d: %d steps away." % [idx + 1, dist]
		return

	# Free-roam mode (unlimited during Ch 1 pre-Lv4 training)
	SoundManager.play_select()
	if str(Global.p2.get("daily_scan_day", "")) != Global.today_key():
		Global.p2["daily_scan_day"] = Global.today_key()
		Global.boost_sync(3.0)
	if idx == _signal_idx:
		if not _board_scan_recorded:
			_board_scan_recorded = true
			Global.record_quest_progress("deep_scan", 1)
		_streak += 1
		if _streak > int(Global.p2.get("best_scan_streak", 0)):
			Global.p2["best_scan_streak"] = _streak
			SaveManager.save_game()
		var st := _get_sweep_state()
		if int(st["left"]) > 0:
			var scale_lvl: int = LevelManager.get_level() if LevelManager else Global.level
			var pool: Array[String] = ["trojan", "worm", "blob", "adware"]
			if scale_lvl >= 3:
				pool.append_array(["blotch", "snoozle"])
			if scale_lvl >= 5:
				pool.append_array(["klaxon", "drone", "husk"])
			_pending_virus_id = pool[randi() % pool.size()]
			var vname := str(VirusDatabase.get_virus(_pending_virus_id).get("name", _pending_virus_id.to_upper()))
			_cells[idx].text = "HOSTILE!"
			_style_cell(_cells[idx], Color(1.0, 0.35, 0.35))
			var sw_txt: String = "UNLIMITED CH 1 TRAINING" if bool(st.get("unlimited", false)) else ("%d/%d sweeps left" % [int(st["left"]), MAX_SCAN_SWEEPS])
			_log_lbl.text = "Hostile %s (LV %d) locked on radar! Tap INTERCEPT to engage (%s)." % [vname, scale_lvl, sw_txt]
			if _intercept_btn:
				_intercept_btn.text = "⚡ INTERCEPT %s (LV %d)" % [vname.to_upper(), scale_lvl]
				_intercept_btn.visible = true
		else:
			_cells[idx].text = "CLEAR"
			_style_cell(_cells[idx], Color(0.30, 0.95, 0.55))
			var mins := maxi(1, int(ceil(float(int(st["secs_left"])) / 60.0)))
			_log_lbl.text = "All 3 sweeps used! Next radar sweep refreshes in %d min." % mins
	else:
		_streak = 0
		var dist: int = absi(idx / 4 - _signal_idx / 4) + absi(idx % 4 - _signal_idx % 4)
		if dist == 1:
			_cells[idx].text = "1 STEP"
			_style_cell(_cells[idx], Color(1.0, 0.45, 0.25))
			_log_lbl.text = "Strong interference — hostile is 1 step away!"
		elif dist == 2:
			_cells[idx].text = "2 STEPS"
			_style_cell(_cells[idx], Color(1.0, 0.82, 0.25))
			_log_lbl.text = "Warm signal — hostile is 2 steps away."
		else:
			_cells[idx].text = "%d STEPS" % dist
			_style_cell(_cells[idx], Color(0.22, 0.30, 0.40))
			_log_lbl.text = "Hostile is %d steps away." % dist
	_refresh_labels()

func _on_intercept_pressed() -> void:
	if _pending_virus_id == "":
		return
	var st := _get_sweep_state()
	if int(st["left"]) <= 0:
		SoundManager.play_cancel()
		_refresh_labels()
		return
	SoundManager.play_confirm()
	var used: int = int(st["used"]) + 1
	if not bool(st.get("unlimited", false)):
		Global.p2["scan_sweeps_used"] = used
		if int(Global.p2.get("scan_reset_unix", 0)) <= 0:
			Global.p2["scan_reset_unix"] = int(Time.get_unix_time_from_system()) + SCAN_REFRESH_SECONDS
		SaveManager.save_game()

	var scale_lvl: int = LevelManager.get_level() if LevelManager else Global.level
	var pool: Array[String] = ["trojan", "worm", "blob", "adware"]
	if scale_lvl >= 3:
		pool.append_array(["blotch", "snoozle"])
	if scale_lvl >= 5:
		pool.append_array(["klaxon", "drone", "husk"])
	var enemy_count := 1 if scale_lvl <= 2 else (2 if scale_lvl <= 4 else 3)
	var slots := [[4, 1], [5, 0], [5, 2]]
	var spawned: Array = [[_pending_virus_id, slots[0][0], slots[0][1]]]
	for i in range(1, enemy_count):
		spawned.append([pool[randi() % pool.size()], slots[i][0], slots[i][1]])
	var lead_vid := _pending_virus_id
	_pending_virus_id = ""
	visible = false
	intercept_battle_requested.emit({
		"id": "scan_intercept_%d" % used,
		"area": "task",
		"name": "DEEP SCAN // %s (LV %d)" % [lead_vid.to_upper(), scale_lvl],
		"enemies": spawned,
		"traps": {} if scale_lvl < 5 else {"1,1": "overclock"},
		"reward": "Cannon",
		"enemy_scale_level": scale_lvl,
		"hp_mult": 1.0 + float(maxi(0, scale_lvl - 1)) * 0.15,
		"dmg_mult": 1.0 + float(maxi(0, scale_lvl - 1)) * 0.10,
		"tokens": 25 + maxi(0, scale_lvl - 1) * 8,
		"exp": 110 + maxi(0, scale_lvl - 1) * 30
	})
