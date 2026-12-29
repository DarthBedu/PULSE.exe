extends RefCounted
class_name ArenaEnemySpecials

## Lazy-bound helper owning Phase 3 enemy & boss special mechanics:
## - Boss summoning (summon / summon_every)
## - Worm cloning (spread_every / spread_max)
## - Backlog growth (grow_every / grow_by / grow_max)
## - Trojan disguise shield (disguise)
## - Lacuna Memory Voids (drawer_every + Phase 2 spread + Dismissed debuff)
## - Distinct signature boss attacks (gatekeeper, overlord, mothball, nightjar, lacuna, undone)

var _arena: Node3D = null

func _init(arena: Node3D = null) -> void:
	_arena = arena

func init_enemy_special_fields(enemy_record: Dictionary, v_data: Dictionary, is_clone: bool = false) -> void:
	var summon_every: float = float(v_data.get("summon_every", 0.0))
	var spread_every: float = float(v_data.get("spread_every", 0.0))
	var grow_every: float = float(v_data.get("grow_every", 0.0))
	var drawer_every: float = float(v_data.get("drawer_every", 0.0))

	enemy_record["summon"] = str(v_data.get("summon", ""))
	enemy_record["summon_every"] = summon_every
	enemy_record["summon_timer"] = summon_every * 0.75
	enemy_record["spread_every"] = spread_every
	enemy_record["spread_timer"] = spread_every * 0.80
	enemy_record["clones_left"] = 0 if is_clone else int(v_data.get("spread_max", 0))
	enemy_record["grow_every"] = grow_every
	enemy_record["grow_by"] = int(v_data.get("grow_by", 10))
	enemy_record["grow_max"] = int(v_data.get("grow_max", 110))
	enemy_record["grow_timer"] = grow_every
	enemy_record["grow_stacks"] = 0
	enemy_record["disguise"] = bool(v_data.get("disguise", false))
	enemy_record["encrypt"] = bool(v_data.get("encrypt", false))
	enemy_record["drawer_every"] = drawer_every
	enemy_record["drawer_timer"] = drawer_every * 0.65

func tick_enemy_specials(e: Dictionary, delta: float) -> void:
	if _arena == null or not bool(e.get("alive", false)):
		return
	var e_id: String = str(e.get("id", "")).to_lower()
	if bool(_arena._tut_shield) or e_id == "dummy":
		return
	var phase2: bool = bool(e.get("phase2_triggered", false))

	# 1. Boss Summoning
	var summon_id: String = str(e.get("summon", ""))
	var summon_every: float = float(e.get("summon_every", 0.0))
	if summon_id != "" and summon_every > 0.0:
		var s_timer: float = float(e.get("summon_timer", summon_every)) - delta
		if s_timer <= 0.0:
			e["summon_timer"] = summon_every * (0.80 if phase2 else 1.0)
			if _count_alive_enemies() < 3:
				var cell: Vector2i = _pick_free_enemy_tile()
				if cell.x >= 0:
					var spawned: Dictionary = _arena.spawn_dynamic_enemy(summon_id, cell.x, cell.y, false)
					var sp_pos: Vector3 = _arena.grid_to_world_3d(cell.x, cell.y) + Vector3(0.0, 1.85, 0.0)
					var sp_name: String = str(spawned.get("name", summon_id)).to_upper()
					_arena.spawn_affinity_callout_3d(sp_pos, "SUMMONED %s!" % sp_name, Color(1.0, 0.58, 0.25))
		else:
			e["summon_timer"] = s_timer

	# 2. Worm Cloning
	var spread_every: float = float(e.get("spread_every", 0.0))
	var clones_left: int = int(e.get("clones_left", 0))
	if spread_every > 0.0 and clones_left > 0:
		var sp_timer: float = float(e.get("spread_timer", spread_every)) - delta
		if sp_timer <= 0.0:
			e["spread_timer"] = spread_every
			if _count_alive_enemies() < 4:
				var w_cell: Vector2i = _pick_free_enemy_tile()
				if w_cell.x >= 0:
					e["clones_left"] = clones_left - 1
					var clone_e: Dictionary = _arena.spawn_dynamic_enemy("worm", w_cell.x, w_cell.y, true)
					if not clone_e.is_empty():
						var clone_hp: int = maxi(15, int(e.get("hp", 35)))
						clone_e["hp"] = clone_hp
						clone_e["max_hp"] = maxi(clone_hp, int(clone_e.get("max_hp", clone_hp)))
						clone_e["clones_left"] = 0
						var hl: Label3D = clone_e.get("hp_label", null) as Label3D
						if is_instance_valid(hl):
							hl.text = _arena._format_enemy_hp_label(clone_e)
					var w_pos: Vector3 = _arena.grid_to_world_3d(w_cell.x, w_cell.y) + Vector3(0.0, 1.75, 0.0)
					_arena.spawn_affinity_callout_3d(w_pos, "CLONED!", Color(0.35, 1.0, 0.55))
		else:
			e["spread_timer"] = sp_timer

	# 3. Backlog Growth
	var grow_every: float = float(e.get("grow_every", 0.0))
	if grow_every > 0.0:
		var g_timer: float = float(e.get("grow_timer", grow_every)) - delta
		if g_timer <= 0.0:
			e["grow_timer"] = grow_every
			var cur_max: int = int(e.get("max_hp", 70))
			var g_max: int = int(e.get("grow_max", 110))
			if cur_max < g_max:
				var add_hp: int = mini(int(e.get("grow_by", 10)), g_max - cur_max)
				e["max_hp"] = cur_max + add_hp
				e["hp"] = int(e.get("hp", cur_max)) + add_hp
				e["dmg"] = int(e.get("dmg", 15)) + 3
				var stacks: int = int(e.get("grow_stacks", 0)) + 1
				e["grow_stacks"] = stacks
				var spr: AnimatedSprite3D = e.get("sprite", null) as AnimatedSprite3D
				if is_instance_valid(spr):
					var new_s: float = 1.0 + 0.12 * float(stacks)
					spr.scale = Vector3(new_s, new_s, new_s)
					_arena.spawn_affinity_callout_3d(spr.position + Vector3(0.0, 0.75, 0.0), "GROWN! +%d HP" % add_hp, Color(1.0, 0.62, 0.22))
				var g_lbl: Label3D = e.get("hp_label", null) as Label3D
				if is_instance_valid(g_lbl):
					g_lbl.text = _arena._format_enemy_hp_label(e)
				_arena._update_enemy_status_label(e)
		else:
			e["grow_timer"] = g_timer

	# 4. Lacuna Memory Voids
	var drawer_every: float = float(e.get("drawer_every", 0.0))
	if drawer_every > 0.0:
		var d_timer: float = float(e.get("drawer_timer", drawer_every)) - delta
		if d_timer <= 0.0:
			e["drawer_timer"] = drawer_every * (0.75 if phase2 else 1.0)
			_trigger_lacuna_memory_void(phase2)
		else:
			e["drawer_timer"] = d_timer

func _trigger_lacuna_memory_void(phase2: bool) -> void:
	if _arena == null:
		return
	var panel_nodes: Array = _arena.panel_nodes
	var pmax: int = int(_arena.player_max_row)
	var h_row: int = int(_arena.hero_row)
	var h_col: int = int(_arena.hero_col)
	if phase2:
		var p_cells: Array[Vector2i] = []
		for r in range(mini(pmax + 1, panel_nodes.size())):
			for c in range(panel_nodes[r].size()):
				if not (r == h_row and c == h_col) and str(panel_nodes[r][c].get("state", "normal")) == "normal":
					p_cells.append(Vector2i(r, c))
		p_cells.shuffle()
		for i in range(mini(2, p_cells.size())):
			var pc: Vector2i = p_cells[i]
			_arena.set_panel_state(pc.x, pc.y, "void")
			_arena.spawn_impact_sparks(_arena.grid_to_world_3d(pc.x, pc.y) + Vector3(0.0, 0.3, 0.0), Color(0.75, 0.45, 1.0), 14)
		if _count_alive_enemies() < 3:
			var e_cell: Vector2i = _pick_free_enemy_tile()
			if e_cell.x >= 0:
				_arena.spawn_dynamic_enemy("husk", e_cell.x, e_cell.y, false)
		_arena.set_dismissed_debuff(true)
		_arena.passive_triggered.emit("◌ LACUNA TEARS MEMORY VOIDS ACROSS YOUR GRID!", Color(0.84, 0.56, 1.0))
	else:
		var ve_cell: Vector2i = _pick_free_enemy_tile()
		if ve_cell.x >= 0:
			_arena.set_panel_state(ve_cell.x, ve_cell.y, "void")
			var v_pos: Vector3 = _arena.grid_to_world_3d(ve_cell.x, ve_cell.y) + Vector3(0.0, 0.9, 0.0)
			_arena.spawn_affinity_callout_3d(v_pos, "◌ MEMORY VOID!", Color(0.82, 0.55, 1.0))
			if _count_alive_enemies() < 3:
				_arena.spawn_dynamic_enemy("husk", ve_cell.x, ve_cell.y, false)
		_arena.set_dismissed_debuff(true)

func try_absorb_disguise(e: Dictionary, e_pos: Vector3, prompt_name: String, can_counter: bool, is_pa: bool, is_charged: bool) -> Dictionary:
	if not bool(e.get("disguise", false)) or prompt_name == "__parry":
		return {"absorbed": false, "mult": 1.0}
	e["disguise"] = false
	SoundManager.play_armor_break()
	_arena.spawn_impact_sparks(e_pos, Color(0.95, 0.82, 0.30), 20)
	_arena.spawn_affinity_callout_3d(e_pos + Vector3(0.0, 0.50, 0.0), "◇ DISGUISE SHATTERED!", Color(1.0, 0.85, 0.30))
	_arena._update_enemy_status_label(e)
	if is_pa or is_charged or can_counter:
		return {"absorbed": false, "mult": 0.5}
	return {"absorbed": true, "mult": 0.0}

func on_boss_phase2_entered(e: Dictionary) -> void:
	if _arena == null:
		return
	var e_id: String = str(e.get("id", "")).to_lower()
	if e_id == "lacuna":
		_arena._ensure_backdrop_bdr().set_backdrop_texture(_arena.BG_LACUNA_OVERRUN)
		e["drawer_timer"] = 0.2
		_arena.passive_triggered.emit("◌ LACUNA PHASE 2: MEMORY OVERRUN — VOIDS SPREADING!", Color(0.88, 0.58, 1.0))

func execute_boss_attack(e: Dictionary) -> void:
	if _arena == null or not bool(e.get("alive", false)) or not bool(_arena.is_battle_active):
		return
	var e_id: String = str(e.get("id", "")).to_lower()
	var atk_count: int = int(e.get("attack_count", 1))
	var lanes: int = int(_arena.lanes)
	var pmax: int = int(_arena.player_max_row)
	var h_row: int = clampi(int(_arena.hero_row), 0, pmax)
	var h_col: int = clampi(int(_arena.hero_col), 0, lanes - 1)
	var t_dur: float = float(e.get("telegraph_dur", 1.0)) * BattleTuning.get_f("telegraph_scale")
	var greys: float = float(e.get("greys", 0.0))
	var base_dmg: int = int(e.get("dmg", 16))
	var e_idx: int = int(e.get("index", 0))
	var e_name: String = str(e.get("name", "BOSS")).to_upper()
	var spr: AnimatedSprite3D = e.get("sprite", null) as AnimatedSprite3D
	var encrypt_flag: bool = bool(e.get("encrypt", false))

	var use_sig: bool = (atk_count % 2 == 1) and e_id in ["gatekeeper", "overlord", "mothball", "nightjar", "lacuna", "undone"]
	if not use_sig:
		_do_standard_sweep(e, h_col, lanes, pmax, t_dur, base_dmg, e_idx, e_name, greys, spr, encrypt_flag)
		return

	e["counter_window"] = t_dur
	if is_instance_valid(spr):
		spr.play("attack")
		_arena._battle_timer(0.45).timeout.connect(func():
			if is_instance_valid(spr) and bool(e.get("alive", false)):
				spr.play("idle")
		)

	match e_id:
		"gatekeeper":
			var atk_name: String = "FIREWALL BARRAGE"
			_arena.threat_telegraphed.emit(atk_name, t_dur)
			var cols_arr: Array[int] = []
			for c in range(lanes):
				cols_arr.append(c)
				_arena._create_telegraph_box(h_row, c, t_dur, base_dmg, true, e_idx, greys, atk_name, encrypt_flag, false)
			_arena._spawn_enemy_attack_vfx(e, [h_col], "SWEEP", t_dur)
			_arena.spawn_floating_text(_arena.grid_to_world_3d(h_row, h_col) + Vector3(0.0, 2.0, 0.0), "▲ FIREWALL ROW!", Color(1.0, 0.62, 0.20), true)
		"overlord":
			var atk_name: String = "CORE LASER"
			_arena.threat_telegraphed.emit(atk_name, t_dur)
			var center_c: int = clampi(lanes / 2, 0, lanes - 1)
			var laser_cols: Array[int] = [h_col]
			if center_c != h_col:
				laser_cols.append(center_c)
			var l_dmg: int = int(round(float(base_dmg) * 1.15))
			for lc in laser_cols:
				for r in range(pmax + 1):
					_arena._create_telegraph_box(r, lc, t_dur, l_dmg, true, e_idx, greys, atk_name, encrypt_flag, false)
			_arena._spawn_enemy_attack_vfx(e, laser_cols, "SWEEP", t_dur)
			_arena.crack_panel(pmax, h_col)
		"mothball":
			var atk_name: String = "DUST VEIL"
			_arena.threat_telegraphed.emit(atk_name, t_dur)
			var c2: int = (h_col + 1) if (h_col + 1 < lanes) else maxi(0, h_col - 1)
			var m_cols: Array[int] = [h_col]
			if c2 != h_col:
				m_cols.append(c2)
			for mc in m_cols:
				for r in range(pmax + 1):
					_arena._create_telegraph_box(r, mc, t_dur, base_dmg, true, e_idx, maxf(greys, 2.0), atk_name, encrypt_flag, false)
			_arena._spawn_enemy_attack_vfx(e, m_cols, "DRAIN", t_dur)
			_arena._place_spike_trap_on_player_grid()
		"nightjar":
			var atk_name: String = "SHADOW ECHO"
			e["echo_cancelled"] = false
			_arena.threat_telegraphed.emit(atk_name, t_dur)
			for r in range(pmax + 1):
				_arena._create_telegraph_box(r, h_col, t_dur, base_dmg, true, e_idx, greys, atk_name, encrypt_flag, false)
			_arena._spawn_enemy_attack_vfx(e, [h_col], "ECHO", t_dur)
			var gen: int = int(_arena._battle_gen)
			_arena._battle_timer(0.75).timeout.connect(func():
				if gen != int(_arena._battle_gen) or not bool(_arena.is_battle_active) or not bool(e.get("alive", false)):
					return
				if float(e.get("frozen_timer", 0.0)) > 0.0 or bool(e.get("echo_cancelled", false)):
					return
				var ec: int = clampi(int(_arena.hero_col), 0, int(_arena.lanes) - 1)
				var echo_dur: float = 0.78
				e["counter_window"] = maxf(float(e.get("counter_window", 0.0)), echo_dur)
				_arena.threat_telegraphed.emit("SHADOW ECHO 2", echo_dur)
				SoundManager.play_trojan_alarm()
				_arena.spawn_floating_text(_arena.grid_to_world_3d(int(_arena.hero_row), ec) + Vector3(0.0, 2.2, 0.0), "SHADOW ECHO!", Color(0.58, 0.78, 1.0), true)
				for r in range(int(_arena.player_max_row) + 1):
					_arena._create_telegraph_box(r, ec, echo_dur, base_dmg, true, e_idx, greys, "SHADOW ECHO 2", encrypt_flag, false)
				_arena._spawn_enemy_attack_vfx(e, [ec], "ECHO", echo_dur)
			)
		"lacuna":
			var atk_name: String = "MEMORY RIFT"
			_arena.threat_telegraphed.emit(atk_name, t_dur)
			var seen: Dictionary = {}
			for c in range(lanes):
				var rk: String = "%d_%d" % [h_row, c]
				if not seen.has(rk):
					seen[rk] = true
					_arena._create_telegraph_box(h_row, c, t_dur, base_dmg, true, e_idx, maxf(greys, 2.0), atk_name, encrypt_flag, true)
			for r in range(pmax + 1):
				var ck: String = "%d_%d" % [r, h_col]
				if not seen.has(ck):
					seen[ck] = true
					_arena._create_telegraph_box(r, h_col, t_dur, base_dmg, true, e_idx, maxf(greys, 2.0), atk_name, encrypt_flag, true)
			_arena._spawn_enemy_attack_vfx(e, [h_col], "LOCK", t_dur)
			_arena.spawn_floating_text(_arena.grid_to_world_3d(h_row, h_col) + Vector3(0.0, 2.0, 0.0), "◌ MEMORY RIFT!", Color(0.84, 0.56, 1.0), true)
		"undone":
			var atk_name: String = "ARCHIVE COLLAPSE"
			_arena.threat_telegraphed.emit(atk_name, t_dur)
			var pool: Array[Vector2i] = []
			for r in range(pmax + 1):
				for c in range(lanes):
					if not (r == h_row and c == h_col):
						pool.append(Vector2i(r, c))
			pool.shuffle()
			var targets: Array[Vector2i] = [Vector2i(h_row, h_col)]
			for i in range(mini(2, pool.size())):
				targets.append(pool[i])
			var c_dmg: int = int(round(float(base_dmg) * 1.15))
			for cell in targets:
				_arena._create_telegraph_box(cell.x, cell.y, t_dur, c_dmg, true, e_idx, greys, atk_name, encrypt_flag, false)
			_arena._spawn_enemy_attack_vfx(e, [h_col], "SWEEP", t_dur)
			var gen_u: int = int(_arena._battle_gen)
			_arena._battle_timer(t_dur + 0.05).timeout.connect(func():
				if gen_u != int(_arena._battle_gen) or not bool(_arena.is_battle_active):
					return
				for cell in targets:
					_arena.crack_panel(cell.x, cell.y)
			)

func _do_standard_sweep(e: Dictionary, h_col: int, lanes: int, pmax: int, t_dur: float, base_dmg: int, e_idx: int, e_name: String, greys: float, spr: AnimatedSprite3D, encrypt_flag: bool) -> void:
	var sweep_name: String = "%s SWEEP" % e_name
	e["counter_window"] = t_dur
	_arena.threat_telegraphed.emit(sweep_name, t_dur)
	if is_instance_valid(spr):
		spr.play("attack")
		_arena._battle_timer(0.45).timeout.connect(func():
			if is_instance_valid(spr) and bool(e.get("alive", false)):
				spr.play("idle")
		)
	var c2: int = (h_col + 1) if (h_col + 1 < lanes) else maxi(0, h_col - 1)
	var sweep_cols: Array[int] = [h_col]
	if c2 != h_col:
		sweep_cols.append(c2)
	for sc in sweep_cols:
		for r in range(pmax + 1):
			_arena._create_telegraph_box(r, sc, t_dur, base_dmg, true, e_idx, greys, sweep_name, encrypt_flag, false)
	_arena._spawn_enemy_attack_vfx(e, sweep_cols, "SWEEP", t_dur)

func _count_alive_enemies() -> int:
	var cnt: int = 0
	var enemies: Array = _arena.enemies
	for e in enemies:
		if bool(e.get("alive", false)):
			cnt += 1
	return cnt

func _pick_free_enemy_tile() -> Vector2i:
	var candidates: Array[Vector2i] = []
	var emin: int = int(_arena.enemy_min_row)
	var rows: int = int(_arena.rows)
	var lanes: int = int(_arena.lanes)
	var enemies: Array = _arena.enemies
	for r in range(emin, rows):
		for c in range(lanes):
			if not bool(_arena.is_panel_walkable(r, c)):
				continue
			var occupied: bool = false
			for e in enemies:
				if bool(e.get("alive", false)) and int(e.get("row", -1)) == r and int(e.get("col", -1)) == c:
					occupied = true
					break
			if not occupied:
				candidates.append(Vector2i(r, c))
	if candidates.is_empty():
		return Vector2i(-1, -1)
	return candidates[randi() % candidates.size()]
