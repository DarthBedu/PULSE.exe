extends RefCounted
class_name HudDebugController

## Cyber Battle Debug panel & camera slider controller extracted from BattleHUD.

var _hud: Control = null

func _init(hud: Control = null) -> void:
	_hud = hud

# --- CYBER BATTLE DEBUG CONTROLLER ---
func _setup_tuning_panel() -> void:
	if _hud.tuning_panel == null or _hud.arena_3d == null:
		return
	_hud.tuning_panel.arena = _hud.arena_3d
	_hud.tuning_panel.recorder = _hud.arena_3d.battle_recorder
	_hud.tuning_panel.restart_requested.connect(func():
		_hud.tuning_panel.close()
		_hud.debug_panel.visible = false
		_hud.start_battle(_hud.current_battle_config)
	)
	_hud.tuning_panel.camera_editor_requested.connect(func():
		_hud.tuning_panel.close()
		_hud.debug_panel.visible = false
		if _hud.cam_debug_panel:
			_hud.cam_debug_panel.visible = true
		_hud.arena_3d.enable_manual_camera(true)
		_sync_cam_debug_ui()
	)
	var tb := _hud.get_node_or_null("%TuningBtn") as Button
	if tb:
		tb.pressed.connect(func():
			_hud._punch_btn(tb)
			_hud.debug_panel.visible = false
			_hud.tuning_panel.recorder = _hud.arena_3d.battle_recorder
			_hud.tuning_panel.open()
			SoundManager.play_select()
		)

func _setup_debug_panel() -> void:
	if not _hud.debug_panel:
		return

	if _hud.debug_btn:
		_hud.debug_btn.pressed.connect(func():
			_hud._punch_btn(_hud.debug_btn)
			if _hud.cam_debug_panel and _hud.cam_debug_panel.visible:
				_close_camera_debug_panel()
			_hud.debug_panel.visible = not _hud.debug_panel.visible
			SoundManager.play_select()
			if _hud.debug_panel.visible and _hud.arena_3d:
				var hb := _hud.get_node_or_null("%HeroModelBtn") as Button
				if hb:
					hb.text = "Hero: CUSTOM" if _hud.arena_3d.hero_model_mode == "custom" else "Hero: IRIS"
				var gb := _hud.get_node_or_null("%GodModeBtn") as Button
				if gb:
					gb.text = "God: ON" if Global.god_mode else "God: OFF"
				_set_debug_toast("DEBUG ACTIVE: %d LANES x %d ROWS" % [_hud.arena_3d.lanes, _hud.arena_3d.rows])
		)

	var cam_btn = _hud.debug_panel.get_node_or_null("Margin/VBox/CameraBtn") as Button
	if cam_btn:
		cam_btn.pressed.connect(func():
			_hud._punch_btn(cam_btn)
			_hud.debug_panel.visible = false
			if _hud.cam_debug_panel:
				_hud.cam_debug_panel.visible = true
			if _hud.arena_3d:
				_hud.arena_3d.enable_manual_camera(true)
			_sync_cam_debug_ui()
			SoundManager.play_select()
		)

	_setup_tuning_panel()

	var close_btn = _hud.debug_panel.get_node_or_null("Margin/VBox/HeaderHBox/CloseBtn") as Button
	if close_btn:
		close_btn.pressed.connect(func():
			_hud._punch_btn(close_btn)
			_hud.debug_panel.visible = false
			SoundManager.play_select()
		)

	var reset_btn = _hud.debug_panel.get_node_or_null("Margin/VBox/ActionRow/ResetBtn") as Button
	if reset_btn:
		reset_btn.pressed.connect(func():
			_hud._punch_btn(reset_btn)
			SoundManager.play_confirm()
			_hud.start_battle(_hud.current_battle_config)
			_set_debug_toast("⇄ BATTLE RESET COMPLETE!")
		)

	var comp_btn = _hud.debug_panel.get_node_or_null("Margin/VBox/ActionRow/MaxComputeBtn") as Button
	if comp_btn:
		comp_btn.pressed.connect(func():
			_hud._punch_btn(comp_btn)
			SoundManager.play_charged()
			if _hud.arena_3d: _hud.arena_3d.compute_pct = 100.0
			_set_debug_toast("⚡ COMPUTE CHARGED TO 100%!")
		)

	var heal_btn = _hud.debug_panel.get_node_or_null("Margin/VBox/ActionRow/FullHealBtn") as Button
	if heal_btn:
		heal_btn.pressed.connect(func():
			_hud._punch_btn(heal_btn)
			SoundManager.play_advance()
			Global.hp = Global.max_hp
			_hud._update_player_hp()
			_set_debug_toast("⊕ FULL HEAL! HP RESTORED.")
		)

	var kill_btn = _hud.debug_panel.get_node_or_null("Margin/VBox/ActionRow/KillBtn") as Button
	if kill_btn:
		kill_btn.pressed.connect(func():
			_hud._punch_btn(kill_btn)
			if _hud.arena_3d and _hud.arena_3d.enemies.size() > 0:
				_hud.arena_3d._damage_enemy(0, 9999)
				_set_debug_toast("✕ ENEMY DEFEATED!")
		)

	var hero_btn := _hud.get_node_or_null("%HeroModelBtn") as Button
	if hero_btn and _hud.arena_3d:
		hero_btn.text = "Hero: CUSTOM" if _hud.arena_3d.hero_model_mode == "custom" else "Hero: IRIS"
		hero_btn.pressed.connect(func():
			_hud._punch_btn(hero_btn)
			SoundManager.play_confirm()
			var to_iris: bool = _hud.arena_3d.hero_model_mode == "custom"
			_hud.arena_3d.set_hero_model("iris" if to_iris else "custom")
			hero_btn.text = "Hero: IRIS" if to_iris else "Hero: CUSTOM"
			_set_debug_toast("HERO MODEL: IRIS" if to_iris else "HERO MODEL: CUSTOM LOOK")
		)

	var rand_btn := _hud.get_node_or_null("%RandomLookBtn") as Button
	if rand_btn and _hud.arena_3d:
		rand_btn.pressed.connect(func():
			_hud._punch_btn(rand_btn)
			SoundManager.play_confirm()
			_set_debug_toast(_hud.arena_3d.debug_random_look())
			if hero_btn:
				hero_btn.text = "Hero: CUSTOM"
		)

	var god_btn := _hud.get_node_or_null("%GodModeBtn") as Button
	if god_btn:
		god_btn.text = "God: ON" if Global.god_mode else "God: OFF"
		god_btn.pressed.connect(func():
			_hud._punch_btn(god_btn)
			SoundManager.play_confirm()
			Global.god_mode = not Global.god_mode
			god_btn.text = "God: ON" if Global.god_mode else "God: OFF"
			_set_debug_toast("GOD MODE: ON" if Global.god_mode else "GOD MODE: OFF")
		)

	# Grid Topology Presets
	_bind_dbg_grid("Margin/VBox/GridPresetsHBox/Grid3x6Btn", 3, 6, "3x6 Standard")
	_bind_dbg_grid("Margin/VBox/GridPresetsHBox/Grid5x6Btn", 5, 6, "5x6 Wide")
	_bind_dbg_grid("Margin/VBox/GridPresetsHBox/Grid3x8Btn", 3, 8, "3x8 Deep")
	_bind_dbg_grid("Margin/VBox/GridPresetsHBox/Grid5x8Btn", 5, 8, "5x8 Overdrive")

	# Enemy Selection
	_bind_dbg_enemy("Margin/VBox/EnemyGrid/EnemyTrojanBtn", "trojan_tut", "Trojan")
	_bind_dbg_enemy("Margin/VBox/EnemyGrid/EnemyOverlordBtn", "overlord", "OVERLORD (Boss)")
	_bind_dbg_enemy("Margin/VBox/EnemyGrid/EnemyLacunaBtn", "lacuna", "LACUNA (Boss)")
	_bind_dbg_enemy("Margin/VBox/EnemyGrid/EnemyNightjarBtn", "nightjar", "NIGHTJAR (Boss)")
	_bind_dbg_enemy("Margin/VBox/EnemyGrid/EnemyTankBtn", "tank", "TankVirus")
	_bind_dbg_enemy("Margin/VBox/EnemyGrid/EnemySpikeBtn", "spike", "SpikeBug")
	_bind_dbg_enemy("Margin/VBox/EnemyGrid/EnemyDroneBtn", "drone", "DroneVirus")
	_bind_dbg_enemy("Margin/VBox/EnemyGrid/EnemyWormBtn", "worm", "Worm")

	var traps_btn := _hud.debug_panel.get_node_or_null("Margin/VBox/Phase3Row/Phase3TrapsBtn") as Button
	if traps_btn:
		traps_btn.pressed.connect(func():
			_hud._punch_btn(traps_btn)
			SoundManager.play_confirm()
			if _hud.arena_3d:
				_hud.arena_3d.set_panel_state(0, 0, "heal")
				_hud.arena_3d.set_panel_state(0, 2, "spike")
				_hud.arena_3d.set_panel_state(1, 0, "cracked")
			_set_debug_toast("⚡ SPAWNED 3D HEAL / SPIKE / CRACKED TRAPS!")
		)

	var pa_btn := _hud.debug_panel.get_node_or_null("Margin/VBox/Phase3Row/Phase3PABtn") as Button
	if pa_btn:
		pa_btn.pressed.connect(func():
			_hud._punch_btn(pa_btn)
			SoundManager.play_charged()
			_hud.current_hand = ["Cannon", "Cannon", "Cannon", "Sword", "Heal"]
			if _hud.arena_3d:
				_hud.arena_3d.compute_pct = 100.0
			_hud._refresh_hand_ui()
			_set_debug_toast("★ GIGA CANNON SUPER COMBO READY!")
		)

	var moth_btn := _hud.debug_panel.get_node_or_null("Margin/VBox/Phase3Row/Phase3MothballBtn") as Button
	if moth_btn:
		moth_btn.pressed.connect(func():
			_hud._punch_btn(moth_btn)
			SoundManager.play_confirm()
			_hud.current_battle_config["name"] = "MOTHBALL SIMULATION"
			_hud.current_battle_config["enemies"] = [["mothball", 4, 1]]
			_hud.current_battle_config["traps"] = {"0,2": "heal", "1,0": "spike"}
			_hud.current_battle_config["wave"] = 2
			_hud.start_battle(_hud.current_battle_config)
			_set_debug_toast("◈ SPAWNED MOTHBALL (BOSS) + TRAPS!")
		)

	var duo_btn := _hud.debug_panel.get_node_or_null("Margin/VBox/Phase3Row/Phase3DuoBtn") as Button
	if duo_btn:
		duo_btn.pressed.connect(func():
			_hud._punch_btn(duo_btn)
			SoundManager.play_confirm()
			_hud.current_battle_config["name"] = "KLAXON + HUSK SIMULATION"
			_hud.current_battle_config["enemies"] = [["klaxon", 4, 0], ["husk", 5, 2]]
			_hud.current_battle_config["traps"] = {"1,1": "spike", "0,2": "heal"}
			_hud.current_battle_config["wave"] = 1
			_hud.start_battle(_hud.current_battle_config)
			_set_debug_toast("◈ SPAWNED KLAXON (ECHO) + HUSK (ARMOR)!")
		)

	_bind_camera_debug_panel()

func _bind_camera_debug_panel() -> void:
	if not _hud.cam_debug_panel:
		return
	if _hud._cam_mode_btn:
		_hud._cam_mode_btn.pressed.connect(func():
			if not _hud.arena_3d:
				return
			var st = _hud.arena_3d.get_camera_state()
			_hud.arena_3d.enable_manual_camera(not bool(st["manual"]))
			_sync_cam_debug_ui()
			SoundManager.play_select()
		)
	if _hud._cam_pause_btn:
		_hud._cam_pause_btn.pressed.connect(func():
			if not _hud.arena_3d:
				return
			_hud._cam_paused_battle = not _hud._cam_paused_battle
			_hud.arena_3d.set_paused(_hud._cam_paused_battle)
			_hud._cam_pause_btn.text = "▶ PLAY" if _hud._cam_paused_battle else "‖ PAUSE"
			SoundManager.play_select()
		)
	var reset_cam_btn := _hud.get_node_or_null("%ResetCamBtn") as Button
	if reset_cam_btn:
		reset_cam_btn.pressed.connect(func():
			if _hud.arena_3d:
				_hud.arena_3d.reset_camera_default()
			_sync_cam_debug_ui()
			SoundManager.play_confirm()
		)
	var copy_cam_btn := _hud.get_node_or_null("%CopyCamBtn") as Button
	if copy_cam_btn:
		copy_cam_btn.pressed.connect(func():
			if not _hud.arena_3d:
				return
			var st = _hud.arena_3d.get_camera_state()
			var p: Vector3 = st["pos"]
			var r: Vector3 = st["rot"]
			var txt = "POS(%.2f, %.2f, %.2f) ROT(%.1f, %.1f, %.1f) FOV(%.0f)" % [p.x, p.y, p.z, r.x, r.y, r.z, float(st["fov"])]
			DisplayServer.clipboard_set(txt)
			print("[CameraDebug] ", txt)
			if _hud._cam_readout_lbl:
				_hud._cam_readout_lbl.text = "COPIED: " + txt
			SoundManager.play_confirm()
		)
	var close_cam_btn := _hud.get_node_or_null("%CloseCamBtn") as Button
	if close_cam_btn:
		close_cam_btn.pressed.connect(func():
			_close_camera_debug_panel()
			SoundManager.play_select()
		)
	var top_down_btn := _hud.get_node_or_null("%TopDownBtn") as Button
	if top_down_btn:
		top_down_btn.pressed.connect(func():
			if _hud.arena_3d:
				_hud.arena_3d.reset_camera_default()
			_sync_cam_debug_ui()
			SoundManager.play_confirm()
		)
	var cam_presets := {
		"%HighBtn": [Vector3(0.0, 7.2, 8.6), Vector3(-43.0, 0.0, 0.0), 60.0],
		"%CloseBtn": [Vector3(0.0, 3.2, 7.6), Vector3(-24.0, 0.0, 0.0), 68.0],
		"%Side3DBtn": [Vector3(-4.5, 5.2, 8.8), Vector3(-30.0, -24.0, 0.0), 60.0]
	}
	for p_path in cam_presets.keys():
		var p_btn := _hud.get_node_or_null(p_path) as Button
		if p_btn:
			var vals: Array = cam_presets[p_path]
			p_btn.pressed.connect(func():
				if _hud.arena_3d:
					_hud.arena_3d.set_manual_camera(vals[0], vals[1], float(vals[2]))
				_sync_cam_debug_ui()
				SoundManager.play_confirm()
			)

	_hud._cam_rows.clear()
	if _hud._cam_axis_grid:
		for ch in _hud._cam_axis_grid.get_children():
			if ch.has_method("set_value_silent") and "axis_key" in ch:
				_hud._cam_rows[ch.axis_key] = ch
				ch.axis_changed.connect(_on_cam_slider_changed)

func _close_camera_debug_panel() -> void:
	if is_instance_valid(_hud.cam_debug_panel):
		_hud.cam_debug_panel.visible = false
	if _hud._cam_paused_battle and _hud.arena_3d:
		_hud._cam_paused_battle = false
		_hud.arena_3d.set_paused(false)
		if is_instance_valid(_hud._cam_pause_btn):
			_hud._cam_pause_btn.text = "‖ PAUSE"

func _on_cam_slider_changed(_val: float) -> void:
	if _hud._syncing_cam_ui or not _hud.arena_3d or _hud._cam_rows.is_empty():
		return
	var x: float = _hud._cam_rows["x"].get_value()
	var y: float = _hud._cam_rows["y"].get_value()
	var z: float = _hud._cam_rows["z"].get_value()
	var pitch: float = _hud._cam_rows["pitch"].get_value()
	var yaw: float = _hud._cam_rows["yaw"].get_value()
	var fov_v: float = _hud._cam_rows["fov"].get_value()

	_hud.arena_3d.set_manual_camera(Vector3(x, y, z), Vector3(pitch, yaw, 0.0), fov_v)
	_update_cam_readout_only()

func _sync_cam_debug_ui() -> void:
	if not _hud.arena_3d or _hud._cam_rows.is_empty():
		return
	_hud._syncing_cam_ui = true
	var st = _hud.arena_3d.get_camera_state()
	var pos: Vector3 = st["pos"]
	var rot: Vector3 = st["rot"]
	var fov_v: float = float(st["fov"])

	_hud._cam_rows["x"].set_value_silent(pos.x)
	_hud._cam_rows["y"].set_value_silent(pos.y)
	_hud._cam_rows["z"].set_value_silent(pos.z)
	_hud._cam_rows["pitch"].set_value_silent(rot.x)
	_hud._cam_rows["yaw"].set_value_silent(rot.y)
	_hud._cam_rows["fov"].set_value_silent(fov_v)

	_update_cam_readout_only()
	_hud._syncing_cam_ui = false

func _update_cam_readout_only() -> void:
	if not _hud.arena_3d or _hud._cam_rows.is_empty():
		return
	var st = _hud.arena_3d.get_camera_state()
	var pos: Vector3 = st["pos"]
	var rot: Vector3 = st["rot"]
	var fov_v: float = float(st["fov"])
	var is_manual: bool = bool(st["manual"])

	for key in _hud._cam_rows.keys():
		_hud._cam_rows[key].update_label()

	if is_instance_valid(_hud._cam_mode_btn):
		_hud._cam_mode_btn.text = "LOCK: ON" if is_manual else "AUTO"
		_hud._cam_mode_btn.add_theme_color_override("font_color", Color(0.3, 1.0, 0.5) if is_manual else Color(0.6, 0.85, 1.0))
	if is_instance_valid(_hud._cam_readout_lbl):
		_hud._cam_readout_lbl.text = "POS(%.1f, %.1f, %.1f)  ROT(%.1f, %.1f, %.1f)  FOV:%.0f" % [pos.x, pos.y, pos.z, rot.x, rot.y, rot.z, fov_v]

func _bind_dbg_grid(path: String, lanes: int, rows: int, desc: String) -> void:
	var btn = _hud.debug_panel.get_node_or_null(path) as Button
	if btn:
		btn.pressed.connect(func():
			_hud._punch_btn(btn)
			SoundManager.play_confirm()
			_hud.current_battle_config["lanes"] = lanes
			_hud.current_battle_config["rows"] = rows
			_hud.current_battle_config["player_max_row"] = (rows / 2) - 1
			_hud.current_battle_config["enemy_min_row"] = rows / 2

			if _hud.current_battle_config.has("enemies") and _hud.current_battle_config["enemies"].size() > 0:
				for e in _hud.current_battle_config["enemies"]:
					e[1] = clampi(e[1], rows / 2, rows - 1)
					e[2] = clampi(e[2], 0, lanes - 1)

			_hud.start_battle(_hud.current_battle_config)
			_set_debug_toast("⊞ GRID: %s!" % desc.to_upper())
		)

func _bind_dbg_enemy(path: String, v_id: String, desc: String) -> void:
	var btn = _hud.debug_panel.get_node_or_null(path) as Button
	if btn:
		btn.pressed.connect(func():
			_hud._punch_btn(btn)
			SoundManager.play_confirm()
			var mid_r = _hud.arena_3d.enemy_min_row + 1 if _hud.arena_3d else 4
			var mid_c = _hud.arena_3d.lanes / 2 if _hud.arena_3d else 1
			_hud.current_battle_config["name"] = "%s SIMULATION" % desc.to_upper()
			_hud.current_battle_config["enemies"] = [[v_id, mid_r, mid_c]]

			var v_low := v_id.to_lower()
			if "lacuna" in v_low:
				_hud.current_battle_config["wave"] = 3
				_hud.current_battle_config["traps"] = {"0,1": "heal", "1,0": "cracked"}
			elif "overlord" in v_low:
				_hud.current_battle_config["wave"] = 4
				_hud.current_battle_config["traps"] = {"0,2": "heal", "3,0": "spike"}
			elif "nightjar" in v_low:
				_hud.current_battle_config["wave"] = 4
				_hud.current_battle_config["traps"] = {"0,0": "heal", "1,2": "spike"}
			elif v_low == "trojan_tut":
				_hud.current_battle_config["wave"] = 0
				_hud.current_battle_config["traps"] = {}
			else:
				_hud.current_battle_config["wave"] = 0
				_hud.current_battle_config["traps"] = {"0,2": "heal", "1,0": "spike"}

			_hud.start_battle(_hud.current_battle_config)
			_set_debug_toast("◈ SPAWNED %s!" % desc.to_upper())
		)

func _set_debug_toast(msg: String) -> void:
	if _hud.debug_toast:
		_hud.debug_toast.text = "● " + msg
		_hud.debug_toast.modulate = Color(1.5, 1.2, 0.4)
		var tw = _hud.create_tween()
		tw.tween_property(_hud.debug_toast, "modulate", Color(0.3, 1.0, 0.6), 0.35)

