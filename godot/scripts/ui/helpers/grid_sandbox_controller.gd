extends RefCounted
class_name GridSandboxController

## Lazy-bound helper owning TensorGridHub's Sandbox Setup modal,
## enemy/topology/difficulty persistence, and autotest command polling.

const GridSandboxOptionRowScript = preload("res://scripts/ui/components/grid_sandbox_option_row.gd")

const SB_DIFFS: Array = [
	["EASY", {"hp": 0.5, "dmg": 0.6, "fire": 1.3}],
	["NORMAL", {"hp": 1.0, "dmg": 0.75, "fire": 1.0}],
	["HARD", {"hp": 1.6, "dmg": 1.4, "fire": 0.8}],
	["BRUTAL", {"hp": 2.5, "dmg": 2.0, "fire": 0.65}],
]
const SB_LANES: Array = [3, 4, 5]
const SB_ROWS: Array = [6, 8]

static var _sb_enemies: Array = ["dummy", "", ""]
static var _sb_lanes_i: int = 0
static var _sb_rows_i: int = 0
static var _sb_diff_i: int = 1

var _host: Control = null
var _sb_ids: Array = []

func _init(host: Control = null) -> void:
	_host = host

func open_setup() -> void:
	if _host == null:
		return
	var ids: Array = []
	var names: Array = []
	for k in VirusDatabase.TYPES.keys():
		var v: Dictionary = VirusDatabase.TYPES[k]
		if v.has("hp"):
			ids.append(str(k))
			names.append("%s  (HP %d)" % [str(v.get("name", k)), int(v.get("hp", 0))])
	_sb_ids = ids
	var r1: GridSandboxOptionRowScript = _host._sb_enemy1_row as GridSandboxOptionRowScript
	var r2: GridSandboxOptionRowScript = _host._sb_enemy2_row as GridSandboxOptionRowScript
	var r3: GridSandboxOptionRowScript = _host._sb_enemy3_row as GridSandboxOptionRowScript
	var enemy_rows: Array[GridSandboxOptionRowScript] = [r1, r2, r3]
	for i in range(3):
		var items: Array = []
		if i > 0:
			items.append("(none)")
		items.append_array(names)
		var cur: int = ids.find(str(_sb_enemies[i]))
		var sel: int = (cur + 1) if i > 0 else maxi(0, cur)
		if i > 0 and str(_sb_enemies[i]) == "":
			sel = 0
		enemy_rows[i].setup("ENEMY %d" % (i + 1), items, sel)
	var lanes_row: GridSandboxOptionRowScript = _host._sb_lanes_row as GridSandboxOptionRowScript
	var rows_row: GridSandboxOptionRowScript = _host._sb_rows_row as GridSandboxOptionRowScript
	var diff_row: GridSandboxOptionRowScript = _host._sb_diff_row as GridSandboxOptionRowScript
	lanes_row.setup("LANES", SB_LANES, _sb_lanes_i)
	rows_row.setup("ROWS", SB_ROWS, _sb_rows_i)
	var diff_names: Array = []
	for d in SB_DIFFS:
		diff_names.append(d[0])
	diff_row.setup("DIFFICULTY", diff_names, _sb_diff_i)
	var overlay: Control = _host._sb_overlay as Control
	if overlay:
		overlay.visible = true

func on_start_pressed() -> void:
	if _host == null:
		return
	var r1: GridSandboxOptionRowScript = _host._sb_enemy1_row as GridSandboxOptionRowScript
	var r2: GridSandboxOptionRowScript = _host._sb_enemy2_row as GridSandboxOptionRowScript
	var r3: GridSandboxOptionRowScript = _host._sb_enemy3_row as GridSandboxOptionRowScript
	var enemy_rows: Array[GridSandboxOptionRowScript] = [r1, r2, r3]
	var picks: Array = []
	for i in range(3):
		var idx: int = enemy_rows[i].get_selected()
		if i > 0:
			idx -= 1
		if idx >= 0 and idx < _sb_ids.size():
			picks.append(_sb_ids[idx])
		else:
			picks.append("")
	_sb_enemies = picks
	var lanes_row: GridSandboxOptionRowScript = _host._sb_lanes_row as GridSandboxOptionRowScript
	var rows_row: GridSandboxOptionRowScript = _host._sb_rows_row as GridSandboxOptionRowScript
	var diff_row: GridSandboxOptionRowScript = _host._sb_diff_row as GridSandboxOptionRowScript
	_sb_lanes_i = lanes_row.get_selected()
	_sb_rows_i = rows_row.get_selected()
	_sb_diff_i = diff_row.get_selected()
	var overlay: Control = _host._sb_overlay as Control
	if overlay:
		overlay.visible = false
	start_sandbox()

func start_autotest_poll() -> void:
	if _host == null:
		return
	var t := Timer.new()
	t.wait_time = 1.0
	t.autostart = true
	t.timeout.connect(func():
		if _host == null or not is_instance_valid(_host):
			return
		if not _host.visible or not _host.is_visible_in_tree():
			return
		var path: String = "user://sandbox_cmd.json"
		if not FileAccess.file_exists(path):
			return
		var txt: String = FileAccess.get_file_as_string(path)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		var d: Variant = JSON.parse_string(txt)
		if d is Dictionary:
			var dd: Dictionary = d as Dictionary
			_sb_enemies = dd.get("enemies", ["dummy", "", ""])
			_sb_lanes_i = clampi(int(dd.get("lanes_i", 0)), 0, SB_LANES.size() - 1)
			_sb_rows_i = clampi(int(dd.get("rows_i", 0)), 0, SB_ROWS.size() - 1)
			_sb_diff_i = clampi(int(dd.get("diff_i", 1)), 0, SB_DIFFS.size() - 1)
			print("[AUTOTEST] START enemies=%s lanes=%d rows=%d diff=%s" % [str(_sb_enemies), int(SB_LANES[_sb_lanes_i]), int(SB_ROWS[_sb_rows_i]), str(SB_DIFFS[_sb_diff_i][0])])
			start_sandbox()
	)
	_host.add_child(t)

func start_sandbox() -> void:
	if _host == null:
		return
	SoundManager.play_confirm()
	var lanes: int = int(SB_LANES[_sb_lanes_i])
	var rows: int = int(SB_ROWS[_sb_rows_i])
	var er: int = rows / 2
	var spots: Array = [[er + 1, lanes / 2], [er + 1, 0], [er + 1, lanes - 1]]
	var defs: Array = []
	for i in range(3):
		if str(_sb_enemies[i]) != "":
			defs.append([str(_sb_enemies[i]), spots[defs.size()][0], spots[defs.size()][1]])
	if defs.is_empty():
		defs.append(["dummy", spots[0][0], spots[0][1]])
	var diff: Array = SB_DIFFS[_sb_diff_i]
	var config: Dictionary = {
		"id": "sandbox_custom",
		"area": "task",
		"name": "BATTLE SIMULATION // %s" % str(diff[0]),
		"enemies": defs,
		"lanes": lanes,
		"rows": rows,
		"player_max_row": er - 1,
		"enemy_min_row": er,
		"difficulty_mult": diff[1],
		"traps": {"0,0": "heal", "0,2": "spike", "1,0": "cracked"},
		"reward": "",
		"tokens": 0,
		"exp": 0,
		"is_sandbox": true
	}
	_host.start_battle_requested.emit(config)

static func build_agent_trial_config() -> Dictionary:
	return {
		"id": "agent_trial_practice",
		"area": "task",
		"name": "AGENT PRACTICE ROOM",
		"enemies": [["dummy", 4, 1]],
		"lanes": 3,
		"rows": 6,
		"player_max_row": 2,
		"enemy_min_row": 3,
		"traps": {"1,0": "high", "1,2": "cover", "0,1": "ice"},
		"reward": "",
		"tokens": 0,
		"exp": 0,
		"is_sandbox": true,
		"is_agent_trial": true,
		"skip_intro": true
	}
