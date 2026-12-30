extends NetZoneBase
class_name OldNetArchiveZone

## Expanded 3-level Old Net Archive 01 dungeon:
## 1F Reception Lobby (center, y = 0.0) — crisp 32x32 twilight-violet stone tiles, lore terminal
## B1 Data Stacks (west, y = -1.6 via solid stairs) — partition aisle, patrolling virus, Relay A, Gold Data
## B2 Deep Index (east, y = -3.0 via solid stairs) — security baffle, Warden scout, Relay B, Deep Core, Gold Data

const TILE_ARCHIVE_VIOLET: Texture2D = preload("res://assets/sprites/net/tiles/tile_archive_violet.png")
const TILE_UNDERCROFT_SLATE: Texture2D = preload("res://assets/sprites/net/tiles/tile_undercroft_slate.png")
const ARCHIVE_SHELF_TEX: Texture2D = preload("res://assets/sprites/net/prop_archive_shelf.png")
const RELAY_SWITCH_TEX: Texture2D = preload("res://assets/sprites/net/prop_relay_switch.png")
const LORE_TERMINAL_TEX: Texture2D = preload("res://assets/sprites/net/prop_lore_terminal.png")
const CYBER_LAMP_ARCHIVE_TEX: Texture2D = preload("res://assets/sprites/net/cyber_lamp_archive.png")
const ARCHIVE_CORE_GATE_TEX: Texture2D = preload("res://assets/sprites/net/archive_core_gate.png")
const NPC_ARCHIVIST_TEX: Texture2D = preload("res://assets/sprites/net/ow_chars/ow_archivist.png")
const ROGUE_VIRUS_TEX: Texture2D = preload("res://assets/sprites/net/rogue_virus.png")
const MYSTERY_DATA_TEX: Texture2D = preload("res://assets/sprites/net/mystery_data.png")
const MYSTERY_DATA_GOLD_TEX: Texture2D = preload("res://assets/sprites/net/mystery_data_gold.png")
const MYSTERY_DATA_ECHO_TEX: Texture2D = preload("res://assets/sprites/net/mystery_data_echo.png")
const ROAMING_VIRUS_SCRIPT: Script = preload("res://scripts/net/net_roaming_virus.gd")

const Y_DAIS: float = 0.42

var _relay_a_sign: Label3D = null
var _relay_b_sign: Label3D = null

func _on_enter_zone() -> void:
	var bounds := Vector2(17.6, 8.8)
	set_zone_atmosphere("old_net")
	set_room_theme(Color.WHITE, bounds, TILE_ARCHIVE_VIOLET, 1.0, Vector2(15.0, 14.0), Color(0.75, 0.38, 1.0), NetPalette.TEAL_LIGHT)
	set_player_spawn(Vector3(0.0, 0.0, 5.4))

	spawn_cyberspace_abyss(Color(0.75, 0.38, 1.0), "old_net")
	spawn_plaza_border(Vector2(7.0, 6.5), Color(0.72, 0.38, 1.0), Vector2(-2.4, 0.0), Vector2(-2.4, 0.0), false)
	# Sculpted raised Archivist Dais framing the central reception desk
	var dais_openings: Array[Rect2] = [Rect2(-1.2, -1.8, 2.4, 1.0)]
	NetTerrainBuilder.spawn_sculpted_deck(
		self, "ArchivistDais", Vector2(0.0, -3.6), Vector2(4.8, 3.6), Y_DAIS, 0.65,
		TILE_ARCHIVE_VIOLET, Color("#4D3E78"), Color(0.78, 0.52, 1.0), "1F", Color(1.0, 0.96, 1.0),
		{"south": [Vector2(-1.2, 1.2)]}
	)
	NetTerrainBuilder.spawn_retaining_ledge_collisions(self, Rect2(-2.4, -5.4, 4.8, 3.6), ["south", "west", "east"], dais_openings)
	spawn_walkable_stairs("DaisStairs1F", Rect2(-1.2, -1.8, 2.4, 1.0), Y_DAIS, 0.0, "z", 3, Color(0.78, 0.52, 1.0), Color("#2C2447"))
	NetTerrainBuilder.spawn_corner_buttresses(self, [
		Vector3(-7.4, 0.0, -6.9), Vector3(7.4, 0.0, -6.9),
		Vector3(-7.4, 0.0, 6.9), Vector3(7.4, 0.0, 6.9),
		Vector3(-17.5, -1.6, -6.8), Vector3(17.5, -3.0, -6.8)
	], 1.9, Color("#241B3E"), Color(0.75, 0.42, 1.0))

	spawn_ambient_motes("ArchiveMotes1F", Vector3(0.0, Y_DAIS + 0.35, -3.2), Color(0.72, 0.38, 1.0), 12, 1.2)
	spawn_walkway_strip("LobbyMain", Vector2(0.0, 5.8), Vector2(0.0, -0.6), 1.25, Color(0.68, 0.38, 0.98))
	spawn_walkway_strip("LobbyCross", Vector2(-7.2, -1.2), Vector2(7.2, -1.2), 1.15, Color(0.68, 0.38, 0.98))
	spawn_status_sign("ArchiveStatusSign", Vector3(0.0, Y_DAIS + 2.35, -4.8), "ARCHIVE 01 // RELAYS A & B", Color(0.78, 0.52, 1.0))
	spawn_status_sign("StairB1Sign", Vector3(-6.8, 1.45, -1.2), "▼ B1 STACKS", Color(0.75, 0.55, 1.0))
	spawn_status_sign("StairB2Sign", Vector3(6.8, 1.45, -1.2), "▼ B2 DEEP INDEX", Color(0.95, 0.42, 0.65))
	spawn_floor_portal("archive_to_fw", "RETURN → DMZ", "TO DMZ", Vector3(0.0, 0.0, 6.0), "net_dmz", Vector3(0.0, 0.55, -5.0), Color(1.0, 0.52, 0.25))

	spawn_point_light("LightArchive1F", Vector3(0.0, 2.5, -1.5), Color(0.70, 0.58, 1.0), 1.15, 7.6)
	for sp in [Vector3(-3.8, 0.0, -4.6), Vector3(3.8, 0.0, -4.6), Vector3(-3.8, 0.0, 3.8), Vector3(3.8, 0.0, 3.8)]:
		spawn_sprite_prop("ArchivePillar", sp, ARCHIVE_SHELF_TEX, 1.85, 0.42, 0.48, true)
	for lp in [Vector3(-2.0, 0.0, 2.2), Vector3(2.0, 0.0, 2.2)]:
		spawn_street_lamp(lp, CYBER_LAMP_ARCHIVE_TEX, Color(0.75, 0.52, 1.0), false)

	# Weathered archive cracks and floor vent grates
	for cpos in [
		Vector3(-2.8, 0.0, 0.8), Vector3(2.6, 0.0, -0.4),
		Vector3(-1.4, 0.0, 4.2), Vector3(4.2, 0.0, 2.4)
	]:
		NetDecalBuilder.spawn_decal(self, "crack", cpos, Vector2(0.95, 0.95), randf_range(0.0, 360.0))
	for gpos in [
		Vector3(-5.0, 0.0, -1.2), Vector3(5.0, 0.0, -1.2),
		Vector3(0.0, 0.0, 3.0)
	]:
		NetDecalBuilder.spawn_decal(self, "grate", gpos, Vector2(0.82, 0.82), 0.0, Color(0.84, 0.80, 0.94))

	# 1F Forgotten 2037 Lore Terminal
	spawn_iso_building("archive_terminal", "2037 LOG TERMINAL", "READ LOGS", Vector3(-5.5, 0.0, -4.5), NetPalette.TEAL_LIGHT, LORE_TERMINAL_TEX, 1.48, Vector2(0.5, 0.5), 1.65)
	spawn_quest_npc("archivist", "ARCHIVIST", NPC_ARCHIVIST_TEX, 1.08, [Vector3(0.0, Y_DAIS, -3.2)], NetDialogueDB.get_npc_chatter("archivist"), Color(0.75, 0.55, 1.0))

	_build_b1_stacks()
	_build_b2_deep_index()
	_register_dungeon_walls()
	_spawn_archive_collectibles()
	NetExplorationService.spawn_zone_hidden_caches(self, _node_id)
	if not QuestManager.quest_changed.is_connected(_on_archive_quest_changed):
		QuestManager.quest_changed.connect(_on_archive_quest_changed)

func _on_archive_quest_changed(_qid: String = "") -> void:
	if is_instance_valid(self):
		_spawn_archive_collectibles()

func _build_b1_stacks() -> void:
	var yb := -1.6
	spawn_walkable_stairs("ArchiveStairsB1", Rect2(-10.5, -2.4, 3.0, 2.4), yb, 0.0, "x", 6, Color(0.75, 0.45, 0.95), Color("#2C2447"))
	spawn_walkable_platform("ArchiveDeckB1", Vector2(-14.0, -0.5), Vector2(7.0, 12.6), yb, Color(0.92, 0.88, 1.0), "B1", Color(0.72, 0.38, 1.0), "east", Vector2(-2.4, 0.0), TILE_ARCHIVE_VIOLET, Color("#3E3461"))
	spawn_point_light("LightArchiveB1", Vector3(-14.0, yb + 2.2, -0.5), Color(0.72, 0.42, 1.0), 1.55, 8.2)

	# Partition aisle dividing B1 Data Stacks (with dither fade!)
	var bmat := create_pixel_trim_material(Color("#322B4E"), Color("#564A7E"), Color(0.76, 0.48, 1.0), 0.18, 40.0, true)
	var p1 := get_player_node()
	if p1 and p1.has_method("register_floor_shader_material"):
		p1.register_floor_shader_material(bmat)
	var baffle := spawn_prop_box("B1StackWall", Vector3(-13.6, yb, -0.8), Vector3(0.7, 1.25, 4.6), Color("#1E1833"))
	baffle.material_override = bmat
	register_rect_obstacle(Rect2(-13.95, -3.1, 0.7, 4.6))

	spawn_floor_glow_pool("GlowRelayA", Vector3(-15.5, yb, -4.5), Color(0.35, 0.95, 1.0), 1.8, 0.32)
	spawn_iso_building("relay_a", "POWER RELAY A (B1)", "FLIP RELAY", Vector3(-15.5, yb, -4.5), Color(0.35, 0.95, 1.0), RELAY_SWITCH_TEX, 1.45, Vector2(0.5, 0.5), 1.75)
	_relay_a_sign = spawn_status_sign("RelayASign", Vector3(-15.5, yb + 1.95, -4.5), "OFFLINE", Color(1.0, 0.38, 0.42))

	# Per-visit respawning Blotch Stalker (B1 Stacks) — matches Blotch battle sprite!
	var clr_b1: bool = _net_tab != null and _net_tab.has_method("is_visit_enemy_cleared") and bool(_net_tab.call("is_visit_enemy_cleared", _node_id, "archive_b1_patrol"))
	if not clr_b1:
		var rv1: Node3D = ROAMING_VIRUS_SCRIPT.new()
		add_child(rv1)
		rv1.call("setup", "archive_b1_patrol", "BLOTCH STALKER (LV 8)", [
			Vector3(-15.6, yb, -2.0), Vector3(-15.6, yb, 2.8)
		], {
			"id": "archive_b1_patrol",
			"area": "task",
			"arena_theme": "archive",
			"name": "ARCHIVE B1 // BLOTCH STALKER",
			"enemies": [["blotch", 4, 0], ["klaxon", 5, 2]],
			"traps": {"1,1": "overclock"},
			"reward": "Cannon",
			"tokens": 65,
			"exp": 235
		}, Color(1.0, 0.32, 0.52), 1.45)
		rv1.connect("engaged", _on_roaming_engaged)

	# Per-visit respawning Keylogger Pack (B1 North aisle) — matches Keylogger battle sprite!
	var clr_kl: bool = _net_tab != null and _net_tab.has_method("is_visit_enemy_cleared") and bool(_net_tab.call("is_visit_enemy_cleared", _node_id, "archive_b1_keylogger"))
	if not clr_kl:
		var rvk: Node3D = ROAMING_VIRUS_SCRIPT.new()
		add_child(rvk)
		rvk.call("setup", "archive_b1_keylogger", "KEYLOGGER PACK (LV 8)", [
			Vector3(-12.2, yb, -2.6), Vector3(-12.2, yb, 1.8)
		], {
			"id": "archive_b1_keylogger",
			"area": "task",
			"arena_theme": "archive",
			"name": "ARCHIVE B1 // KEYLOGGER PACK",
			"enemies": [["keylogger", 4, 0], ["snoozle", 5, 2]],
			"traps": {"1,1": "ice"},
			"reward": "Spread",
			"tokens": 70,
			"exp": 245
		}, Color(0.18, 0.84, 0.78), 1.45)
		rvk.connect("engaged", _on_roaming_engaged)

	# Permanent Gold Mystery Data tucked in SW Data Stacks
	if not bool(Global.p2.get("gold_md_archive_b1", false)):
		spawn_mystery_data("gold_md_archive_b1", "GOLD MYSTERY DATA", Vector3(-16.0, yb, 4.4), MYSTERY_DATA_GOLD_TEX, NetPalette.GOLD_LIGHT)

	for sp in [Vector3(-12.2, yb, -4.6), Vector3(-12.2, yb, 3.6)]:
		spawn_sprite_prop("StackShelf", sp, ARCHIVE_SHELF_TEX, 1.85, 0.42, 0.48, true)

func _build_b2_deep_index() -> void:
	var yd := -3.0
	spawn_walkable_stairs("ArchiveStairsB2", Rect2(7.5, -2.4, 3.0, 2.4), 0.0, yd, "x", 7, Color(0.95, 0.35, 0.55), Color("#2C2447"))
	spawn_walkable_platform("ArchiveDeckB2", Vector2(14.0, -0.5), Vector2(7.0, 12.6), yd, Color(0.98, 0.80, 0.90), "B2", Color(0.95, 0.32, 0.58), "west", Vector2(-2.4, 0.0), TILE_UNDERCROFT_SLATE, Color("#4A293C"))
	spawn_point_light("LightArchiveB2", Vector3(14.0, yd + 2.2, -0.5), Color(0.95, 0.35, 0.62), 1.65, 8.2)

	# Security baffle framing Deep Index Core (with dither fade!)
	var bmat := create_pixel_trim_material(Color("#3F2842"), Color("#6E3E5B"), Color(0.95, 0.42, 0.66), 0.18, 40.0, true)
	var p2 := get_player_node()
	if p2 and p2.has_method("register_floor_shader_material"):
		p2.register_floor_shader_material(bmat)
	var baffle := spawn_prop_box("B2CoreBaffle", Vector3(13.6, yd, 0.6), Vector3(0.7, 1.25, 4.0), Color("#2B1A2C"))
	baffle.material_override = bmat
	register_rect_obstacle(Rect2(13.25, -1.4, 0.7, 4.0))

	spawn_floor_glow_pool("GlowRelayB", Vector3(15.5, yd, 3.5), Color(0.35, 0.95, 1.0), 1.8, 0.32)
	spawn_iso_building("relay_b", "POWER RELAY B (B2)", "FLIP RELAY", Vector3(15.5, yd, 3.5), Color(0.35, 0.95, 1.0), RELAY_SWITCH_TEX, 1.45, Vector2(0.5, 0.5), 1.75)
	_relay_b_sign = spawn_status_sign("RelayBSign", Vector3(15.5, yd + 1.95, 3.5), "OFFLINE", Color(1.0, 0.38, 0.42))
	refresh_relay_visuals()

	# Per-visit respawning Husk Vanguard (B2 Deep Index) — matches Husk battle sprite!
	var clr_b2: bool = _net_tab != null and _net_tab.has_method("is_visit_enemy_cleared") and bool(_net_tab.call("is_visit_enemy_cleared", _node_id, "archive_b2_scout"))
	if not clr_b2:
		var rv2: Node3D = ROAMING_VIRUS_SCRIPT.new()
		add_child(rv2)
		rv2.call("setup", "archive_b2_scout", "HUSK VANGUARD (LV 9)", [
			Vector3(15.4, yd, -1.6), Vector3(15.4, yd, 1.8)
		], {
			"id": "archive_b2_scout",
			"area": "task",
			"arena_theme": "archive",
			"name": "ARCHIVE B2 // HUSK VANGUARD",
			"enemies": [["husk", 4, 0], ["keylogger", 5, 2]],
			"traps": {"1,0": "ice", "1,2": "ice"},
			"reward": "Barrier",
			"tokens": 80,
			"exp": 265
		}, Color(0.62, 0.65, 0.78), 1.40, 1.06)
		rv2.connect("engaged", _on_roaming_engaged)

	# Permanent Gold Mystery Data in SE B2 corner
	if not bool(Global.p2.get("gold_md_archive_b2", false)):
		spawn_mystery_data("gold_md_archive_b2", "GOLD MYSTERY DATA", Vector3(12.2, yd, 4.6), MYSTERY_DATA_GOLD_TEX, NetPalette.GOLD_LIGHT)

	spawn_iso_building("archive_core_door", "DEEP INDEX CORE", "BREACH CORE", Vector3(15.0, yd, -4.5), Color(1.0, 0.35, 0.6), ARCHIVE_CORE_GATE_TEX, 3.15, Vector2(1.0, 0.5), 2.35)
	spawn_gate_portal_fx(Vector3(15.0, yd, -4.5), Color(1.0, 0.35, 0.6), true)
	spawn_floor_glow_pool("GlowDeepCore", Vector3(15.0, yd, -4.5), Color(1.0, 0.35, 0.6), 2.2, 0.32)

func _register_dungeon_walls() -> void:
	# Block void between 1F (-7.5..7.5) and B1/B2 wings except at stair openings (z: -2.4..0.0)
	register_rect_obstacle(Rect2(-10.5, -10.0, 3.0, 7.6))
	register_rect_obstacle(Rect2(-10.5, 0.0, 3.0, 10.0))
	register_rect_obstacle(Rect2(7.5, -10.0, 3.0, 7.6))
	register_rect_obstacle(Rect2(7.5, 0.0, 3.0, 10.0))
	# Keep 1F within (-7.5..7.5, -7.0..7.0) and B1/B2 within (-6.8..5.8)
	register_rect_obstacle(Rect2(-7.5, -10.0, 15.0, 3.0))
	register_rect_obstacle(Rect2(-7.5, 7.0, 15.0, 3.0))
	register_rect_obstacle(Rect2(-18.0, -10.0, 7.5, 3.2))
	register_rect_obstacle(Rect2(-18.0, 5.8, 7.5, 4.2))
	register_rect_obstacle(Rect2(10.5, -10.0, 7.5, 3.2))
	register_rect_obstacle(Rect2(10.5, 5.8, 7.5, 4.2))

func _spawn_archive_collectibles() -> void:
	var bm_spots: Array = []
	for bspec in [
		{"key": "bm_b1_cat", "title": "CAT BOOKMARK (B1)", "pos": Vector3(-16.0, -1.6, 1.8)},
		{"key": "bm_b1_star", "title": "STAR BOOKMARK (B1)", "pos": Vector3(-12.4, -1.6, -3.8)},
		{"key": "bm_b2_tassel", "title": "TASSEL BOOKMARK (B2)", "pos": Vector3(12.2, -3.0, 2.4)}
	]:
		if not NetInteractionHandler.is_qspot_collected(str(bspec["key"])):
			bm_spots.append({"title": str(bspec["title"]), "action": "GRAB BOOKMARK", "pos": bspec["pos"], "color": NetPalette.GOLD_LIGHT, "tex": MYSTERY_DATA_GOLD_TEX, "height": 0.46, "spot_key": str(bspec["key"])})

	spawn_quest_collectibles({
		"echo_frag_archive": [
			{"title": "ECHO FRAGMENT (B1)", "action": "COLLECT ECHO", "pos": Vector3(-12.2, -1.6, 4.6), "color": Color(0.4, 0.95, 1.0), "tex": MYSTERY_DATA_ECHO_TEX, "height": 0.52}
		],
		"archivist_bookmark": bm_spots
	})

func _on_roaming_engaged(_vid: String, cfg: Dictionary) -> void:
	NetInteractionHandler.trigger_net_battle(self, _net_tab, cfg)

func refresh_relay_visuals() -> void:
	var a_on := bool(Global.p2.get("ch2_relay_a", false))
	var b_on := bool(Global.p2.get("ch2_relay_b", false))
	if _relay_a_sign and is_instance_valid(_relay_a_sign):
		_relay_a_sign.text = "⚡ ONLINE" if a_on else "OFFLINE"
		_relay_a_sign.modulate = Color(0.28, 0.98, 1.0) if a_on else Color(1.0, 0.38, 0.42)
	if _relay_b_sign and is_instance_valid(_relay_b_sign):
		_relay_b_sign.text = "⚡ ONLINE" if b_on else "OFFLINE"
		_relay_b_sign.modulate = Color(0.28, 0.98, 1.0) if b_on else Color(1.0, 0.38, 0.42)

func on_battle_returned(battle_id: String, victory: bool) -> void:
	if not victory:
		return
	if battle_id == "ch2_5_deep_index_guard":
		StoryManager.mark_subchapter_cleared(2, 9)
		UIManager.show_toast("★ Deep Index Unsealed! Archive Core Boss Ready (2.10)!")
	elif battle_id == "archive_b1_patrol" or battle_id == "archive_b1_keylogger" or battle_id == "archive_b2_scout":
		var vn := get_node_or_null("Virus_" + battle_id)
		if vn:
			vn.queue_free()
		UIManager.show_toast("✦ Archive patrol cleared! Re-enter Archive to hunt again.")

func on_interact(interact_id: String) -> void:
	NetInteractionHandler.handle_common_interaction(self, _net_tab, interact_id)
