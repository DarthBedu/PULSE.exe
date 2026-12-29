extends NetZoneBase
class_name NetB1UndercroftZone

## Sculpted multi-elevation B1 Service Undercroft exploration dungeon beneath Net 2.0 Home Base:
## - Raised South Entry Landing (y = +0.45) overlooking the central trench
## - Central Service Spine & North Gate Bay (y = 0.0) with coolant drainage trenches & grating bridge
## - Sunken West Cooling Sump (y = -0.50) housing Gate Bypass Switch, Pixel, & Rogue Packet patrol
## - Raised East Security Vault (y = +0.50) housing Alpha Sentinel, Vault Gold Data, & East Shortcut
## Foreground SE abyss piers are capped below the deck and all walls/posts dither-fade cleanly.

const Y_SOUTH: float = 0.45
const Y_SPINE: float = 0.0
const Y_WEST: float = -0.50
const Y_EAST: float = 0.50

const TILE_UNDERCROFT_SLATE: Texture2D = preload("res://assets/sprites/net/tiles/tile_undercroft_slate.png")
const TILE_TRANSIT_COBALT: Texture2D = preload("res://assets/sprites/net/tiles/tile_transit_cobalt.png")
const SERVER_PILLAR_TEX: Texture2D = preload("res://assets/sprites/net/server_pillar.png")
const CYBER_LAMP_TEX: Texture2D = preload("res://assets/sprites/net/cyber_lamp.png")
const HOVER_DRONE_TEX: Texture2D = preload("res://assets/sprites/net/hover_drone.png")
const SUPPLY_CRATE_TEX: Texture2D = preload("res://assets/sprites/net/supply_crate.png")
const PIXEL_PET_TEX: Texture2D = preload("res://assets/sprites/net/pixel_pet.png")
const MYSTERY_DATA_TEX: Texture2D = preload("res://assets/sprites/net/mystery_data.png")
const MYSTERY_DATA_GOLD_TEX: Texture2D = preload("res://assets/sprites/net/mystery_data_gold.png")
const MYSTERY_DATA_ECHO_TEX: Texture2D = preload("res://assets/sprites/net/mystery_data_echo.png")
const RELAY_SWITCH_TEX: Texture2D = preload("res://assets/sprites/net/prop_relay_switch.png")
const SERVICE_HATCH_TEX: Texture2D = preload("res://assets/sprites/net/prop_service_hatch.png")
const ROAMING_VIRUS_SCRIPT: Script = preload("res://scripts/net/net_roaming_virus.gd")
const LASER_GATE_RECT: Rect2 = Rect2(-3.6, -4.6, 7.2, 0.8)

var _laser_gate_root: Node3D = null
var _switch_sign: Label3D = null
var _shortcut_sign: Label3D = null

func _on_enter_zone() -> void:
	var bounds := Vector2(11.4, 9.4)
	set_zone_atmosphere("undercroft")
	set_room_theme(Color(0.92, 0.94, 1.0, 1.0), bounds, TILE_UNDERCROFT_SLATE, 1.0, Vector2(24.0, 20.0), NetPalette.GOLD_MID, NetPalette.TEAL_LIGHT)
	NetTerrainBuilder.hide_flat_base_floor(self)
	set_player_spawn(Vector3(0.0, Y_SOUTH, 6.2))

	spawn_cyberspace_abyss(NetPalette.GOLD_MID, "undercroft")
	_build_sculpted_terrain()
	_paint_corridors()
	_build_interior_walls()
	_build_portals_and_shortcut()
	_build_switch_puzzle_and_gate()
	_spawn_dressing_and_lights()
	_spawn_roaming_viruses()
	_spawn_secrets_and_daily_md()
	_spawn_b1_quest_nodes()
	NetExplorationService.spawn_zone_hidden_caches(self, _node_id)

	if not QuestManager.quest_changed.is_connected(_on_b1_quest_changed):
		QuestManager.quest_changed.connect(_on_b1_quest_changed)

func _build_sculpted_terrain() -> void:
	# 1. Central Service Spine & North Gate Bay (y = 0.0)
	NetTerrainBuilder.spawn_sculpted_deck(
		self, "CentralSpine", Vector2(0.0, -2.2), Vector2(8.8, 14.4), Y_SPINE, 0.95,
		TILE_UNDERCROFT_SLATE, NetPalette.SLATE_LIGHT, NetPalette.GOLD_MID, "B1", Color(0.92, 0.94, 1.0),
		{"south": "open", "west": [Vector2(-2.0, 0.4)], "east": [Vector2(-1.4, 1.0)]}
	)

	# 2. Raised South Entry Landing (y = +0.45) overlooking the central spine
	var south_openings: Array[Rect2] = [
		Rect2(-1.6, 4.4, 3.2, 1.0),
		Rect2(-4.4, 5.2, 0.8, 2.4),
		Rect2(3.6, 5.2, 0.8, 2.4)
	]
	NetTerrainBuilder.spawn_sculpted_deck(
		self, "SouthEntryLanding", Vector2(0.0, 7.2), Vector2(8.8, 4.4), Y_SOUTH, 1.25,
		TILE_TRANSIT_COBALT, NetPalette.SLATE_LIGHT, NetPalette.GOLD_LIGHT, "B1", Color(0.88, 0.90, 0.98),
		{"north": [Vector2(-1.6, 1.6)], "west": [Vector2(5.2, 7.6)], "east": [Vector2(5.2, 7.6)]}
	)
	NetTerrainBuilder.spawn_retaining_ledge_collisions(self, Rect2(-4.4, 5.0, 8.8, 4.4), ["north"], south_openings)

	# 3. Sunken West Cooling Sump (y = -0.50)
	NetTerrainBuilder.spawn_sculpted_deck(
		self, "WestCoolingSump", Vector2(-7.9, -0.6), Vector2(7.0, 17.2), Y_WEST, 0.72,
		TILE_UNDERCROFT_SLATE, NetPalette.SLATE_MID, NetPalette.TEAL_LIGHT, "B1-W", Color(0.80, 0.88, 0.96),
		{"east": [Vector2(-2.0, 0.4), Vector2(5.2, 7.6)]}
	)

	# 4. Raised East Security Vault (y = +0.50)
	NetTerrainBuilder.spawn_sculpted_deck(
		self, "EastSecurityVault", Vector2(7.9, -0.4), Vector2(7.0, 17.6), Y_EAST, 1.35,
		TILE_UNDERCROFT_SLATE, NetPalette.SLATE_LIGHT, NetPalette.CRIMSON, "B1-E", Color(0.95, 0.86, 0.90),
		{"west": [Vector2(-1.4, 1.0), Vector2(5.2, 7.6)]}
	)

	# 5. Recessed coolant drainage trenches flanking the central bridge on spine (y = 0.0)
	NetTerrainBuilder.spawn_recessed_channel(
		self, "CoolantTrenchL", Vector2(-2.8, -2.6), Vector2(2.4, 1.0), -0.45, Y_SPINE,
		NetPalette.TEAL_LIGHT, NetPalette.SLATE_LIGHT, true
	)
	NetTerrainBuilder.spawn_recessed_channel(
		self, "CoolantTrenchR", Vector2(2.8, -2.6), Vector2(2.4, 1.0), -0.45, Y_SPINE,
		NetPalette.TEAL_LIGHT, NetPalette.SLATE_LIGHT, true
	)
	NetTerrainBuilder.spawn_footbridge(
		self, "SpineGrateBridge", Vector2(0.0, -2.6), Vector2(3.2, 1.25), Y_SPINE, "z",
		NetPalette.SLATE_MID, NetPalette.GOLD_MID, "B1"
	)

	# 6. Register staircases LAST for clean priority
	spawn_walkable_stairs("SouthEntryStairs", Rect2(-1.6, 3.8, 3.2, 1.2), Y_SPINE, Y_SOUTH, "z", 4, NetPalette.GOLD_LIGHT, NetPalette.SLATE_MID)
	spawn_walkable_stairs("WestDoorStairS", Rect2(-5.8, 5.2, 1.4, 2.4), Y_WEST, Y_SOUTH, "x", 5, NetPalette.TEAL_LIGHT, NetPalette.SLATE_MID)
	spawn_walkable_stairs("WestDoorStairN", Rect2(-5.4, -2.0, 1.2, 2.4), Y_WEST, Y_SPINE, "x", 4, NetPalette.TEAL_LIGHT, NetPalette.SLATE_MID)
	spawn_walkable_stairs("EastDoorStairS", Rect2(4.0, 5.2, 0.8, 2.4), Y_SOUTH, Y_EAST, "x", 2, NetPalette.CRIMSON, NetPalette.SLATE_MID)
	spawn_walkable_stairs("EastDoorStairN", Rect2(4.0, -1.4, 1.4, 2.4), Y_SPINE, Y_EAST, "x", 4, NetPalette.CRIMSON, NetPalette.SLATE_MID)

	NetTerrainBuilder.spawn_corner_buttresses(self, [
		Vector3(-11.4, Y_WEST, -9.2),
		Vector3(-11.4, Y_WEST, 8.0),
		Vector3(-4.4, Y_SOUTH, 9.4),
		Vector3(4.4, Y_SOUTH, 9.4),
		Vector3(11.4, Y_EAST, -9.2),
		Vector3(11.4, Y_EAST, 8.4)
	], 1.8, NetPalette.SLATE_DARK, NetPalette.GOLD_MID)

func _paint_corridors() -> void:
	spawn_surface_patch("SpineFloor", Vector2(0.0, -2.2), Vector2(3.0, 12.2), TILE_TRANSIT_COBALT, Y_SPINE + 0.008, Color(0.82, 0.85, 0.95))
	# Glowing teal conduit trace routed from West Cooling Sump switch up to North Laser Gate
	var c_w := spawn_walkway_strip("ConduitWestA", Vector2(-6.5, -6.5), Vector2(-6.5, -0.8), 0.34, NetPalette.TEAL_LIGHT)
	if c_w:
		c_w.position.y = Y_WEST + 0.018
	var c_n := spawn_walkway_strip("ConduitNorth", Vector2(-2.4, -0.8), Vector2(-2.4, -4.2), 0.34, NetPalette.TEAL_LIGHT)
	if c_n:
		c_n.position.y = Y_SPINE + 0.018
	var c_x := spawn_walkway_strip("ConduitCross", Vector2(-2.4, -4.2), Vector2(0.0, -4.2), 0.34, NetPalette.TEAL_LIGHT)
	if c_x:
		c_x.position.y = Y_SPINE + 0.018
	# Entry speed strip + wayfinder guide clearly aligned on South Entry Landing
	var e_lane := spawn_speed_lane("EntrySpine", Vector2(0.0, 7.6), Vector2(0.0, 5.2), 1.15, NetPalette.GOLD_MID, 1.4)
	if e_lane:
		e_lane.position.y = Y_SOUTH + 0.018
	var e_guide := spawn_walkway_strip("EntryToWestGuide", Vector2(-0.8, 6.4), Vector2(-4.2, 6.4), 0.34, NetPalette.TEAL_LIGHT)
	if e_guide:
		e_guide.position.y = Y_SOUTH + 0.018
	spawn_status_sign("B1WayfinderSign", Vector3(-1.4, Y_SOUTH + 0.55, 6.7), "← WEST: SWITCH", NetPalette.TEAL_LIGHT)

func _build_interior_walls() -> void:
	var wall_specs := [
		# West partition dividing West Sump from Spine/South Entry
		[Rect2(-4.4, -9.2, 0.7, 7.0), Y_SPINE, 1.35],
		[Rect2(-4.4, 0.6, 0.7, 4.4), Y_SPINE, 1.35],
		# East partition dividing East Vault from Spine/South Entry
		[Rect2(3.7, -9.2, 0.7, 7.6), Y_EAST, 1.25],
		[Rect2(3.7, 1.2, 0.7, 3.8), Y_EAST, 1.25],
		# Inner West baffle behind Crate A & Pixel
		[Rect2(-11.3, -2.0, 4.0, 0.7), Y_WEST, 1.30],
		# Inner East vault baffle framing Alpha Sentinel
		[Rect2(7.0, -4.8, 4.3, 0.7), Y_EAST, 1.25]
	]
	var wmat := create_pixel_trim_material(NetPalette.SLATE_DARK, NetPalette.SLATE_LIGHT, NetPalette.GOLD_MID, 0.14, 40.0, true)
	var p := get_player_node()
	if p and p.has_method("register_floor_shader_material"):
		p.register_floor_shader_material(wmat)
	for i in range(wall_specs.size()):
		var r: Rect2 = wall_specs[i][0]
		var wy: float = float(wall_specs[i][1])
		var wh: float = float(wall_specs[i][2])
		var cx := r.position.x + r.size.x * 0.5
		var cz := r.position.y + r.size.y * 0.5
		var wbox := spawn_prop_box("B1Wall_%d" % i, Vector3(cx, wy, cz), Vector3(r.size.x, wh, r.size.y), NetPalette.SLATE_DARK)
		wbox.material_override = wmat
		register_rect_obstacle(r)

func _build_portals_and_shortcut() -> void:
	spawn_floor_portal("b1_to_home", "ASCEND → 1F MARKET", "RETURN TO 1F", Vector3(0.0, Y_SOUTH, 8.4), "net_2_0_home", Vector3(-8.2, 0.50, 0.0), NetPalette.GOLD_LIGHT)
	spawn_point_light("LightEntryB1", Vector3(0.0, Y_SOUTH + 2.0, 7.8), NetPalette.GOLD_LIGHT, 1.15, 5.4, 1.75)

	var shortcut_open := bool(Global.p2.get("b1_shortcut_open", false))
	if shortcut_open:
		spawn_floor_portal("b1_shortcut_up", "SHORTCUT → 1F PARK", "TAKE SHORTCUT", Vector3(9.4, Y_EAST, 7.2), "net_2_0_home", Vector3(8.6, 0.0, 7.4), NetPalette.TEAL_LIGHT)
	else:
		var hatch := spawn_interactable("b1_unlock_shortcut", "JAMMED EAST HATCH", "UNLOCK SHORTCUT", Vector3(9.4, Y_EAST, 7.2), NetPalette.TEAL_MID, SERVICE_HATCH_TEX, 1.05, 0.42, 0.45, false, 1.65)
		_shortcut_sign = spawn_status_sign("ShortcutSign", Vector3(9.4, Y_EAST + 1.6, 7.2), "LOCKED", NetPalette.GOLD_MID)
		hatch.set_meta("is_shortcut_hatch", true)

func _build_switch_puzzle_and_gate() -> void:
	var gate_open := bool(Global.p2.get("b1_service_gate_open", false))

	spawn_iso_building("b1_gate_switch", "GATE BYPASS SWITCH", "FLIP SWITCH", Vector3(-6.5, Y_WEST, -6.5), NetPalette.TEAL_LIGHT, RELAY_SWITCH_TEX, 1.45, Vector2(0.5, 0.5), 1.75)
	_switch_sign = spawn_status_sign("B1SwitchSign", Vector3(-6.5, Y_WEST + 1.95, -6.5), "⚡ OPEN" if gate_open else "SWITCH OFF", NetPalette.TEAL_LIGHT if gate_open else NetPalette.GOLD_LIGHT)

	if not gate_open:
		_laser_gate_root = Node3D.new()
		_laser_gate_root.name = "B1LaserBarrier"
		add_child(_laser_gate_root)

		var veil := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(6.4, 1.55)
		veil.mesh = q
		var vmat := ShaderMaterial.new()
		vmat.shader = RING_FX_SHADER
		vmat.set_shader_parameter("accent_color", NetPalette.CRIMSON)
		vmat.set_shader_parameter("mode", 2)
		vmat.set_shader_parameter("intensity", 0.78)
		vmat.set_shader_parameter("speed", 2.4)
		veil.material_override = vmat
		veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		veil.position = Vector3(0.0, Y_SPINE + 0.82, -4.2)
		_laser_gate_root.add_child(veil)

		var emit_mat := create_pixel_trim_material(NetPalette.SLATE_MID, NetPalette.SLATE_LIGHT, NetPalette.CRIMSON, 0.25, 40.0, true)
		var p_fade := get_player_node()
		if p_fade and p_fade.has_method("register_floor_shader_material"):
			p_fade.register_floor_shader_material(emit_mat)
		var cap_mat := StandardMaterial3D.new()
		cap_mat.albedo_color = NetPalette.CRIMSON.darkened(0.15)
		cap_mat.emission_enabled = true
		cap_mat.emission = NetPalette.CRIMSON
		cap_mat.emission_energy_multiplier = 0.85
		for ex in [-3.35, 3.35]:
			var post := MeshInstance3D.new()
			var pm := BoxMesh.new()
			pm.size = Vector3(0.24, 1.55, 0.24)
			post.mesh = pm
			post.material_override = emit_mat
			post.position = Vector3(ex, Y_SPINE + 0.775, -4.2)
			_laser_gate_root.add_child(post)
			var collar := MeshInstance3D.new()
			var colm := BoxMesh.new()
			colm.size = Vector3(0.30, 0.08, 0.30)
			collar.mesh = colm
			collar.material_override = emit_mat
			collar.position = Vector3(ex, Y_SPINE + 1.59, -4.2)
			_laser_gate_root.add_child(collar)
			var lens := MeshInstance3D.new()
			var lm := BoxMesh.new()
			lm.size = Vector3(0.15, 0.06, 0.15)
			lens.mesh = lm
			lens.material_override = cap_mat
			lens.position = Vector3(ex, Y_SPINE + 1.64, -4.2)
			_laser_gate_root.add_child(lens)

		var gate_lbl := spawn_status_sign("B1LaserSign", Vector3(0.0, Y_SPINE + 2.0, -4.2), "⊘ SERVICE GATE", NetPalette.CRIMSON)
		gate_lbl.reparent(_laser_gate_root)
		register_rect_obstacle(LASER_GATE_RECT)

func _spawn_dressing_and_lights() -> void:
	spawn_point_light("LightWestBay", Vector3(-8.2, Y_WEST + 2.2, -2.5), NetPalette.TEAL_MID, 1.15, 5.8, 1.85)
	spawn_point_light("LightWestNorth", Vector3(-8.4, Y_WEST + 2.1, -6.4), NetPalette.TEAL_MID, 0.95, 5.6, 1.75)
	spawn_point_light("LightNorthBay", Vector3(0.0, Y_SPINE + 2.2, -7.2), NetPalette.GOLD_MID, 1.15, 5.6, 1.85)
	spawn_point_light("LightEastVault", Vector3(8.2, Y_EAST + 2.2, -1.8), NetPalette.CRIMSON, 1.05, 5.8, 1.85)

	for p_pos in [
		Vector3(-10.4, Y_WEST, 5.2), Vector3(-10.4, Y_WEST, -0.4), Vector3(-10.4, Y_WEST, -8.2),
		Vector3(10.4, Y_EAST, 4.2), Vector3(10.4, Y_EAST, -8.2),
		Vector3(-2.6, Y_SPINE, -8.4), Vector3(2.6, Y_SPINE, -8.4)
	]:
		spawn_sprite_prop("B1ServerPillar", p_pos, SERVER_PILLAR_TEX, 1.75, 0.40, 0.44, true)

	var b1_lamps: Array = [
		[Vector3(-2.4, Y_SOUTH, 6.2), false],
		[Vector3(2.4, Y_SOUTH, 6.2), false],
		[Vector3(-6.4, Y_WEST, 3.2), true],
		[Vector3(6.4, Y_EAST, 3.2), false],
		[Vector3(-2.4, Y_SPINE, -3.5), true],
		[Vector3(2.4, Y_SPINE, -3.5), false]
	]
	for bl in b1_lamps:
		spawn_street_lamp(bl[0], CYBER_LAMP_TEX, NetPalette.GOLD_LIGHT, bool(bl[1]))

	# Industrial floor grates, coolant puddles, and concrete cracks
	for gpos in [
		Vector3(0.0, Y_SPINE, 1.2), Vector3(-1.4, Y_SPINE, -6.2),
		Vector3(-7.4, Y_WEST, 4.4), Vector3(7.4, Y_EAST, 1.8)
	]:
		NetDecalBuilder.spawn_decal(self, "grate", gpos, Vector2(0.84, 0.84), 0.0)
	for ppos in [
		Vector3(-6.2, Y_WEST, -1.8), Vector3(-8.8, Y_WEST, 1.2),
		Vector3(-1.6, Y_SPINE, -1.8), Vector3(8.2, Y_EAST, -2.6)
	]:
		NetDecalBuilder.spawn_decal(self, "puddle", ppos, Vector2(1.45, 1.15), randf_range(0.0, 360.0))
	for cpos in [
		Vector3(1.8, Y_SOUTH, 7.6), Vector3(1.8, Y_SPINE, -5.8),
		Vector3(6.4, Y_EAST, 5.2), Vector3(-8.6, Y_WEST, -5.0)
	]:
		NetDecalBuilder.spawn_decal(self, "crack", cpos, Vector2(0.95, 0.95), randf_range(0.0, 360.0))

	spawn_ambient_motes("B1MotesNorth", Vector3(0.0, Y_SPINE + 0.5, -7.2), NetPalette.TEAL_LIGHT, 8, 1.2)

	spawn_npc("MaintBotB1", HOVER_DRONE_TEX, 0.72, [
		Vector3(-2.0, Y_SOUTH + 0.95, 5.8), Vector3(2.4, Y_SOUTH + 0.95, 5.8)
	], NetDialogueDB.get_npc_chatter("maint_bot"), NetPalette.GOLD_MID, 1.45, true)

func _is_visit_cleared(battle_id: String) -> bool:
	return _net_tab != null and _net_tab.has_method("is_visit_enemy_cleared") and bool(_net_tab.call("is_visit_enemy_cleared", _node_id, battle_id))

func _spawn_roaming_viruses() -> void:
	# Per-visit respawning SpikeBug pack (West Cooling Sump) — matches SpikeBug battle sprite!
	if not _is_visit_cleared("b1_west_patrol"):
		var v1: Node3D = ROAMING_VIRUS_SCRIPT.new()
		add_child(v1)
		v1.call("setup", "b1_west_patrol", "SPIKEBUG PACK (LV 6)", [
			Vector3(-7.6, Y_WEST, 2.8), Vector3(-7.6, Y_WEST, -4.6), Vector3(-9.6, Y_WEST, -4.6), Vector3(-9.6, Y_WEST, 2.8)
		], {
			"id": "b1_west_patrol",
			"area": "task",
			"name": "B1 COOLING SUMP // SPIKEBUG PACK",
			"enemies": [["spike", 4, 0], ["drone", 5, 2]],
			"traps": {"1,1": "overclock"},
			"reward": "Cannon",
			"tokens": 45,
			"exp": 145
		}, NetPalette.CRIMSON, 1.55)
		v1.connect("engaged", _on_roaming_virus_engaged)

	# Per-visit respawning Trojan Scout (Central Spine) — matches Trojan battle sprite!
	if not _is_visit_cleared("b1_spine_trojan"):
		var vt: Node3D = ROAMING_VIRUS_SCRIPT.new()
		add_child(vt)
		vt.call("setup", "b1_spine_trojan", "TROJAN SCOUT (LV 6)", [
			Vector3(-1.4, Y_SPINE, 1.8), Vector3(1.6, Y_SPINE, 1.8), Vector3(1.6, Y_SPINE, -0.4), Vector3(-1.4, Y_SPINE, -0.4)
		], {
			"id": "b1_spine_trojan",
			"area": "task",
			"name": "B1 SPINE // TROJAN SCOUT",
			"enemies": [["trojan", 4, 1], ["adware", 5, 0]],
			"traps": {"1,1": "overclock", "2,0": "spike"},
			"reward": "Spread",
			"tokens": 50,
			"exp": 160
		}, Color(0.95, 0.52, 0.28), 1.40, 1.08)
		vt.connect("engaged", _on_roaming_virus_engaged)

	# Per-visit respawning Klaxon Patrol (East Vault south flank) — matches Klaxon battle sprite!
	if not _is_visit_cleared("b1_east_klaxon"):
		var vk: Node3D = ROAMING_VIRUS_SCRIPT.new()
		add_child(vk)
		vk.call("setup", "b1_east_klaxon", "KLAXON PATROL (LV 7)", [
			Vector3(5.8, Y_EAST, 3.8), Vector3(9.4, Y_EAST, 3.8)
		], {
			"id": "b1_east_klaxon",
			"area": "task",
			"name": "B1 EAST VAULT // KLAXON PATROL",
			"enemies": [["klaxon", 4, 0], ["worm", 5, 2]],
			"traps": {"1,0": "spike"},
			"reward": "Cannon",
			"tokens": 55,
			"exp": 175
		}, Color(1.0, 0.36, 0.36), 1.50)
		vk.connect("engaged", _on_roaming_virus_engaged)

	# One-time mini-boss Alpha Sentinel (East Vault) — matches Rootkit battle sprite!
	if not bool(Global.p2.get("b1_alpha_sentinel_defeated", false)):
		var v2: Node3D = ROAMING_VIRUS_SCRIPT.new()
		add_child(v2)
		v2.call("setup", "b1_alpha_sentinel", "ALPHA SENTINEL ★ (LV 7)", [
			Vector3(6.2, Y_EAST, -1.8), Vector3(9.6, Y_EAST, -1.8), Vector3(9.6, Y_EAST, 1.6), Vector3(6.2, Y_EAST, 1.6)
		], {
			"id": "b1_alpha_sentinel",
			"area": "task",
			"name": "B1 EAST VAULT // ALPHA SENTINEL",
			"enemies": [["rootkit", 4, 1], ["klaxon", 4, 0], ["blotch", 4, 2]],
			"traps": {"1,0": "spike", "1,2": "overclock", "2,1": "lava"},
			"reward": "Breaker",
			"tokens": 95,
			"exp": 240
		}, Color(0.62, 0.38, 1.0), 1.40, 1.16)
		v2.connect("engaged", _on_roaming_virus_engaged)

func _on_roaming_virus_engaged(_vid: String, cfg: Dictionary) -> void:
	NetInteractionHandler.trigger_net_battle(self, _net_tab, cfg)

func _spawn_secrets_and_daily_md() -> void:
	if not bool(Global.p2.get("gold_md_b1_north", false)):
		spawn_mystery_data("gold_md_b1_north", "GOLD MYSTERY DATA", Vector3(2.8, Y_SPINE, -7.2), MYSTERY_DATA_GOLD_TEX, NetPalette.GOLD_LIGHT)
	if not bool(Global.p2.get("gold_md_b1_vault", false)):
		spawn_mystery_data("gold_md_b1_vault", "GOLD MYSTERY DATA", Vector3(9.6, Y_EAST, -7.4), MYSTERY_DATA_GOLD_TEX, NetPalette.GOLD_LIGHT)
	var claimed := NetInteractionHandler.get_today_claimed_md()
	if not claimed.has("md_b1_east"):
		spawn_mystery_data("md_b1_east", "MYSTERY DATA", Vector3(5.6, Y_EAST, 2.8), MYSTERY_DATA_TEX, NetPalette.GREEN_LIGHT)

func _on_b1_quest_changed(_qid: String = "") -> void:
	if is_instance_valid(self):
		_spawn_b1_quest_nodes()
	NetExplorationService.spawn_zone_hidden_caches(self, _node_id)

func _spawn_b1_quest_nodes() -> void:
	var crate_collected: Array = Global.p2.get("b1_kairo_crates_found", []) if Global.p2.get("b1_kairo_crates_found") is Array else []
	var kairo_spots: Array = []
	if not crate_collected.has("crate_a"):
		kairo_spots.append({"title": "SUPPLY CRATE A (WEST BAY)", "action": "RECOVER CRATE", "pos": Vector3(-9.6, Y_WEST, 2.6), "color": NetPalette.GOLD_MID, "tex": SUPPLY_CRATE_TEX, "height": 0.52, "spot_key": "crate_a"})
	if not crate_collected.has("crate_b"):
		kairo_spots.append({
			"title": "GUARDED CRATE B (SPINE)", "action": "RECOVER CRATE", "pos": Vector3(0.0, Y_SPINE, -1.2), "color": NetPalette.GOLD_MID, "tex": SUPPLY_CRATE_TEX, "height": 0.52, "spot_key": "crate_b",
			"battle_config": {
				"id": "q_kairo_crate_guard",
				"area": "task",
				"name": "B1 UNDERCROFT // CRATE GUARD",
				"enemies": [["trojan", 4, 0], ["adware", 5, 2]],
				"traps": {"1,1": "overclock"},
				"reward": "Cannon",
				"tokens": 35,
				"exp": 90
			}
		})
	if not crate_collected.has("crate_c"):
		kairo_spots.append({"title": "SUPPLY CRATE C (NORTH BAY)", "action": "RECOVER CRATE", "pos": Vector3(0.0, Y_SPINE, -7.2), "color": NetPalette.GOLD_LIGHT, "tex": SUPPLY_CRATE_TEX, "height": 0.52, "spot_key": "crate_c"})

	var hex_spots: Array = []
	if not NetInteractionHandler.is_qspot_collected("hex_coil_b1"):
		hex_spots.append({"title": "OVERCLOCK COIL (B1)", "action": "PICK UP COIL", "pos": Vector3(2.2, Y_SPINE, -6.2), "color": NetPalette.COBALT_LIGHT, "tex": MYSTERY_DATA_GOLD_TEX, "height": 0.48, "spot_key": "hex_coil_b1"})
	var prisma_spots: Array = []
	if not NetInteractionHandler.is_qspot_collected("prisma_swatch_b1"):
		prisma_spots.append({"title": "DUSK SWATCH (B1 EAST)", "action": "SCAN SWATCH", "pos": Vector3(8.4, Y_EAST, 2.2), "color": NetPalette.CORAL_LIGHT, "tex": MYSTERY_DATA_ECHO_TEX, "height": 0.48, "spot_key": "prisma_swatch_b1"})
	var spice_spots: Array = []
	if not NetInteractionHandler.is_qspot_collected("barista_mint_spice"):
		spice_spots.append({"title": "CHILLED MINT SPICE", "action": "PICK UP SPICE", "pos": Vector3(-8.8, Y_WEST, -6.6), "color": NetPalette.TEAL_LIGHT, "tex": MYSTERY_DATA_TEX, "height": 0.48, "spot_key": "barista_mint_spice"})

	spawn_quest_collectibles({
		"kairo_crate": kairo_spots,
		"pixel_pet": [
			{"title": "PIXEL (WEST BAY)", "action": "RESCUE PIXEL", "pos": Vector3(-9.8, Y_WEST, -6.2), "color": NetPalette.TEAL_LIGHT, "tex": PIXEL_PET_TEX, "height": 0.52}
		],
		"hex_coil": hex_spots,
		"prisma_swatch": prisma_spots,
		"mint_spice": spice_spots
	})

func on_battle_returned(battle_id: String, victory: bool) -> void:
	if not victory:
		return
	if battle_id == "q_kairo_crate_guard":
		var arr: Array = Global.p2.get("b1_kairo_crates_found", []).duplicate() if Global.p2.get("b1_kairo_crates_found") is Array else []
		if not arr.has("crate_b"):
			arr.append("crate_b")
			Global.p2["b1_kairo_crates_found"] = arr
			SaveManager.save_game()
			QuestManager.notify("collect", "kairo_crate", 1)
			UIManager.show_toast("✦ Recovered Kairo's Guarded Crate B!")
		for ch in get_children():
			if ch is NetInteractable and ch.name.begins_with("qitem:kairo_lost_shipment") and ch.has_meta("battle_config"):
				ch.queue_free()
		_spawn_b1_quest_nodes()
	elif battle_id == "b1_alpha_sentinel":
		Global.p2["b1_alpha_sentinel_defeated"] = true
		SaveManager.save_game()
		var vn := get_node_or_null("Virus_b1_alpha_sentinel")
		if vn:
			vn.queue_free()
		UIManager.show_toast("★ B1 Alpha Sentinel purged! East Vault Cache is open!")
	elif battle_id == "b1_west_patrol" or battle_id == "b1_spine_trojan" or battle_id == "b1_east_klaxon":
		var vn := get_node_or_null("Virus_" + battle_id)
		if vn:
			vn.queue_free()
		UIManager.show_toast("✦ B1 Patrol cleared! Re-enter B1 to hunt again.")

func on_interact(interact_id: String) -> void:
	if interact_id == "b1_gate_switch":
		if bool(Global.p2.get("b1_service_gate_open", false)):
			UIManager.show_toast("⚡ North Service Gate is already open.")
			return
		Global.p2["b1_service_gate_open"] = true
		SaveManager.save_game()
		SoundManager.play_prompt_ready()
		spawn_collect_burst(Vector3(-6.5, Y_WEST, -6.5), NetPalette.TEAL_LIGHT, "⚡ SERVICE GATE OPEN!")
		if _switch_sign and is_instance_valid(_switch_sign):
			_switch_sign.text = "⚡ OPEN"
			_switch_sign.modulate = NetPalette.TEAL_LIGHT
		if _laser_gate_root and is_instance_valid(_laser_gate_root):
			var lg := _laser_gate_root
			_laser_gate_root = null
			if _net_tab and _net_tab.has_method("set_camera_focus"):
				_net_tab.set_camera_focus(Vector3(0.0, Y_SPINE, -4.2), true)
			var tw := create_tween()
			tw.tween_property(lg, "scale:y", 0.02, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback(func():
				if is_instance_valid(lg):
					lg.queue_free()
			)
			tw.tween_interval(0.55)
			tw.tween_callback(func():
				if is_instance_valid(_net_tab) and _net_tab.has_method("set_camera_focus"):
					_net_tab.set_camera_focus(Vector3.ZERO, false)
			)
		unregister_rect_obstacle(LASER_GATE_RECT)
		NetInteractionHandler.award_discovery_exp("b1_gate_switch", 60, "B1 Service Gate Unsealed")
		UIManager.show_toast("⚡ North Service Gate unsealed! Check behind the barrier.")
		return

	if interact_id == "b1_unlock_shortcut":
		Global.p2["b1_shortcut_open"] = true
		SaveManager.save_game()
		SoundManager.play_prompt_ready()
		spawn_collect_burst(Vector3(9.4, Y_EAST, 7.2), NetPalette.TEAL_LIGHT, "◇ SHORTCUT OPEN!")
		var hatch := get_node_or_null("b1_unlock_shortcut")
		if hatch:
			hatch.queue_free()
		if _shortcut_sign and is_instance_valid(_shortcut_sign):
			_shortcut_sign.queue_free()
		spawn_floor_portal("b1_shortcut_up", "SHORTCUT → 1F PARK", "TAKE SHORTCUT", Vector3(9.4, Y_EAST, 7.2), "net_2_0_home", Vector3(8.6, 0.0, 7.4), NetPalette.TEAL_LIGHT)
		NetInteractionHandler.award_discovery_exp("b1_east_shortcut", 75, "East Maintenance Shortcut")
		UIManager.show_toast("◇ Unlocked East Maintenance Shortcut directly to 1F Park!")
		return

	if interact_id.begins_with("gold_md_"):
		NetInteractionHandler.collect_gold_mystery_data(self, interact_id)
		return

	NetInteractionHandler.handle_common_interaction(self, _net_tab, interact_id)
