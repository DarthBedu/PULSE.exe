extends NetZoneBase
class_name NetDmzZone

## Sculpted multi-elevation No Man's Land (DMZ) between Quarantine Firewall and Old Net Archive 01:
## - Central Contested Spine (y = 0.0) hosting return portal, barricades, and patrols
## - Raised North Old Net Conduit Dais (y = +0.55) sealing the breach to Archive 01 (Ch 2.6+)
## - Sunken West Relay Crater (y = -0.40) guarded by a timed pulsing laser + Relay Switch
## - Raised East Supply Ridge (y = +0.50) holding laser barrier & Gold Mystery Data cache
## Preserves Ch 2.2 (3 story packs + Lacuna cameo) & Ch 2.5 (2 anomalies), and spawns
## 3 per-visit respawning material-hunt patrols after Ch 2.2 is cleared.

const Y_TRENCH: float = -0.40
const Y_MAIN: float = 0.0
const Y_RIDGE: float = 0.50
const Y_DAIS: float = 0.55

const TILE_QUARANTINE_RUST: Texture2D = preload("res://assets/sprites/net/tiles/tile_quarantine_rust.png")
const TILE_UNDERCROFT_SLATE: Texture2D = preload("res://assets/sprites/net/tiles/tile_undercroft_slate.png")
const QUARANTINE_GATE_TEX: Texture2D = preload("res://assets/sprites/net/quarantine_gate.png")
const SERVER_PILLAR_TEX: Texture2D = preload("res://assets/sprites/net/server_pillar.png")
const CYBER_LAMP_TEX: Texture2D = preload("res://assets/sprites/net/cyber_lamp.png")
const NPC_SENTINEL_TEX: Texture2D = preload("res://assets/sprites/net/ow_chars/ow_sentinel.png")
const ROGUE_VIRUS_TEX: Texture2D = preload("res://assets/sprites/net/rogue_virus.png")
const RELAY_SWITCH_TEX: Texture2D = preload("res://assets/sprites/net/prop_relay_switch.png")
const MYSTERY_DATA_GOLD_TEX: Texture2D = preload("res://assets/sprites/net/mystery_data_gold.png")
const ROAMING_VIRUS_SCRIPT: Script = preload("res://scripts/net/net_roaming_virus.gd")
const LASER_PULSE_SCRIPT: Script = preload("res://scripts/net/net_laser_pulse.gd")
const EAST_BARRIER_RECT: Rect2 = Rect2(4.4, -1.0, 4.0, 0.8)

var _status_sign: Label3D = null
var _relay_sign: Label3D = null
var _east_barrier_root: Node3D = null
var _skirmish_timer: float = 0.0
var _skirmish_spots: Array[Vector3] = []

func _on_enter_zone() -> void:
	var bounds := Vector2(8.6, 7.6)
	set_zone_atmosphere("dmz")
	set_room_theme(Color.WHITE, bounds, TILE_QUARANTINE_RUST, 1.0, Vector2(18.0, 16.0), Color(1.0, 0.44, 0.24), NetPalette.CRIMSON)
	NetTerrainBuilder.hide_flat_base_floor(self)
	set_player_spawn(Vector3(0.0, Y_MAIN, 5.8))

	spawn_cyberspace_abyss(Color(1.0, 0.42, 0.24), "quarantine")
	_build_sculpted_terrain()
	NetExplorationService.spawn_zone_hidden_caches(self, _node_id)

	spawn_surface_patch("DmzCenterLane", Vector2(0.0, 2.2), Vector2(3.2, 9.8), TILE_UNDERCROFT_SLATE, Y_MAIN + 0.01, Color(0.88, 0.72, 0.72))
	spawn_speed_lane("DmzSpine", Vector2(0.0, 5.8), Vector2(0.0, -2.0), 1.1, Color(1.0, 0.42, 0.24), 1.45)
	spawn_ambient_motes("DmzMotes", Vector3(0.0, Y_DAIS + 0.4, -4.4), Color(1.0, 0.45, 0.25), 14, 1.2)

	# Blast barricades on Central Spine with camera sightline dither fade
	var bmat := create_pixel_trim_material(Color("#2B1A20"), Color("#5C3035"), NetPalette.CRIMSON, 0.20, 40.0, true)
	var p := get_player_node()
	if p and p.has_method("register_floor_shader_material"):
		p.register_floor_shader_material(bmat)
	for bspec in [
		[Rect2(-3.2, 0.6, 1.4, 0.55), "BarricadeSW"],
		[Rect2(1.8, 0.6, 1.4, 0.55), "BarricadeSE"],
		[Rect2(-3.2, -1.8, 1.4, 0.55), "BarricadeNW"],
		[Rect2(1.8, -1.8, 1.4, 0.55), "BarricadeNE"]
	]:
		var r: Rect2 = bspec[0]
		var b := spawn_prop_box(str(bspec[1]), Vector3(r.position.x + r.size.x * 0.5, Y_MAIN, r.position.y + r.size.y * 0.5), Vector3(r.size.x, 0.95, r.size.y), Color("#2B1A20"))
		b.material_override = bmat
		register_rect_obstacle(r)

	# North Old Net Conduit Gate crowning the elevated Dais
	var archive_open: bool = int(StoryManager.get_subchapter_progress(2).get("cleared", 0)) >= 6 or StoryManager.get_chapter() >= 3
	var conduit_action: String = "TO ARCHIVE 01" if archive_open else "SCAN CONDUIT"
	spawn_iso_building("dmz_oldnet_conduit", "OLD NET CONDUIT", conduit_action, Vector3(0.0, Y_DAIS, -6.2), NetPalette.CRIMSON, QUARANTINE_GATE_TEX, 3.15, Vector2(1.0, 0.5), 2.35)
	spawn_point_light("DmzNorthLight", Vector3(0.0, Y_DAIS + 2.2, -4.8), NetPalette.CRIMSON, 2.0, 7.0)

	var is_25: bool = StoryManager.get_chapter() == 2 and StoryManager.get_active_subchapter(2) == 5 and bool(Global.p2.get("ch2_5_sentinel_active", false))
	var cleared_cnt: int = _get_25_cleared_packs().size() if is_25 else _get_cleared_packs().size()
	var sign_txt: String = ("CH 2.5 ANOMALIES: %d / 2" % mini(2, cleared_cnt)) if is_25 else (("DMZ CLEAR — HUNT PATROLS" if cleared_cnt >= 3 else "DMZ THREATS CLEARED: %d / 3" % mini(3, cleared_cnt)))
	_status_sign = spawn_status_sign("DmzStatusSign", Vector3(0.0, Y_DAIS + 3.25, -6.0), sign_txt, NetPalette.GOLD_LIGHT if cleared_cnt >= 3 else NetPalette.CRIMSON)

	# South Return Portal -> Quarantine Firewall
	spawn_floor_portal("dmz_to_fw", "RETURN → FIREWALL", "TO FIREWALL", Vector3(0.0, Y_MAIN, 6.4), "quarantine_firewall", Vector3(0.0, 0.0, 1.8), Color(1.0, 0.52, 0.25))

	# West Crater Relay Switch + Timed Pulsing Laser -> drops East Supply Ridge Barrier
	_build_relay_puzzle()

	# Scorch & crack decals
	for spos in [Vector3(-1.4, Y_MAIN, 2.8), Vector3(1.6, Y_MAIN, -0.5), Vector3(-0.8, Y_DAIS, -4.6), Vector3(2.2, Y_MAIN, 4.4)]:
		NetDecalBuilder.spawn_decal(self, "scorch", spos, Vector2(1.35, 1.35), randf_range(0.0, 360.0))
	for cpos in [Vector3(0.4, Y_MAIN, 1.2), Vector3(-6.4, Y_TRENCH, -1.6), Vector3(6.4, Y_RIDGE, 1.4)]:
		NetDecalBuilder.spawn_decal(self, "crack", cpos, Vector2(0.95, 0.95), randf_range(0.0, 360.0))

	for p_pos in [Vector3(-3.4, Y_DAIS, -5.8), Vector3(3.4, Y_DAIS, -5.8), Vector3(-7.6, Y_TRENCH, 4.8), Vector3(7.6, Y_RIDGE, 4.8)]:
		spawn_sprite_prop("DmzPillar", p_pos, SERVER_PILLAR_TEX, 1.75, 0.40, 0.44, true)
	for l_pos in [Vector3(-2.4, Y_MAIN, 4.6), Vector3(2.4, Y_MAIN, 4.6), Vector3(-2.4, Y_DAIS, -4.0), Vector3(2.4, Y_DAIS, -4.0)]:
		spawn_street_lamp(l_pos, CYBER_LAMP_TEX, Color(1.0, 0.48, 0.28), false)

	_spawn_perimeter_skirmishes()
	_spawn_dmz_packs()

func _build_sculpted_terrain() -> void:
	# 1. Central Contested Spine (y = 0.0)
	var spine_openings: Array[Rect2] = [
		Rect2(-1.5, -3.1, 3.0, 1.0),
		Rect2(-4.4, 2.0, 0.8, 2.2),
		Rect2(3.6, 2.0, 0.8, 2.2)
	]
	NetTerrainBuilder.spawn_sculpted_deck(
		self, "DmzCentralSpine", Vector2(0.0, 2.2), Vector2(8.4, 10.6), Y_MAIN, 0.95,
		TILE_QUARANTINE_RUST, Color("#593332"), NetPalette.CRIMSON, "DMZ", Color.WHITE,
		{"north": [Vector2(-1.5, 1.5)], "west": [Vector2(2.0, 4.2)], "east": [Vector2(2.0, 4.2)]}
	)
	NetTerrainBuilder.spawn_retaining_ledge_collisions(self, Rect2(-4.2, -3.1, 8.4, 10.6), ["west", "east"], spine_openings)

	# 2. Raised North Old Net Conduit Dais (y = +0.55)
	var dais_openings: Array[Rect2] = [Rect2(-1.5, -3.1, 3.0, 1.0)]
	NetTerrainBuilder.spawn_sculpted_deck(
		self, "DmzConduitDais", Vector2(0.0, -5.3), Vector2(8.4, 4.6), Y_DAIS, 1.45,
		TILE_QUARANTINE_RUST, Color("#6E3E3B"), NetPalette.GOLD_LIGHT, "CONDUIT", Color(1.0, 0.95, 0.92),
		{"south": [Vector2(-1.5, 1.5)]}
	)
	NetTerrainBuilder.spawn_retaining_ledge_collisions(self, Rect2(-4.2, -7.6, 8.4, 4.6), ["south", "west", "east"], dais_openings)

	# 3. Sunken West Relay Crater (y = -0.40)
	NetTerrainBuilder.spawn_sculpted_deck(
		self, "DmzWestCrater", Vector2(-6.5, 0.0), Vector2(4.4, 12.0), Y_TRENCH, 0.65,
		TILE_QUARANTINE_RUST, Color("#4A2929"), NetPalette.TEAL_LIGHT, "DMZ-W", Color(0.84, 0.88, 0.94),
		{"east": [Vector2(2.0, 4.2)]}
	)

	# 4. Raised East Supply Ridge (y = +0.50)
	NetTerrainBuilder.spawn_sculpted_deck(
		self, "DmzEastRidge", Vector2(6.5, 0.0), Vector2(4.4, 12.0), Y_RIDGE, 1.35,
		TILE_QUARANTINE_RUST, Color("#63383B"), NetPalette.GOLD_MID, "DMZ-E", Color(0.95, 0.88, 0.84),
		{"west": [Vector2(2.0, 4.2)]}
	)

	# 5. Staircases LAST so elevation priority resolves cleanly
	spawn_walkable_stairs("NorthConduitStairs", Rect2(-1.5, -3.1, 3.0, 1.3), Y_DAIS, Y_MAIN, "z", 4, Color(1.0, 0.52, 0.25), Color("#4A2929"))
	spawn_walkable_stairs("WestCraterStairs", Rect2(-4.6, 2.0, 1.0, 2.2), Y_TRENCH, Y_MAIN, "x", 3, NetPalette.TEAL_LIGHT, Color("#4A2929"))
	spawn_walkable_stairs("EastRidgeStairs", Rect2(3.6, 2.0, 1.0, 2.2), Y_MAIN, Y_RIDGE, "x", 3, NetPalette.GOLD_MID, Color("#4A2929"))

	NetTerrainBuilder.spawn_corner_buttresses(self, [
		Vector3(-8.6, Y_TRENCH, -6.0), Vector3(-8.6, Y_TRENCH, 6.0),
		Vector3(-4.2, Y_DAIS, -7.6), Vector3(4.2, Y_DAIS, -7.6),
		Vector3(8.6, Y_RIDGE, -6.0), Vector3(8.6, Y_RIDGE, 6.0)
	], 1.75, Color("#331D22"), NetPalette.CRIMSON)

func _build_relay_puzzle() -> void:
	var east_open: bool = bool(Global.p2.get("dmz_east_barrier_open", false))
	var ta := spawn_walkway_strip("DmzRelayTraceA", Vector2(-6.5, -3.4), Vector2(-6.5, 2.4), 0.30, NetPalette.TEAL_LIGHT)
	if ta:
		ta.position.y = Y_TRENCH + 0.018
	var tb := spawn_walkway_strip("DmzRelayTraceB", Vector2(-3.8, 3.1), Vector2(3.8, 3.1), 0.30, NetPalette.TEAL_LIGHT)
	if tb:
		tb.position.y = Y_MAIN + 0.018
	var tc := spawn_walkway_strip("DmzRelayTraceC", Vector2(6.5, 2.4), Vector2(6.5, -0.6), 0.30, NetPalette.TEAL_LIGHT)
	if tc:
		tc.position.y = Y_RIDGE + 0.018

	spawn_iso_building("dmz_relay_switch", "RELAY OVERRIDE", "FLIP OVERRIDE", Vector3(-6.5, Y_TRENCH, -3.4), NetPalette.TEAL_LIGHT, RELAY_SWITCH_TEX, 1.45, Vector2(0.5, 0.5), 1.75)
	_relay_sign = spawn_status_sign("DmzRelaySign", Vector3(-6.5, Y_TRENCH + 1.95, -3.4), "⚡ OPEN" if east_open else "OVERRIDE", NetPalette.TEAL_LIGHT if east_open else NetPalette.GOLD_LIGHT)

	# Timed pulsing firewall beam guarding West Relay Crater
	var pulse: Node3D = LASER_PULSE_SCRIPT.new()
	pulse.name = "DmzWestLaserPulse"
	pulse.position = Vector3(-6.5, Y_TRENCH, 0.6)
	add_child(pulse)
	pulse.call("setup", 3.6, true, NetPalette.CRIMSON, 1.8, 1.5, 0.55, 2)

	if not east_open:
		_east_barrier_root = Node3D.new()
		_east_barrier_root.name = "DmzEastBarrier"
		add_child(_east_barrier_root)
		var veil := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(3.6, 1.45)
		veil.mesh = q
		var vmat := ShaderMaterial.new()
		vmat.shader = RING_FX_SHADER
		vmat.set_shader_parameter("accent_color", NetPalette.CRIMSON)
		vmat.set_shader_parameter("mode", 2)
		vmat.set_shader_parameter("intensity", 0.78)
		vmat.set_shader_parameter("speed", 2.4)
		veil.material_override = vmat
		veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		veil.position = Vector3(6.5, Y_RIDGE + 0.78, -0.6)
		_east_barrier_root.add_child(veil)

		var emit_mat := create_pixel_trim_material(Color("#331D22"), Color("#63383B"), NetPalette.CRIMSON, 0.25, 40.0, true)
		var p_fade := get_player_node()
		if p_fade and p_fade.has_method("register_floor_shader_material"):
			p_fade.register_floor_shader_material(emit_mat)
		for ex in [4.7, 8.3]:
			var post := MeshInstance3D.new()
			var pm := BoxMesh.new()
			pm.size = Vector3(0.22, 1.45, 0.22)
			post.mesh = pm
			post.material_override = emit_mat
			post.position = Vector3(ex, Y_RIDGE + 0.725, -0.6)
			_east_barrier_root.add_child(post)
		register_rect_obstacle(EAST_BARRIER_RECT)

	if not bool(Global.p2.get("gold_md_dmz_ridge", false)):
		spawn_mystery_data("gold_md_dmz_ridge", "GOLD MYSTERY DATA", Vector3(6.6, Y_RIDGE, -3.6), MYSTERY_DATA_GOLD_TEX, NetPalette.GOLD_LIGHT)

func _spawn_perimeter_skirmishes() -> void:
	_skirmish_spots = [Vector3(-7.6, Y_TRENCH, 1.4), Vector3(7.6, Y_RIDGE, 1.4)]
	spawn_npc("DmzGuardWest", NPC_SENTINEL_TEX, 1.08, [Vector3(-7.6, Y_TRENCH, 2.8)], ["HOLD THE LINE!", "ANOTHER WAVE COMING THROUGH!"], Color(1.0, 0.65, 0.35), 0.0, false)
	spawn_npc("DmzVirusWest", ROGUE_VIRUS_TEX, 0.92, [Vector3(-7.6, Y_TRENCH, -0.4)], [], NetPalette.CRIMSON, 0.0, false)
	spawn_npc("DmzGuardEast", NPC_SENTINEL_TEX, 1.08, [Vector3(7.6, Y_RIDGE, 2.8)], ["WATCH THE FLANK!", "KEEP THEM OFF THE CONDUIT!"], Color(1.0, 0.65, 0.35), 0.0, false)
	spawn_npc("DmzVirusEast", ROGUE_VIRUS_TEX, 0.92, [Vector3(7.6, Y_RIDGE, -0.2)], [], NetPalette.CRIMSON, 0.0, false)

func _process(delta: float) -> void:
	super._process(delta)
	_skirmish_timer += delta
	if _skirmish_timer >= 2.2:
		_skirmish_timer = 0.0
		for pos in _skirmish_spots:
			spawn_collect_burst(pos + Vector3(0.0, 0.55, 0.0), NetPalette.CRIMSON, "⚡")

func _get_cleared_packs() -> Array:
	var raw: Variant = Global.p2.get("ch2_dmz_cleared", [])
	return (raw as Array).duplicate() if raw is Array else []

func _get_25_cleared_packs() -> Array:
	var raw: Variant = Global.p2.get("ch2_5_dmz_cleared", [])
	return (raw as Array).duplicate() if raw is Array else []

func _spawn_dmz_packs() -> void:
	var is_25: bool = StoryManager.get_chapter() == 2 and StoryManager.get_active_subchapter(2) == 5 and bool(Global.p2.get("ch2_5_sentinel_active", false))
	var cleared: Array = _get_25_cleared_packs() if is_25 else _get_cleared_packs()
	var prefix: String = "dmz_25_pack_" if is_25 else "dmz_pack_"
	var ring_col: Color = Color(0.72, 0.38, 1.0) if is_25 else NetPalette.CRIMSON
	var specs: Array = []
	if is_25:
		specs = [
			{
				"id": "dmz_25_pack_1", "label": "BRIDGE ANOMALY ALPHA (LV 8)",
				"pts": [Vector3(-1.8, Y_MAIN, 2.2), Vector3(1.8, Y_MAIN, 2.2)],
				"cfg": {
					"id": "dmz_25_pack_1", "area": "task", "arena_theme": "firewall",
					"name": "DMZ 2.5 // BRIDGE ANOMALY ALPHA",
					"enemies": [["klaxon_un", 4, 0], ["blotch_un", 5, 2]],
					"traps": {"1,1": "overclock", "2,0": "spike"},
					"reward": "Breaker", "tokens": 95, "exp": 280
				}
			},
			{
				"id": "dmz_25_pack_2", "label": "BRIDGE ANOMALY OMEGA (LV 8)",
				"pts": [Vector3(0.0, Y_MAIN, -0.4), Vector3(1.6, Y_MAIN, -1.0)],
				"cfg": {
					"id": "dmz_25_pack_2", "area": "task", "arena_theme": "firewall",
					"name": "DMZ 2.5 // BRIDGE ANOMALY OMEGA",
					"enemies": [["rootkit_un", 4, 1], ["keylogger_un", 5, 0], ["husk_un", 4, 2]],
					"traps": {"0,1": "heal", "1,0": "lava", "2,2": "spike"},
					"reward": "Lantern", "tokens": 115, "exp": 320
				}
			}
		]
	elif cleared.size() < 3:
		specs = [
			{
				"id": prefix + "1", "label": "DMZ VANGUARD (LV 6)",
				"pts": [Vector3(-1.8, Y_MAIN, 2.8), Vector3(1.8, Y_MAIN, 2.8)],
				"cfg": {
					"id": prefix + "1", "area": "task", "arena_theme": "firewall",
					"name": "DMZ // ROGUE VANGUARD",
					"enemies": [["klaxon", 4, 0], ["blotch", 5, 2]],
					"traps": {"1,1": "overclock", "2,0": "spike"},
					"reward": "Cannon", "tokens": 65, "exp": 190
				}
			},
			{
				"id": prefix + "2", "label": "DMZ BREACHER (LV 6)",
				"pts": [Vector3(1.6, Y_MAIN, -0.4), Vector3(-1.6, Y_MAIN, -0.4)],
				"cfg": {
					"id": prefix + "2", "area": "task", "arena_theme": "firewall",
					"name": "DMZ // ROGUE BREACHER",
					"enemies": [["tank", 4, 1], ["drone", 5, 0]],
					"traps": {"1,0": "lava", "1,2": "spike"},
					"reward": "Spread", "tokens": 70, "exp": 210
				}
			},
			{
				"id": prefix + "3", "label": "DMZ ELITE PACK (LV 7)",
				"pts": [Vector3(0.0, Y_DAIS, -4.4), Vector3(1.6, Y_DAIS, -4.8)],
				"cfg": {
					"id": prefix + "3", "area": "task", "arena_theme": "firewall",
					"name": "DMZ // ELITE SURGE",
					"enemies": [["rootkit", 4, 0], ["keylogger", 5, 1], ["klaxon", 4, 2]],
					"traps": {"0,1": "heal", "2,0": "spike", "2,2": "lava"},
					"reward": "Breaker", "tokens": 85, "exp": 250
				}
			}
		]
	else:
		# Per-visit respawning DMZ material-hunt patrols after Ch 2.2 is cleared
		var patrols := [
			{
				"id": "dmz_patrol_west", "label": "CRATER KLAXON (LV 7)",
				"pts": [Vector3(-6.2, Y_TRENCH, 2.8), Vector3(-6.2, Y_TRENCH, -1.2)],
				"cfg": {
					"id": "dmz_patrol_west", "area": "task", "arena_theme": "firewall",
					"name": "DMZ // CRATER KLAXON",
					"enemies": [["klaxon", 4, 0], ["blotch", 5, 2]],
					"traps": {"1,1": "overclock", "2,0": "spike"},
					"reward": "Lantern", "tokens": 75, "exp": 210
				}
			},
			{
				"id": "dmz_patrol_center", "label": "SPINE SWARM (LV 7)",
				"pts": [Vector3(-1.4, Y_MAIN, 2.2), Vector3(1.4, Y_MAIN, 0.2)],
				"cfg": {
					"id": "dmz_patrol_center", "area": "task", "arena_theme": "firewall",
					"name": "DMZ // SPINE SWARM",
					"enemies": [["tank", 4, 1], ["worm", 5, 0], ["drone", 5, 2]],
					"traps": {"1,0": "lava", "1,2": "spike"},
					"reward": "Spread", "tokens": 80, "exp": 225
				}
			},
			{
				"id": "dmz_patrol_east", "label": "RIDGE BREACHER (LV 8)",
				"pts": [Vector3(6.2, Y_RIDGE, 1.4), Vector3(6.2, Y_RIDGE, 4.0)],
				"cfg": {
					"id": "dmz_patrol_east", "area": "task", "arena_theme": "firewall",
					"name": "DMZ // RIDGE BREACHER",
					"enemies": [["rootkit", 4, 0], ["keylogger", 5, 2]],
					"traps": {"0,1": "heal", "2,0": "spike"},
					"reward": "Breaker", "tokens": 90, "exp": 250
				}
			}
		]
		for sp in patrols:
			var p_id: String = str(sp["id"])
			var visit_cleared: bool = _net_tab != null and _net_tab.has_method("is_visit_enemy_cleared") and bool(_net_tab.call("is_visit_enemy_cleared", _node_id, p_id))
			if visit_cleared:
				continue
			var rv_p: Node3D = ROAMING_VIRUS_SCRIPT.new()
			add_child(rv_p)
			rv_p.call("setup", p_id, str(sp["label"]), sp["pts"], sp["cfg"], Color(1.0, 0.56, 0.28), 1.40)
			rv_p.connect("engaged", _on_roaming_engaged)
		return

	for sp in specs:
		var pid: String = str(sp["id"])
		if cleared.has(pid):
			continue
		var rv: Node3D = ROAMING_VIRUS_SCRIPT.new()
		add_child(rv)
		rv.call("setup", pid, str(sp["label"]), sp["pts"], sp["cfg"], ring_col, 1.45)
		rv.connect("engaged", _on_roaming_engaged)

func _on_roaming_engaged(_vid: String, cfg: Dictionary) -> void:
	var run_cfg: Dictionary = cfg.duplicate(true)
	var is_25: bool = StoryManager.get_chapter() == 2 and StoryManager.get_active_subchapter(2) == 5 and bool(Global.p2.get("ch2_5_sentinel_active", false))
	var cleared := _get_cleared_packs()
	if not is_25 and cleared.size() == 2 and str(cfg.get("id", "")).begins_with("dmz_pack_"):
		run_cfg["arena_watcher"] = "lacuna_silhouette"
		run_cfg["post_victory_cameo"] = "dmz_lacuna_intrusion"
	NetInteractionHandler.trigger_net_battle(self, _net_tab, run_cfg)

func on_battle_returned(battle_id: String, victory: bool) -> void:
	if not victory:
		return
	if battle_id.begins_with("dmz_patrol_"):
		var vnp := get_node_or_null("Virus_" + battle_id)
		if vnp:
			vnp.queue_free()
		UIManager.show_toast("✦ DMZ patrol cleared! Re-enter DMZ to hunt again.")
		return
	if battle_id.begins_with("dmz_25_pack_"):
		var cleared25 := _get_25_cleared_packs()
		if not cleared25.has(battle_id):
			cleared25.append(battle_id)
			Global.p2["ch2_5_dmz_cleared"] = cleared25
			SaveManager.save_game()
		var vn25 := get_node_or_null("Virus_" + battle_id)
		if vn25:
			vn25.queue_free()
		if _status_sign and is_instance_valid(_status_sign):
			_status_sign.text = "CH 2.5 ANOMALIES: %d / 2" % mini(2, cleared25.size())
		if cleared25.size() >= 2:
			UIManager.show_toast("★ Bridge Anomalies Cleared (2/2)! Report back to Sentinel.")
		else:
			UIManager.show_toast("✦ Bridge Anomaly Cleared (%d / 2)!" % mini(2, cleared25.size()))
		return
	if battle_id.begins_with("dmz_pack_"):
		var cleared := _get_cleared_packs()
		if not cleared.has(battle_id):
			cleared.append(battle_id)
			Global.p2["ch2_dmz_cleared"] = cleared
			SaveManager.save_game()
		var vn := get_node_or_null("Virus_" + battle_id)
		if vn:
			vn.queue_free()
		if _status_sign and is_instance_valid(_status_sign):
			_status_sign.text = "DMZ THREATS CLEARED: %d / 3" % mini(3, cleared.size())
		if cleared.size() >= 3 and StoryManager.get_chapter() == 2 and int(StoryManager.get_subchapter_progress(2).get("cleared", 0)) < 2:
			DialogueManager.play("ch2_2_post_dmz_debrief", func():
				StoryManager.mark_subchapter_cleared(2, 2)
				UIManager.show_toast("✦ Subchapter 2.2 Complete! Report to IRIS in Home Base.")
				if _net_tab and _net_tab.has_method("change_floor"):
					_net_tab.change_floor("net_2_0_home", Vector3(0.0, 0.0, 5.4))
			)
		else:
			UIManager.show_toast("✦ DMZ Pack Cleared (%d / 3)!" % mini(3, cleared.size()))

func on_interact(interact_id: String) -> void:
	if interact_id == "dmz_oldnet_conduit":
		var archive_open: bool = int(StoryManager.get_subchapter_progress(2).get("cleared", 0)) >= 6 or StoryManager.get_chapter() >= 3
		if archive_open and _net_tab and _net_tab.has_method("change_floor"):
			_net_tab.change_floor("old_net_archive", Vector3(0.0, 0.0, 5.2))
		else:
			UIManager.show_toast("▲ Sealed Old Net Conduit — Rogue AI packets leaking through! (Unlocks Ch 2.6+)")
		return
	if interact_id == "dmz_relay_switch":
		if bool(Global.p2.get("dmz_east_barrier_open", false)):
			UIManager.show_toast("⚡ East Supply Ridge barrier is already open.")
			return
		Global.p2["dmz_east_barrier_open"] = true
		SaveManager.save_game()
		SoundManager.play_prompt_ready()
		spawn_collect_burst(Vector3(-6.5, Y_TRENCH, -3.4), NetPalette.TEAL_LIGHT, "⚡ RIDGE OPEN!")
		if _relay_sign and is_instance_valid(_relay_sign):
			_relay_sign.text = "⚡ OPEN"
			_relay_sign.modulate = NetPalette.TEAL_LIGHT
		if _east_barrier_root and is_instance_valid(_east_barrier_root):
			var br := _east_barrier_root
			_east_barrier_root = null
			if _net_tab and _net_tab.has_method("set_camera_focus"):
				_net_tab.set_camera_focus(Vector3(6.5, Y_RIDGE, -0.6), true)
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
		NetInteractionHandler.award_discovery_exp("dmz_relay_switch", 65, "DMZ Supply Ridge Unsealed")
		UIManager.show_toast("⚡ East Supply Ridge barrier dropped! Gold Mystery Data unsealed.")
		return
	NetInteractionHandler.handle_common_interaction(self, _net_tab, interact_id)
