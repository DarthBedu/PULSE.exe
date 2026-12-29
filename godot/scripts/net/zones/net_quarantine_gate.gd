extends NetZoneBase
class_name NetQuarantineGateZone

## Sculpted multi-elevation Quarantine Firewall Outpost between Net 2.0 and the Old Net:
## - South Arrival Deck (y = 0.0) hosting return portal & Sentinel NPC
## - Raised North Gate Bastion (y = +0.55) with grand central steps up to Quarantine Gate
## - Recessed West Sensor Trench & East Cache Trench (y = -0.35) reached via side stairs
## All baffles, laser posts, and abyss piers dither-fade cleanly around the camera sightline.

const Y_TRENCH: float = -0.35
const Y_MAIN: float = 0.0
const Y_DAIS: float = 0.55

const TILE_QUARANTINE_RUST: Texture2D = preload("res://assets/sprites/net/tiles/tile_quarantine_rust.png")
const TILE_TRANSIT_COBALT: Texture2D = preload("res://assets/sprites/net/tiles/tile_transit_cobalt.png")
const QUARANTINE_GATE_TEX: Texture2D = preload("res://assets/sprites/net/quarantine_gate.png")
const SERVER_PILLAR_TEX: Texture2D = preload("res://assets/sprites/net/server_pillar.png")
const CYBER_LAMP_TEX: Texture2D = preload("res://assets/sprites/net/cyber_lamp.png")
const HOVER_DRONE_TEX: Texture2D = preload("res://assets/sprites/net/hover_drone.png")
const ROGUE_VIRUS_TEX: Texture2D = preload("res://assets/sprites/net/rogue_virus.png")
const NPC_SENTINEL_TEX: Texture2D = preload("res://assets/sprites/net/ow_chars/ow_sentinel.png")
const MYSTERY_DATA_GOLD_TEX: Texture2D = preload("res://assets/sprites/net/mystery_data_gold.png")
const MYSTERY_DATA_ECHO_TEX: Texture2D = preload("res://assets/sprites/net/mystery_data_echo.png")
const RELAY_SWITCH_TEX: Texture2D = preload("res://assets/sprites/net/prop_relay_switch.png")
const ROAMING_VIRUS_SCRIPT: Script = preload("res://scripts/net/net_roaming_virus.gd")
const LASER_PULSE_SCRIPT: Script = preload("res://scripts/net/net_laser_pulse.gd")
const EAST_BARRIER_RECT: Rect2 = Rect2(4.2, -1.0, 3.2, 0.8)

var _east_barrier_root: Node3D = null
var _sensor_sign: Label3D = null
var _dmz_sign: Label3D = null

func _on_enter_zone() -> void:
	var bounds := Vector2(7.4, 6.4)
	set_zone_atmosphere("quarantine")
	set_room_theme(Color.WHITE, bounds, TILE_QUARANTINE_RUST, 1.0, Vector2(16.0, 14.0), Color(1.0, 0.50, 0.25), NetPalette.GOLD_LIGHT)
	NetTerrainBuilder.hide_flat_base_floor(self)
	set_player_spawn(Vector3(0.0, Y_MAIN, 5.2))

	spawn_cyberspace_abyss(Color(1.0, 0.48, 0.28), "quarantine")
	_build_sculpted_terrain()
	NetExplorationService.spawn_zone_hidden_caches(self, _node_id)

	# Central reinforced transit spine
	spawn_surface_patch("FirewallSpine", Vector2(0.0, 2.3), Vector2(2.0, 7.6), TILE_TRANSIT_COBALT, Y_MAIN + 0.008, Color(0.95, 0.72, 0.65))
	spawn_speed_lane("FirewallPath", Vector2(0.0, 4.8), Vector2(0.0, 0.2), 1.15, Color(1.0, 0.52, 0.25), 1.45)
	spawn_ambient_motes("GateMotes", Vector3(0.0, Y_DAIS + 0.35, -4.4), Color(1.0, 0.55, 0.25), 12, 0.9)

	# Partition baffles with camera sightline dither fade
	var wmat := create_pixel_trim_material(Color("#331D22"), Color("#63383B"), Color(1.0, 0.48, 0.25), 0.16, 40.0, true)
	var p := get_player_node()
	if p and p.has_method("register_floor_shader_material"):
		p.register_floor_shader_material(wmat)
	for i_spec in [
		[Rect2(-4.1, -5.8, 0.65, 5.8), "WestBaffle"],
		[Rect2(3.45, -5.8, 0.65, 5.8), "EastBaffle"]
	]:
		var r: Rect2 = i_spec[0]
		var b := spawn_prop_box(str(i_spec[1]), Vector3(r.position.x + r.size.x * 0.5, Y_TRENCH, r.position.y + r.size.y * 0.5), Vector3(r.size.x, 1.85, r.size.y), Color("#331D22"))
		b.material_override = wmat
		register_rect_obstacle(r)

	# North Quarantine Gate crowning the elevated Bastion Dais
	var fw_open := int(StoryManager.get_subchapter_progress(2).get("cleared", 0)) >= 6 or StoryManager.get_chapter() >= 3
	var gate_action := "TO ARCHIVE 01" if fw_open else "SCAN ARCHIVE"
	spawn_iso_building("firewall_gate", "QUARANTINE GATE", gate_action, Vector3(0.0, Y_DAIS, -5.2), Color(1.0, 0.52, 0.25), QUARANTINE_GATE_TEX, 3.15, Vector2(1.0, 0.5), 2.35)
	spawn_point_light("GateLight", Vector3(0.0, Y_DAIS + 2.1, -3.8), Color(1.0, 0.45, 0.25), 1.9, 6.4)
	spawn_floor_glow_pool("GlowGate", Vector3(0.0, Y_DAIS, -5.2), Color(1.0, 0.48, 0.25), 2.2, 0.30)
	spawn_status_sign("FirewallStatusSign", Vector3(0.0, Y_DAIS + 3.35, -5.2), "ARCHIVE LINK OPEN" if fw_open else "FIREWALL ACTIVE", NetPalette.TEAL_LIGHT if fw_open else Color(1.0, 0.52, 0.25))

	spawn_floor_portal("fw_to_home", "RETURN → HOME BASE", "TO HOME BASE", Vector3(0.0, Y_MAIN, 5.4), "net_2_0_home", Vector3(0.0, 0.55, -7.2), NetPalette.TEAL_LIGHT)
	spawn_floor_portal("fw_to_dmz", "NO MAN'S LAND (DMZ)", "ENTER DMZ", Vector3(2.4, Y_MAIN, 0.4), "net_dmz", Vector3(0.0, 0.0, 5.2), Color(1.0, 0.42, 0.25))
	var dmz_open: bool = bool(Global.p2.get("ch2_2_sentinel_briefed", false)) or int(StoryManager.get_subchapter_progress(2).get("cleared", 0)) >= 2 or StoryManager.get_chapter() >= 3
	_dmz_sign = spawn_status_sign("DmzPortalSign", Vector3(2.4, Y_MAIN + 1.55, 0.4), "◆ NO MAN'S LAND (DMZ)" if dmz_open else "⊘ DMZ (TALK SENTINEL)", Color(1.0, 0.42, 0.25) if dmz_open else NetPalette.GOLD_LIGHT)

	# West Sensor Switch in sunken trench -> drops East Security Laser Barrier
	var east_open := bool(Global.p2.get("fw_east_barrier_open", false))
	var ta := spawn_walkway_strip("SensorTraceA", Vector2(-5.5, -3.5), Vector2(-5.5, 2.2), 0.30, NetPalette.TEAL_LIGHT)
	if ta:
		ta.position.y = Y_TRENCH + 0.018
	var tb := spawn_walkway_strip("SensorTraceB", Vector2(-3.2, 2.8), Vector2(3.2, 2.8), 0.30, NetPalette.TEAL_LIGHT)
	if tb:
		tb.position.y = Y_MAIN + 0.018
	var tc := spawn_walkway_strip("SensorTraceC", Vector2(5.6, 2.2), Vector2(5.6, -0.6), 0.30, NetPalette.TEAL_LIGHT)
	if tc:
		tc.position.y = Y_TRENCH + 0.018
	spawn_iso_building("fw_sensor_switch", "SENSOR OVERRIDE", "FLIP OVERRIDE", Vector3(-5.5, Y_TRENCH, -3.5), NetPalette.TEAL_LIGHT, RELAY_SWITCH_TEX, 1.45, Vector2(0.5, 0.5), 1.75)
	_sensor_sign = spawn_status_sign("FwSensorSign", Vector3(-5.5, Y_TRENCH + 1.95, -3.5), "⚡ OPEN" if east_open else "OVERRIDE", NetPalette.TEAL_LIGHT if east_open else NetPalette.GOLD_LIGHT)

	# Timed pulsing firewall beam guarding West Sensor Trench (dash through or wait for gap)
	var pulse: Node3D = LASER_PULSE_SCRIPT.new()
	pulse.name = "WestSensorLaserPulse"
	pulse.position = Vector3(-5.55, Y_TRENCH, 0.8)
	add_child(pulse)
	pulse.call("setup", 3.4, true, NetPalette.CRIMSON, 1.8, 1.5, 0.55, 2)

	if not east_open:
		_east_barrier_root = Node3D.new()
		_east_barrier_root.name = "FwEastBarrier"
		add_child(_east_barrier_root)
		var veil := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(2.9, 1.45)
		veil.mesh = q
		var vmat := ShaderMaterial.new()
		vmat.shader = RING_FX_SHADER
		vmat.set_shader_parameter("accent_color", NetPalette.CRIMSON)
		vmat.set_shader_parameter("mode", 2)
		vmat.set_shader_parameter("intensity", 0.78)
		vmat.set_shader_parameter("speed", 2.4)
		veil.material_override = vmat
		veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		veil.position = Vector3(5.75, Y_TRENCH + 0.78, -0.6)
		_east_barrier_root.add_child(veil)

		var emit_mat := create_pixel_trim_material(Color("#331D22"), Color("#63383B"), NetPalette.CRIMSON, 0.25, 40.0, true)
		if p and p.has_method("register_floor_shader_material"):
			p.register_floor_shader_material(emit_mat)
		var cap_mat := StandardMaterial3D.new()
		cap_mat.albedo_color = NetPalette.CRIMSON.darkened(0.15)
		cap_mat.emission_enabled = true
		cap_mat.emission = NetPalette.CRIMSON
		cap_mat.emission_energy_multiplier = 0.85
		for ex in [4.32, 7.18]:
			var post := MeshInstance3D.new()
			var pm := BoxMesh.new()
			pm.size = Vector3(0.22, 1.45, 0.22)
			post.mesh = pm
			post.material_override = emit_mat
			post.position = Vector3(ex, Y_TRENCH + 0.725, -0.6)
			_east_barrier_root.add_child(post)
			var collar := MeshInstance3D.new()
			var colm := BoxMesh.new()
			colm.size = Vector3(0.28, 0.08, 0.28)
			collar.mesh = colm
			collar.material_override = emit_mat
			collar.position = Vector3(ex, Y_TRENCH + 1.49, -0.6)
			_east_barrier_root.add_child(collar)
			var lens := MeshInstance3D.new()
			var lm := BoxMesh.new()
			lm.size = Vector3(0.14, 0.06, 0.14)
			lens.mesh = lm
			lens.material_override = cap_mat
			lens.position = Vector3(ex, Y_TRENCH + 1.54, -0.6)
			_east_barrier_root.add_child(lens)
		register_rect_obstacle(EAST_BARRIER_RECT)

	if not bool(Global.p2.get("gold_md_quarantine_cache", false)):
		spawn_mystery_data("gold_md_quarantine_cache", "GOLD MYSTERY DATA", Vector3(5.8, Y_TRENCH, -4.4), MYSTERY_DATA_GOLD_TEX, NetPalette.GOLD_LIGHT)

	# Per-visit respawning Klaxon Sentry (West Trench) — matches Klaxon battle sprite!
	var cleared_sentry: bool = _net_tab != null and _net_tab.has_method("is_visit_enemy_cleared") and bool(_net_tab.call("is_visit_enemy_cleared", _node_id, "fw_sentry_patrol"))
	if not cleared_sentry:
		var rv: Node3D = ROAMING_VIRUS_SCRIPT.new()
		add_child(rv)
		rv.call("setup", "fw_sentry_patrol", "KLAXON SENTRY (LV 7)", [
			Vector3(-5.8, Y_TRENCH, 3.2), Vector3(-5.8, Y_TRENCH, -1.2)
		], {
			"id": "fw_sentry_patrol",
			"area": "task",
			"arena_theme": "firewall",
			"name": "FIREWALL // KLAXON SENTRY",
			"enemies": [["klaxon", 4, 0], ["blotch", 5, 2]],
			"traps": {"1,1": "overclock", "2,0": "spike"},
			"reward": "Spread",
			"tokens": 60,
			"exp": 195
		}, Color(1.0, 0.42, 0.25), 1.45)
		rv.connect("engaged", _on_roaming_engaged)

	# Per-visit respawning Tank Guard (East Trench) — matches TankVirus battle sprite!
	var cleared_tank: bool = _net_tab != null and _net_tab.has_method("is_visit_enemy_cleared") and bool(_net_tab.call("is_visit_enemy_cleared", _node_id, "fw_east_tank"))
	if not cleared_tank:
		var rt: Node3D = ROAMING_VIRUS_SCRIPT.new()
		add_child(rt)
		rt.call("setup", "fw_east_tank", "TANK GUARD (LV 8)", [
			Vector3(5.6, Y_TRENCH, 1.2), Vector3(5.6, Y_TRENCH, 4.4)
		], {
			"id": "fw_east_tank",
			"area": "task",
			"arena_theme": "firewall",
			"name": "FIREWALL // TANK GUARD",
			"enemies": [["tank", 4, 1], ["drone", 5, 0]],
			"traps": {"1,0": "lava", "1,2": "spike"},
			"reward": "Breaker",
			"tokens": 70,
			"exp": 215
		}, Color(1.0, 0.56, 0.30), 1.25, 1.05)
		rt.connect("engaged", _on_roaming_engaged)

	for p_pos in [
		Vector3(-2.4, Y_DAIS, -4.6), Vector3(2.4, Y_DAIS, -4.6),
		Vector3(-6.4, Y_TRENCH, 4.8), Vector3(6.4, Y_TRENCH, 4.8)
	]:
		spawn_sprite_prop("ServerPillar", p_pos, SERVER_PILLAR_TEX, 1.75, 0.40, 0.44, true)

	for l_pos in [
		Vector3(-2.2, Y_MAIN, 3.2), Vector3(2.2, Y_MAIN, 3.2),
		Vector3(-2.2, Y_DAIS, -2.4), Vector3(2.2, Y_DAIS, -2.4)
	]:
		spawn_street_lamp(l_pos, CYBER_LAMP_TEX, Color(1.0, 0.55, 0.3), false)

	# Weathered scorch plates and vent grates along arrival deck and trenches
	for spos in [
		Vector3(-1.2, Y_MAIN, 1.2), Vector3(1.5, Y_MAIN, 3.4),
		Vector3(5.6, Y_TRENCH, -2.0), Vector3(-5.8, Y_TRENCH, 0.8)
	]:
		NetDecalBuilder.spawn_decal(self, "scorch", spos, Vector2(1.38, 1.38), randf_range(0.0, 360.0))
	for gpos in [
		Vector3(0.0, Y_MAIN, 4.0), Vector3(-5.4, Y_TRENCH, 3.6), Vector3(5.4, Y_TRENCH, 3.2)
	]:
		NetDecalBuilder.spawn_decal(self, "grate", gpos, Vector2(0.82, 0.82), 0.0)

	spawn_quest_npc("sentinel", "SENTINEL", NPC_SENTINEL_TEX, 1.08, [Vector3(-2.4, Y_MAIN, 1.0)], NetDialogueDB.get_npc_chatter("sentinel"), Color(1.0, 0.65, 0.35))

	spawn_npc("FirewallDrone", HOVER_DRONE_TEX, 0.70, [
		Vector3(-2.6, Y_MAIN + 0.95, 0.4),
		Vector3(2.6, Y_MAIN + 0.95, 0.4),
		Vector3(2.6, Y_MAIN + 0.95, 3.6),
		Vector3(-2.6, Y_MAIN + 0.95, 3.6)
	], NetDialogueDB.get_npc_chatter("drone_firewall"), Color(1.0, 0.55, 0.25), 1.55, true)

	_spawn_gate_quest_nodes()
	if not QuestManager.quest_changed.is_connected(_on_gate_quest_changed):
		QuestManager.quest_changed.connect(_on_gate_quest_changed)

func _build_sculpted_terrain() -> void:
	# 1. South Arrival Deck (y = 0.0)
	var arrival_openings: Array[Rect2] = [
		Rect2(-1.4, -1.8, 2.8, 1.2),
		Rect2(-4.4, 1.8, 1.0, 2.0),
		Rect2(3.4, 1.8, 1.0, 2.0)
	]
	NetTerrainBuilder.spawn_sculpted_deck(
		self, "ArrivalDeck", Vector2(0.0, 2.3), Vector2(7.2, 8.2), Y_MAIN, 0.90,
		TILE_QUARANTINE_RUST, Color("#593332"), Color(1.0, 0.50, 0.25), "FW", Color.WHITE,
		{"north": [Vector2(-1.4, 1.4)], "west": [Vector2(1.8, 3.8)], "east": [Vector2(1.8, 3.8)]}
	)
	NetTerrainBuilder.spawn_retaining_ledge_collisions(self, Rect2(-3.6, -1.8, 7.2, 8.2), ["west", "east"], arrival_openings)

	# 2. Raised North Gate Bastion (y = +0.55)
	var bastion_openings: Array[Rect2] = [Rect2(-1.4, -1.8, 2.8, 1.2)]
	NetTerrainBuilder.spawn_sculpted_deck(
		self, "GateBastion", Vector2(0.0, -4.1), Vector2(7.2, 4.6), Y_DAIS, 1.45,
		TILE_QUARANTINE_RUST, Color("#6E3E3B"), NetPalette.GOLD_LIGHT, "GATE", Color(1.0, 0.95, 0.92),
		{"south": [Vector2(-1.4, 1.4)]}
	)
	NetTerrainBuilder.spawn_retaining_ledge_collisions(self, Rect2(-3.6, -6.4, 7.2, 4.6), ["south", "west", "east"], bastion_openings)

	# 3. Recessed West Sensor Trench & East Cache Trench (y = -0.35)
	NetTerrainBuilder.spawn_sculpted_deck(
		self, "WestSensorTrench", Vector2(-5.55, 0.0), Vector2(3.9, 11.6), Y_TRENCH, 0.65,
		TILE_QUARANTINE_RUST, Color("#4A2929"), NetPalette.TEAL_LIGHT, "FW-W", Color(0.84, 0.88, 0.94),
		{"east": [Vector2(1.8, 3.8)]}
	)
	NetTerrainBuilder.spawn_sculpted_deck(
		self, "EastCacheTrench", Vector2(5.55, 0.0), Vector2(3.9, 11.6), Y_TRENCH, 0.65,
		TILE_QUARANTINE_RUST, Color("#4A2929"), Color(1.0, 0.42, 0.25), "FW-E", Color(0.92, 0.82, 0.82),
		{"west": [Vector2(1.8, 3.8)]}
	)

	# 4. Register stairs LAST so height priority resolves cleanly
	spawn_walkable_stairs("BastionStairs", Rect2(-1.4, -1.8, 2.8, 1.4), Y_DAIS, Y_MAIN, "z", 4, Color(1.0, 0.52, 0.25), Color("#4A2929"))
	spawn_walkable_stairs("WestTrenchStairs", Rect2(-4.4, 1.8, 1.0, 2.0), Y_TRENCH, Y_MAIN, "x", 3, NetPalette.TEAL_LIGHT, Color("#4A2929"))
	spawn_walkable_stairs("EastTrenchStairs", Rect2(3.4, 1.8, 1.0, 2.0), Y_MAIN, Y_TRENCH, "x", 3, Color(1.0, 0.48, 0.25), Color("#4A2929"))

	NetTerrainBuilder.spawn_corner_buttresses(self, [
		Vector3(-7.5, Y_TRENCH, -5.8),
		Vector3(-7.5, Y_TRENCH, 5.8),
		Vector3(-3.6, Y_DAIS, -6.4),
		Vector3(3.6, Y_DAIS, -6.4),
		Vector3(7.5, Y_TRENCH, -5.8),
		Vector3(7.5, Y_TRENCH, 5.8)
	], 1.7, Color("#331D22"), Color(1.0, 0.50, 0.25))

func _on_roaming_engaged(_vid: String, cfg: Dictionary) -> void:
	NetInteractionHandler.trigger_net_battle(self, _net_tab, cfg)

func _on_gate_quest_changed(_qid: String = "") -> void:
	if is_instance_valid(self):
		_spawn_gate_quest_nodes()

func _spawn_gate_quest_nodes() -> void:
	var hex_spots: Array = []
	if not NetInteractionHandler.is_qspot_collected("hex_coil_fw"):
		hex_spots.append({"title": "OVERCLOCK COIL (FW)", "action": "PICK UP COIL", "pos": Vector3(6.2, Y_TRENCH, -2.4), "color": NetPalette.COBALT_LIGHT, "tex": MYSTERY_DATA_GOLD_TEX, "height": 0.48, "spot_key": "hex_coil_fw"})
	var prisma_spots: Array = []
	if not NetInteractionHandler.is_qspot_collected("prisma_swatch_fw"):
		prisma_spots.append({"title": "DUSK SWATCH (FIREWALL)", "action": "SCAN SWATCH", "pos": Vector3(-6.2, Y_TRENCH, 3.8), "color": NetPalette.CORAL_LIGHT, "tex": MYSTERY_DATA_ECHO_TEX, "height": 0.48, "spot_key": "prisma_swatch_fw"})

	spawn_quest_collectibles({
		"echo_frag_gate": [
			{"title": "ECHO FRAGMENT (GATE)", "action": "COLLECT ECHO", "pos": Vector3(5.8, Y_TRENCH, 2.8), "color": Color(0.4, 0.95, 1.0), "tex": MYSTERY_DATA_ECHO_TEX, "height": 0.52}
		],
		"hex_coil": hex_spots,
		"prisma_swatch": prisma_spots
	})
	if QuestManager.get_state("drone_down") == "active" and get_node_or_null("q_drone_down_node") == null:
		var drone_tex: Texture2D = BnAtlas.get_texture("v_drone")
		spawn_interactable("q_drone_down_node", "DRONE SQUAD (LV 7)", "PURGE DRONES", Vector3(5.6, Y_TRENCH, 4.4), Color(1.0, 0.30, 0.48), drone_tex if drone_tex else ROGUE_VIRUS_TEX, 0.90, 0.45, 0.42)

func on_battle_returned(battle_id: String, victory: bool) -> void:
	if victory and battle_id == "ch2_3_firewall_breach":
		StoryManager.mark_subchapter_cleared(2, 6)
		DialogueManager.play("ch2_3_post_breach", func():
			UIManager.show_toast("★ Old Net Archive 01 Unlocked on Node Map!")
		)
	elif victory and battle_id == "q_drone_down_battle":
		UIManager.show_toast("✦ Corrupted Drones Purged! Report to Sentinel.")
		var dn := get_node_or_null("q_drone_down_node")
		if dn:
			dn.queue_free()
	elif victory and (battle_id == "fw_sentry_patrol" or battle_id == "fw_east_tank"):
		var vn := get_node_or_null("Virus_" + battle_id)
		if vn:
			vn.queue_free()
		UIManager.show_toast("✦ Quarantine patrol cleared! Re-enter zone to hunt again.")

func refresh_hub_signs() -> void:
	if _dmz_sign and is_instance_valid(_dmz_sign):
		var dmz_open: bool = bool(Global.p2.get("ch2_2_sentinel_briefed", false)) or int(StoryManager.get_subchapter_progress(2).get("cleared", 0)) >= 2 or StoryManager.get_chapter() >= 3
		_dmz_sign.text = "◆ NO MAN'S LAND (DMZ)" if dmz_open else "⊘ DMZ (TALK SENTINEL)"
		_dmz_sign.modulate = Color(1.0, 0.42, 0.25) if dmz_open else NetPalette.GOLD_LIGHT

func on_interact(interact_id: String) -> void:
	if interact_id == "fw_to_dmz" or interact_id == "portal:fw_to_dmz":
		if StoryManager.get_chapter() == 2 and StoryManager.get_active_subchapter(2) <= 2 and not bool(Global.p2.get("ch2_2_sentinel_briefed", false)):
			SoundManager.play_cancel()
			UIManager.show_toast("⊘ Speak with Sentinel first before entering No Man's Land (DMZ)!")
			return
		if _net_tab and _net_tab.has_method("change_floor"):
			_net_tab.change_floor("net_dmz", Vector3(0.0, 0.0, 5.2))
		return
	if interact_id == "fw_sensor_switch":
		if bool(Global.p2.get("fw_east_barrier_open", false)):
			UIManager.show_toast("⚡ East Firewall Barrier is already open.")
			return
		Global.p2["fw_east_barrier_open"] = true
		SaveManager.save_game()
		SoundManager.play_prompt_ready()
		spawn_collect_burst(Vector3(-5.5, Y_TRENCH, -3.5), NetPalette.TEAL_LIGHT, "⚡ BARRIER DOWN!")
		if _sensor_sign and is_instance_valid(_sensor_sign):
			_sensor_sign.text = "⚡ OPEN"
			_sensor_sign.modulate = NetPalette.TEAL_LIGHT
		if _east_barrier_root and is_instance_valid(_east_barrier_root):
			var br := _east_barrier_root
			_east_barrier_root = null
			if _net_tab and _net_tab.has_method("set_camera_focus"):
				_net_tab.set_camera_focus(Vector3(5.75, Y_TRENCH, -0.6), true)
			var tw := create_tween()
			tw.tween_property(br, "scale:y", 0.02, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback(func():
				if is_instance_valid(br):
					br.queue_free()
			)
			tw.tween_interval(0.55)
			tw.tween_callback(func():
				if is_instance_valid(_net_tab) and _net_tab.has_method("set_camera_focus"):
					_net_tab.set_camera_focus(Vector3.ZERO, false)
			)
		unregister_rect_obstacle(EAST_BARRIER_RECT)
		NetInteractionHandler.award_discovery_exp("fw_sensor_switch", 60, "Firewall Override Dropped")
		UIManager.show_toast("⚡ East Firewall Barrier dropped! Secret cache unsealed.")
		return
	NetInteractionHandler.handle_common_interaction(self, _net_tab, interact_id)
