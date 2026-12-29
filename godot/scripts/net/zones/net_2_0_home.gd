extends NetZoneBase
class_name Net20HomeZone

## Sculpted multi-elevation Net 2.0 Home Base Arcology Town:
## - Raised West Market Street Terrace (y = +0.50) with 3 broad stone staircases
## - Sunken Central Crystal Amphitheater (y = -0.35) surrounded by 4-way steps
## - Raised North Gate Overlook Dais (y = +0.55) with grand central stairs
## - East Pocket Park framed by a recessed glowing Data Canal & Cedar Footbridge
## - Integrated 2F Byte & Brew Cafe Terrace (y = +1.60)
## Art direction follows .agents/rules/net-art-rules.md (Warm Dusk Tokyo palette).

const Y_CRYSTAL: float = -0.35
const Y_MAIN: float = 0.0
const Y_MARKET: float = 0.50
const Y_DAIS: float = 0.55
const Y_2F: float = 1.60

const TILE_PLAZA_IVORY: Texture2D = preload("res://assets/sprites/net/tiles/tile_plaza_ivory.png")
const TILE_MARKET_TERRA: Texture2D = preload("res://assets/sprites/net/tiles/tile_market_terracotta.png")
const TILE_TRANSIT_COBALT: Texture2D = preload("res://assets/sprites/net/tiles/tile_transit_cobalt.png")
const TILE_PARK_GRASS: Texture2D = preload("res://assets/sprites/net/tiles/tile_park_grass.png")
const TILE_TERRACE_CEDAR: Texture2D = preload("res://assets/sprites/net/tiles/tile_terrace_cedar.png")

const KAIRO_MART_TEX: Texture2D = preload("res://assets/sprites/net/shop_kairo_mart.png")
const MOD_FORGE_TEX: Texture2D = preload("res://assets/sprites/net/shop_mod_forge.png")
const STYLE_BOUTIQUE_TEX: Texture2D = preload("res://assets/sprites/net/shop_style_boutique.png")
const CHIP_ARCADE_TEX: Texture2D = preload("res://assets/sprites/net/shop_chip_arcade.png")
const DATA_CAFE_TEX: Texture2D = preload("res://assets/sprites/net/shop_data_cafe_v2.png")
const TASK_HALL_TEX: Texture2D = preload("res://assets/sprites/net/shop_task_hall.png")
const CORE_FOUNTAIN_TEX: Texture2D = preload("res://assets/sprites/net/core_fountain_v2.png")
const NEWSBOARD_TEX: Texture2D = preload("res://assets/sprites/net/newsboard_kiosk.png")
const QUARANTINE_GATE_TEX: Texture2D = preload("res://assets/sprites/net/quarantine_gate.png")

const CYBER_LAMP_TEX: Texture2D = preload("res://assets/sprites/net/cyber_lamp.png")
const CYBER_PLANTER_TEX: Texture2D = preload("res://assets/sprites/net/cyber_planter.png")
const PLAZA_BENCH_TEX: Texture2D = preload("res://assets/sprites/net/plaza_bench.png")
const SERVER_PILLAR_TEX: Texture2D = preload("res://assets/sprites/net/server_pillar.png")
const CAFE_TABLE_TEX: Texture2D = preload("res://assets/sprites/net/prop_cafe_table.png")
const VENDING_TEX: Texture2D = preload("res://assets/sprites/net/prop_vending.png")
const PIXEL_PET_TEX: Texture2D = preload("res://assets/sprites/net/pixel_pet.png")
const SUPPLY_CRATE_TEX: Texture2D = preload("res://assets/sprites/net/supply_crate.png")
const DATA_TEA_TEX: Texture2D = preload("res://assets/sprites/net/data_tea.png")
const MYSTERY_DATA_TEX: Texture2D = preload("res://assets/sprites/net/mystery_data.png")
const MYSTERY_DATA_GOLD_TEX: Texture2D = preload("res://assets/sprites/net/mystery_data_gold.png")
const MYSTERY_DATA_ECHO_TEX: Texture2D = preload("res://assets/sprites/net/mystery_data_echo.png")
const LORE_TERMINAL_TEX: Texture2D = preload("res://assets/sprites/net/prop_lore_terminal.png")

const NPC_KAIRO_TEX: Texture2D = preload("res://assets/sprites/net/ow_chars/ow_kairo.png")
const NPC_HEX_TEX: Texture2D = preload("res://assets/sprites/net/ow_chars/ow_hex.png")
const NPC_PRISMA_TEX: Texture2D = preload("res://assets/sprites/net/ow_chars/ow_prisma.png")
const NPC_POP_TEX: Texture2D = preload("res://assets/sprites/net/ow_chars/ow_pop.png")
const NPC_BARISTA_TEX: Texture2D = preload("res://assets/sprites/net/ow_chars/ow_barista.png")
const NPC_HANDLER_TEX: Texture2D = preload("res://assets/sprites/net/ow_chars/ow_handler.png")
const NPC_CITIZEN_A_TEX: Texture2D = preload("res://assets/sprites/net/ow_chars/ow_citizen_a.png")
const NPC_CITIZEN_A_WALK_TEX: Texture2D = preload("res://assets/sprites/net/ow_chars/ow_citizen_a_walk.png")
const NPC_CITIZEN_B_TEX: Texture2D = preload("res://assets/sprites/net/ow_chars/ow_citizen_b.png")
const NPC_CITIZEN_B_WALK_TEX: Texture2D = preload("res://assets/sprites/net/ow_chars/ow_citizen_b_walk.png")
const HOVER_DRONE_TEX: Texture2D = preload("res://assets/sprites/net/hover_drone.png")
const ROAMING_VIRUS_SCRIPT: Script = preload("res://scripts/net/net_roaming_virus.gd")

var _fountain_sign: Label3D = null
var _cafe_sign: Label3D = null
var _arcade_sign: Label3D = null
var _quest_board_sign: Label3D = null
var _undernet_sign: Label3D = null

func _on_enter_zone() -> void:
	var bounds := Vector2(19.6, 9.6)
	set_zone_atmosphere("net_2_0")
	set_room_theme(Color.WHITE, bounds, TILE_PLAZA_IVORY, 1.0, Vector2(22.0, 20.0), NetPalette.TEAL_MID, NetPalette.GOLD_MID)
	NetTerrainBuilder.hide_flat_base_floor(self)
	var pl_node := get_player_node()
	if pl_node:
		pl_node.minimap_rect = Rect2(-11.2, -10.2, 31.4, 20.4)
	set_player_spawn(Vector3(0.0, Y_MAIN, 7.6))

	spawn_cyberspace_abyss(NetPalette.TEAL_MID, "net_2_0")
	_build_sculpted_terrain()
	_paint_district_surfaces()
	_spawn_transit_lanes()
	_spawn_jack_in_pad(Vector3(0.0, Y_MAIN + 0.022, 7.6))

	_build_2f_uplink_terrace()
	_register_floor_walls()

	var net_open := Global.is_net_shop_online()
	_build_market_street(net_open)
	_build_central_plaza(net_open)
	_build_east_square(net_open)
	_build_b1_portals()
	_spawn_street_dressing()
	_spawn_living_npcs(net_open)
	_spawn_daily_and_secret_md()
	_spawn_quest_nodes()

	if not QuestManager.quest_changed.is_connected(_on_quest_changed_home):
		QuestManager.quest_changed.connect(_on_quest_changed_home)
	_setup_iris_or_tour()
	_maybe_spawn_clearance_intro()
	_maybe_spawn_pixel_escort()
	NetExplorationService.spawn_zone_hidden_caches(self, _node_id)
	_spawn_daily_glitch_if_ready()
	refresh_hub_signs()

func _build_sculpted_terrain() -> void:
	# 1. Main level sculpted rings (y = 0.0) carved around the Sunken Crystal Amphitheater & East Canal
	NetTerrainBuilder.spawn_sculpted_deck(
		self, "NorthPlaza", Vector2(3.2, -2.8), Vector2(15.6, 7.6), Y_MAIN, 0.72,
		TILE_PLAZA_IVORY, NetPalette.IVORY_MID, NetPalette.TEAL_MID, "1F", Color.WHITE,
		{"south": "open", "west": "open", "north": "open", "east": [Vector2(-1.0, 1.0)]}
	)
	NetTerrainBuilder.spawn_sculpted_deck(
		self, "EastHallWing", Vector2(7.3, -8.0), Vector2(7.4, 2.8), Y_MAIN, 0.72,
		TILE_PLAZA_IVORY, NetPalette.IVORY_MID, NetPalette.GREEN_MID, "1F", Color.WHITE,
		{"south": "open", "west": "open"}
	)
	NetTerrainBuilder.spawn_sculpted_deck(
		self, "MidWestRim", Vector2(-3.8, 3.0), Vector2(1.6, 4.0), Y_MAIN, 0.72,
		TILE_PLAZA_IVORY, NetPalette.IVORY_MID, NetPalette.TEAL_MID, "1F", Color.WHITE,
		{"north": "open", "south": "open", "west": "open", "east": "open"}
	)
	NetTerrainBuilder.spawn_sculpted_deck(
		self, "MidEastRim", Vector2(7.0, 3.0), Vector2(8.0, 4.0), Y_MAIN, 0.72,
		TILE_PLAZA_IVORY, NetPalette.IVORY_MID, NetPalette.TEAL_MID, "1F", Color.WHITE,
		{"north": "open", "south": "open", "west": "open"}
	)
	NetTerrainBuilder.spawn_sculpted_deck(
		self, "SouthArrivalDeck", Vector2(-0.5, 7.3), Vector2(8.2, 4.6), Y_MAIN, 0.72,
		TILE_PLAZA_IVORY, NetPalette.IVORY_MID, NetPalette.TEAL_MID, "1F", Color.WHITE,
		{"north": "open", "west": "open", "east": [Vector2(6.4, 8.2)]}
	)
	NetTerrainBuilder.spawn_sculpted_deck(
		self, "EastPocketPark", Vector2(7.8, 7.2), Vector2(6.4, 4.4), Y_MAIN, 0.72,
		TILE_PARK_GRASS, NetPalette.IVORY_MID, NetPalette.GREEN_MID, "PARK", Color.WHITE,
		{"north": "open", "west": [Vector2(6.4, 8.2)]}
	)
	spawn_ambient_motes("CanalFireflies", Vector3(4.1, Y_MAIN + 0.35, 7.2), NetPalette.GOLD_LIGHT, 8, 1.4)

	# 2. Recessed glowing Dusk-Teal Data Canal bordering East Pocket Park + Cedar Footbridge
	NetTerrainBuilder.spawn_recessed_channel(
		self, "EastParkCanal", Vector2(4.1, 7.2), Vector2(1.0, 4.4), -0.44, Y_MAIN,
		NetPalette.TEAL_MID, NetPalette.IVORY_MID, false
	)
	register_rect_obstacle(Rect2(3.6, 5.0, 1.0, 1.0))
	register_rect_obstacle(Rect2(3.6, 8.6, 1.0, 1.0))
	NetTerrainBuilder.spawn_footbridge(
		self, "ParkFootbridge", Vector2(4.1, 7.3), Vector2(1.25, 1.8), Y_MAIN, "x",
		NetPalette.CEDAR_MID, NetPalette.GOLD_MID, "1F"
	)

	# 3. Sunken Crystal Amphitheater (y = -0.35) surrounded by 4 gentle stone staircases
	NetTerrainBuilder.spawn_sculpted_deck(
		self, "CrystalAmphitheater", Vector2(0.0, 3.0), Vector2(6.0, 4.0), Y_CRYSTAL, 0.56,
		TILE_PLAZA_IVORY, NetPalette.IVORY_LIGHT, NetPalette.TEAL_LIGHT, "PLAZA", Color(0.95, 0.98, 1.0),
		{"north": "open", "south": "open", "west": "open", "east": "open"}
	)

	# 4. Raised West Market Street Terrace (y = +0.50)
	var market_openings: Array[Rect2] = [
		Rect2(-4.6, -4.4, 1.1, 2.4),
		Rect2(-4.6, -1.2, 1.1, 2.4),
		Rect2(-4.6, 3.4, 1.1, 2.4)
	]
	NetTerrainBuilder.spawn_sculpted_deck(
		self, "MarketTerrace", Vector2(-7.8, 0.0), Vector2(6.4, 18.8), Y_MARKET, 1.05,
		TILE_MARKET_TERRA, NetPalette.IVORY_MID, NetPalette.GOLD_MID, "MKT", Color.WHITE,
		{"east": [Vector2(-4.2, -2.2), Vector2(-1.0, 1.0), Vector2(3.6, 5.6)]}
	)
	NetTerrainBuilder.spawn_retaining_ledge_collisions(self, Rect2(-11.0, -9.4, 6.4, 18.8), ["east"], market_openings)

	# 5. Raised North Gate Overlook Dais (y = +0.55)
	var dais_openings: Array[Rect2] = [
		Rect2(-1.4, -6.6, 2.8, 1.2)
	]
	NetTerrainBuilder.spawn_sculpted_deck(
		self, "NorthGateDais", Vector2(0.0, -8.2), Vector2(7.2, 3.2), Y_DAIS, 1.15,
		TILE_PLAZA_IVORY, NetPalette.IVORY_LIGHT, NetPalette.GOLD_MID, "GATE", Color.WHITE,
		{"south": [Vector2(-1.4, 1.4)]}
	)
	NetTerrainBuilder.spawn_retaining_ledge_collisions(self, Rect2(-3.6, -9.8, 7.2, 3.2), ["south", "west", "east"], dais_openings)

	# 6. Register stairs LAST so height regions override adjoining deck edges cleanly
	# Crystal Amphitheater 4-way steps (flush/sunken — no protruding plaza curbs)
	spawn_walkable_stairs("AmphStairN", Rect2(-1.0, 0.2, 2.0, 0.8), Y_MAIN, Y_CRYSTAL, "z", 3, NetPalette.TEAL_MID, NetPalette.IVORY_MID, false)
	spawn_walkable_stairs("AmphStairS", Rect2(-1.0, 5.0, 2.0, 0.8), Y_CRYSTAL, Y_MAIN, "z", 3, NetPalette.TEAL_MID, NetPalette.IVORY_MID, false)
	spawn_walkable_stairs("AmphStairW", Rect2(-3.8, 2.2, 0.8, 1.6), Y_MAIN, Y_CRYSTAL, "x", 3, NetPalette.TEAL_MID, NetPalette.IVORY_MID, false)
	spawn_walkable_stairs("AmphStairE", Rect2(3.0, 2.2, 0.8, 1.6), Y_CRYSTAL, Y_MAIN, "x", 3, NetPalette.TEAL_MID, NetPalette.IVORY_MID, false)
	# Market Street 3 broad stone staircases
	spawn_walkable_stairs("MarketStairN", Rect2(-4.6, -4.2, 1.1, 2.0), Y_MARKET, Y_MAIN, "x", 4, NetPalette.GOLD_MID, NetPalette.IVORY_MID)
	spawn_walkable_stairs("MarketStairC", Rect2(-4.6, -1.0, 1.1, 2.0), Y_MARKET, Y_MAIN, "x", 4, NetPalette.GOLD_MID, NetPalette.IVORY_MID)
	spawn_walkable_stairs("MarketStairS", Rect2(-4.6, 3.6, 1.1, 2.0), Y_MARKET, Y_MAIN, "x", 4, NetPalette.GOLD_MID, NetPalette.IVORY_MID)
	# Grand North Gate Overlook Dais front steps
	spawn_walkable_stairs("DaisStair", Rect2(-1.4, -6.6, 2.8, 1.2), Y_DAIS, Y_MAIN, "z", 4, NetPalette.GOLD_MID, NetPalette.IVORY_LIGHT)

	# Sculpted corner buttresses breaking up straight silhouette edges
	NetTerrainBuilder.spawn_corner_buttresses(self, [
		Vector3(-11.0, Y_MARKET, -9.4),
		Vector3(-11.0, Y_MARKET, 9.4),
		Vector3(-3.6, Y_DAIS, -9.8),
		Vector3(3.6, Y_DAIS, -9.8),
		Vector3(11.0, Y_MAIN, -9.4),
		Vector3(11.0, Y_MAIN, 9.4)
	], 1.6, NetPalette.COBALT_DARK, NetPalette.TEAL_MID)

func _paint_district_surfaces() -> void:
	# Flush transit avenues strictly inside the main plaza deck
	spawn_surface_patch("NorthSouthAveN", Vector2(0.0, -2.6), Vector2(2.0, 5.6), TILE_TRANSIT_COBALT, Y_MAIN + 0.008, Color.WHITE)
	spawn_surface_patch("NorthSouthAveS", Vector2(0.0, 7.6), Vector2(2.0, 3.6), TILE_TRANSIT_COBALT, Y_MAIN + 0.008, Color.WHITE)
	spawn_surface_patch("EastWestAve", Vector2(3.6, 0.0), Vector2(14.0, 2.0), TILE_TRANSIT_COBALT, Y_MAIN + 0.008, Color.WHITE)
	# Subtle park border trim around the sunken crystal bowl
	var grass_rim_w := spawn_surface_patch("AmphParkRimW", Vector2(-3.8, 3.0), Vector2(1.4, 3.8), TILE_PARK_GRASS, Y_MAIN + 0.009, Color.WHITE)
	var grass_rim_e := spawn_surface_patch("AmphParkRimE", Vector2(4.0, 3.0), Vector2(1.8, 3.8), TILE_PARK_GRASS, Y_MAIN + 0.009, Color.WHITE)
	if grass_rim_w:
		grass_rim_w.visible = true
	if grass_rim_e:
		grass_rim_e.visible = true

func _spawn_transit_lanes() -> void:
	spawn_speed_lane("LaneSouthToCore", Vector2(0.0, 8.2), Vector2(0.0, 6.0), 1.15, NetPalette.TEAL_LIGHT, 1.45)
	spawn_speed_lane("LaneCoreToGate", Vector2(0.0, -0.4), Vector2(0.0, -5.0), 1.15, NetPalette.TEAL_LIGHT, 1.45)
	spawn_speed_lane("LaneTo2F", Vector2(2.2, 0.0), Vector2(10.6, 0.0), 1.1, NetPalette.GREEN_LIGHT, 1.45)
	spawn_speed_lane("LaneToB1", Vector2(-2.2, 0.0), Vector2(-3.4, 0.0), 1.1, NetPalette.GOLD_LIGHT, 1.45)
	spawn_floor_portal("home_to_undernet", "UNDERNET ALLEY", "ENTER UNDERNET", Vector3(9.4, Y_MAIN, 5.4), "net_undernet_alley", Vector3(0.0, 0.0, 5.4), Color(0.68, 0.52, 0.96))
	var has_upass: bool = ModService.has_pass("undernet_pass")
	_undernet_sign = spawn_status_sign("UndernetEntrySign", Vector3(9.4, Y_MAIN + 1.55, 5.4), "▼ UNDERNET ALLEY" if has_upass else "⊘ UNDERNET (PASS)", Color(0.75, 0.52, 0.98) if has_upass else NetPalette.GOLD_LIGHT)

func _register_floor_walls() -> void:
	# Block void between 1F (-11..11) and 2F (14.0..20.0) except at east stairs (z: -1.25..1.25)
	register_rect_obstacle(Rect2(11.05, -10.5, 2.9, 9.25))
	register_rect_obstacle(Rect2(11.05, 1.25, 2.9, 9.25))
	# Keep 2F wing within its deck Z bounds (-6.0..6.0)
	register_rect_obstacle(Rect2(13.9, -10.5, 7.0, 4.5))
	register_rect_obstacle(Rect2(13.9, 6.0, 7.0, 4.5))
	# Block NW architectural notch between Market Terrace & North Gate Dais
	register_rect_obstacle(Rect2(-4.6, -10.2, 1.0, 3.6))
	# Clamp west side of 1F cleanly at -11.0
	register_rect_obstacle(Rect2(-20.0, -10.5, 9.0, 21.0))

func _build_market_street(_net_open: bool) -> void:
	spawn_iso_building("mod_forge", "HEX'S MOD FORGE", "UPGRADES", Vector3(-8.0, Y_MARKET, -7.5), NetPalette.COBALT_LIGHT, MOD_FORGE_TEX, 3.15, Vector2(1.0, 1.5), 2.85)
	spawn_iso_building("kairo_shop", "KAIRO'S PROMPT MART", "ENTER SHOP", Vector3(-8.0, Y_MARKET, -3.5), NetPalette.GOLD_MID, KAIRO_MART_TEX, 3.75, Vector2(1.0, 1.5), 2.85)
	spawn_point_light("LightMarketNorth", Vector3(-5.8, Y_MARKET + 2.4, -5.5), NetPalette.GOLD_LIGHT, 1.65, 8.4)
	spawn_point_light("LightModForge", Vector3(-6.2, Y_MARKET + 1.9, -7.2), NetPalette.GOLD_MID, 1.15, 5.2)

	if bool(Global.p2.get("kairo_discount", false)):
		spawn_sprite_prop("KairoRecoveredCrateA", Vector3(-6.5, Y_MARKET, -5.0), SUPPLY_CRATE_TEX, 0.54, 0.26, 0.30, false)
		spawn_sprite_prop("KairoRecoveredCrateB", Vector3(-6.5, Y_MARKET, -5.6), SUPPLY_CRATE_TEX, 0.50, 0.24, 0.28, false)

	spawn_iso_building("style_boutique", "PRISMA BOUTIQUE", "CHANGE THEME", Vector3(-8.0, Y_MARKET, 4.5), NetPalette.GREEN_LIGHT, STYLE_BOUTIQUE_TEX, 3.15, Vector2(1.0, 1.5), 2.85)
	spawn_point_light("LightMarketSouth", Vector3(-6.4, Y_MARKET + 2.2, 2.5), NetPalette.TEAL_LIGHT, 1.20, 6.8)

	spawn_interactable("vending_machine", "CYBER-SODA", "BUY SODA (10 Tk)", Vector3(-6.5, Y_MARKET, 2.0), NetPalette.CORAL_MID, VENDING_TEX, 1.18, 0.38, 0.38, false, 1.50)

func _build_central_plaza(net_open: bool) -> void:
	# Crystal Fountain seated cleanly inside the sunken amphitheater
	spawn_iso_building("core_fountain", "NET 2.0 CRYSTAL", "SYNC SHRINE", Vector3(0.0, Y_CRYSTAL, 3.0), NetPalette.TEAL_MID, CORE_FOUNTAIN_TEX, 2.75, Vector2(1.0, 1.0), 2.25)
	_fountain_sign = spawn_status_sign("FountainStatusSign", Vector3(0.0, Y_CRYSTAL + 2.85, 3.0), "✦ SYNC SHRINE", NetPalette.TEAL_LIGHT)
	spawn_point_light("LightCore", Vector3(0.0, Y_CRYSTAL + 2.3, 3.0), NetPalette.TEAL_LIGHT, 1.35, 6.4)
	spawn_core_fountain_fx(Vector3(0.0, Y_CRYSTAL, 3.0), NetPalette.TEAL_MID)
	spawn_ambient_motes("CoreMotes", Vector3(0.0, Y_CRYSTAL + 0.5, 3.0), NetPalette.TEAL_LIGHT, 10, 1.0)

	# Town Newsboard on main plaza
	spawn_iso_building("newsboard", "TOWN NEWSBOARD", "READ NEWS", Vector3(3.5, Y_MAIN, -3.5), NetPalette.GOLD_MID, NEWSBOARD_TEX, 1.62, Vector2(0.5, 0.5), 1.85, false)
	var news_txt := "SCOOP LIVE!" if bool(Global.p2.get("mika_scoop_done", false)) else ("10% OFF MART" if bool(Global.p2.get("kairo_discount", false)) else "NEWS & RUMORS")
	spawn_status_sign("NewsStatusSign", Vector3(3.5, Y_MAIN + 2.0, -3.5), news_txt, NetPalette.GOLD_LIGHT)

	# North Old Net Quarantine Gate crowning the elevated Dais
	var gate_col := NetPalette.GOLD_MID if net_open else NetPalette.CRIMSON
	var gate_action := "TO FIREWALL" if net_open else "INSPECT GATE"
	var gate_item := spawn_iso_building("quarantine_gate", "OLD NET GATE", gate_action, Vector3(0.0, Y_DAIS, -8.5), gate_col, QUARANTINE_GATE_TEX, 3.15, Vector2(1.0, 0.5), 2.35)
	if not net_open:
		gate_item.set_tint(Color(1.0, 0.76, 0.78, 1.0))
	spawn_point_light("LightGate", Vector3(0.0, Y_DAIS + 2.2, -7.2), gate_col, 1.45, 6.4)

func _build_east_square(_net_open: bool) -> void:
	spawn_iso_building("task_handler", "GUILD TASK HALL", "TASKS", Vector3(7.5, Y_MAIN, -6.0), NetPalette.GREEN_MID, TASK_HALL_TEX, 3.75, Vector2(1.5, 1.0), 2.85)
	spawn_iso_building("plaza_quest_board", "GUILD QUEST BOARD", "CHECK QUESTS", Vector3(4.6, Y_MAIN, -5.6), NetPalette.GOLD_LIGHT, NEWSBOARD_TEX, 1.62, Vector2(0.5, 0.5), 1.85, false)
	_quest_board_sign = spawn_status_sign("QuestBoardSign", Vector3(4.6, Y_MAIN + 2.05, -5.6), "QUEST BOARD", NetPalette.GOLD_LIGHT)
	spawn_status_sign("Stairs2FSign", Vector3(10.6, Y_MAIN + 1.55, -1.4), "⬆ 2F CAFE", NetPalette.CORAL_LIGHT)
	spawn_point_light("LightEastSquare", Vector3(6.8, Y_MAIN + 2.4, -1.5), NetPalette.GOLD_LIGHT, 1.40, 7.6)
	spawn_iso_building("chip_arcade", "PIXELPOP ARCADE", "PLAY ARCADE", Vector3(7.5, Y_MAIN, 3.0), NetPalette.CORAL_MID, CHIP_ARCADE_TEX, 2.65, Vector2(1.5, 1.0), 2.85)
	_arcade_sign = spawn_status_sign("ArcadeStatusSign", Vector3(7.5, Y_MAIN + 2.85, 3.0), "CAPSULE DROP", NetPalette.CORAL_LIGHT)

func _build_b1_portals() -> void:
	spawn_floor_portal("to_b1_undercroft", "B1 UNDERCROFT", "DESCEND TO B1", Vector3(-9.6, Y_MARKET, 0.0), "net_b1_undercroft", Vector3(0.0, 0.45, 6.2), NetPalette.GOLD_LIGHT)
	spawn_status_sign("B1EntrySign", Vector3(-9.6, Y_MARKET + 1.55, 0.0), "▼ B1 UNDERCROFT", NetPalette.GOLD_LIGHT)

	if bool(Global.p2.get("b1_shortcut_open", false)):
		spawn_floor_portal("east_b1_shortcut", "B1 EAST SHORTCUT", "DESCEND TO B1", Vector3(9.4, Y_MAIN, 7.8), "net_b1_undercroft", Vector3(8.6, 0.50, 7.2), NetPalette.TEAL_LIGHT)
		spawn_status_sign("B1ShortcutSign", Vector3(9.4, Y_MAIN + 1.45, 7.8), "▼ B1 SHORTCUT", NetPalette.TEAL_LIGHT)

func _spawn_street_dressing() -> void:
	# Threshold mats in front of all 6 storefronts
	NetDecalBuilder.spawn_decal(self, "mat", Vector3(-6.75, Y_MARKET, -7.5), Vector2(1.05, 1.45), 90.0)
	NetDecalBuilder.spawn_decal(self, "mat", Vector3(-6.75, Y_MARKET, -3.5), Vector2(1.05, 1.45), 90.0)
	NetDecalBuilder.spawn_decal(self, "mat", Vector3(-6.75, Y_MARKET, 4.5), Vector2(1.05, 1.45), 90.0)
	NetDecalBuilder.spawn_decal(self, "mat", Vector3(7.5, Y_MAIN, -4.65), Vector2(1.45, 1.05), 0.0)
	NetDecalBuilder.spawn_decal(self, "mat", Vector3(7.5, Y_MAIN, 4.35), Vector2(1.45, 1.05), 0.0)
	NetDecalBuilder.spawn_decal(self, "mat", Vector3(17.0, Y_2F, -1.7), Vector2(1.35, 0.95), 0.0, Color(0.92, 0.88, 0.90))

	# Storm grates along avenues & weathered stone wear around amphitheater
	for gpos in [
		Vector3(-0.6, Y_MAIN, -2.2), Vector3(0.6, Y_MAIN, 6.2),
		Vector3(3.4, Y_MAIN, 0.6), Vector3(8.2, Y_MAIN, -0.6),
		Vector3(-5.6, Y_MARKET, 1.2)
	]:
		NetDecalBuilder.spawn_decal(self, "grate", gpos, Vector2(0.76, 0.76), 0.0)
	for cpos in [
		Vector3(-1.9, Y_CRYSTAL, 1.6), Vector3(1.8, Y_CRYSTAL, 4.3),
		Vector3(-2.6, Y_MAIN, -1.2), Vector3(2.8, Y_MAIN, 5.2)
	]:
		NetDecalBuilder.spawn_decal(self, "crack", cpos, Vector2(0.92, 0.92), randf_range(0.0, 360.0))

	# Scattered dusk leaves & pebbles across East Pocket Park
	for lpos in [
		Vector3(5.6, Y_MAIN, 6.2), Vector3(7.4, Y_MAIN, 8.2),
		Vector3(9.4, Y_MAIN, 6.4), Vector3(8.6, Y_MAIN, 8.4),
		Vector3(6.0, Y_MAIN, 8.3)
	]:
		NetDecalBuilder.spawn_decal(self, "leaves", lpos, Vector2(1.25, 1.25), randf_range(0.0, 360.0))

	# Perimeter & amphitheater-corner streetlamps (kept off foreground walklines)
	var lamp_specs: Array = [
		[Vector3(-3.6, Y_MAIN, 7.6), false],
		[Vector3(3.2, Y_MAIN, 7.8), true],
		[Vector3(-4.2, Y_MAIN, 0.4), true],
		[Vector3(4.2, Y_MAIN, 0.6), false],
		[Vector3(-2.8, Y_DAIS, -7.2), false],
		[Vector3(2.8, Y_DAIS, -7.2), false],
		[Vector3(9.8, Y_MAIN, -1.6), true]
	]
	for lspec in lamp_specs:
		spawn_street_lamp(lspec[0], CYBER_LAMP_TEX, NetPalette.GOLD_LIGHT, bool(lspec[1]))

	for planter_pos in [
		Vector3(-3.8, Y_MAIN, 6.4), Vector3(3.2, Y_MAIN, 5.4),
		Vector3(-9.8, Y_MARKET, -5.2), Vector3(5.6, Y_MAIN, 8.6),
		Vector3(9.8, Y_MAIN, 5.4), Vector3(-3.0, Y_DAIS, -9.2), Vector3(3.0, Y_DAIS, -9.2)
	]:
		spawn_sprite_prop("CyberPlanter", planter_pos, CYBER_PLANTER_TEX, 1.52, 0.34, 0.40, true)

	var bench_specs: Array = [
		["bench:amph_w", Vector3(-2.4, Y_CRYSTAL, 2.0)],
		["bench:amph_e", Vector3(2.4, Y_CRYSTAL, 4.0)],
		["bench:east_park", Vector3(8.2, Y_MAIN, 6.6)]
	]
	for bspec in bench_specs:
		spawn_interactable(str(bspec[0]), "PLAZA BENCH", "SIT & REST", bspec[1], NetPalette.GOLD_MID, PLAZA_BENCH_TEX, 0.64, 0.34, 0.40, false, 1.35)

	var park_tbl := spawn_sprite_prop("EastParkTable", Vector3(6.6, Y_MAIN, 7.6), CAFE_TABLE_TEX, 1.42, 0.42, 0.50, false)
	if park_tbl is Sprite3D:
		(park_tbl as Sprite3D).modulate = Color(0.68, 0.56, 0.54, 1.0)

	for pillar_pos in [
		Vector3(-2.6, Y_DAIS, -8.4), Vector3(2.6, Y_DAIS, -8.4),
		Vector3(-9.8, Y_MARKET, 1.6)
	]:
		spawn_sprite_prop("ServerPillar", pillar_pos, SERVER_PILLAR_TEX, 1.75, 0.38, 0.44, true)

func _build_2f_uplink_terrace() -> void:
	spawn_walkable_stairs("Stairs2F", Rect2(11.0, -1.0, 3.0, 2.0), Y_MAIN, Y_2F, "x", 7, NetPalette.GREEN_MID, NetPalette.IVORY_MID)
	spawn_walkable_platform("Deck2F", Vector2(17.0, 0.0), Vector2(6.0, 12.0), Y_2F, Color.WHITE, "2F", NetPalette.GREEN_MID, "west", Vector2(-1.0, 1.0), TILE_TERRACE_CEDAR, NetPalette.CEDAR_MID)
	spawn_point_light("LightCafe2F", Vector3(16.0, Y_2F + 1.8, 0.4), NetPalette.CORAL_LIGHT, 1.25, 6.6)
	spawn_ambient_motes("CafeMotes2F", Vector3(17.0, Y_2F + 0.4, -3.0), NetPalette.CORAL_LIGHT, 6, 0.85)

	spawn_iso_building("data_cafe", "BYTE & BREW CAFE", "BREW MENU", Vector3(17.0, Y_2F, -3.0), NetPalette.CORAL_MID, DATA_CAFE_TEX, 2.65, Vector2(1.0, 1.0), 2.85)
	_cafe_sign = spawn_status_sign("CafeStatusSign", Vector3(17.0, Y_2F + 2.85, -3.0), "⊕ BREW MENU", NetPalette.CORAL_LIGHT)
	var cafe_t1 := spawn_sprite_prop("CafeTable1", Vector3(15.5, Y_2F, 1.0), CAFE_TABLE_TEX, 1.42, 0.42, 0.50, false)
	var cafe_t2 := spawn_sprite_prop("CafeTable2", Vector3(18.0, Y_2F, 1.5), CAFE_TABLE_TEX, 1.42, 0.42, 0.50, false)
	if cafe_t1 is Sprite3D:
		(cafe_t1 as Sprite3D).modulate = Color(0.68, 0.56, 0.54, 1.0)
	if cafe_t2 is Sprite3D:
		(cafe_t2 as Sprite3D).modulate = Color(0.68, 0.56, 0.54, 1.0)

	spawn_iso_building("quest_board", "BOUNTY BOARD (2F)", "VIEW QUESTS", Vector3(18.5, Y_2F, 3.5), NetPalette.GOLD_MID, NEWSBOARD_TEX, 1.62, Vector2(0.5, 0.5), 1.80, false)
	spawn_iso_building("home_2f_terminal", "NET 2.0 LOGS", "READ LOGS", Vector3(15.5, Y_2F, 4.5), NetPalette.TEAL_MID, LORE_TERMINAL_TEX, 1.48, Vector2(0.5, 0.5), 1.50)

	spawn_street_lamp(Vector3(14.5, Y_2F, -2.5), CYBER_LAMP_TEX, NetPalette.CORAL_LIGHT, true)
	spawn_street_lamp(Vector3(14.5, Y_2F, 3.0), CYBER_LAMP_TEX, NetPalette.CORAL_LIGHT, false)
	spawn_sprite_prop("Planter2F_A", Vector3(15.0, Y_2F, -5.0), CYBER_PLANTER_TEX, 1.48, 0.30, 0.38, true)
	spawn_sprite_prop("Planter2F_B", Vector3(17.0, Y_2F, 5.2), CYBER_PLANTER_TEX, 1.48, 0.30, 0.38, true)

	spawn_quest_npc("barista", "BARISTA", NPC_BARISTA_TEX, 1.08, [Vector3(17.0, Y_2F, -1.2)], NetDialogueDB.get_npc_chatter("barista"), NetPalette.CORAL_MID)
	spawn_npc("NpcCafeRegular", NPC_CITIZEN_A_TEX, 1.08, [Vector3(16.8, Y_2F, 1.6)], NetDialogueDB.get_npc_chatter("terrace_a"), NetPalette.TEAL_MID, 0.0, false, null, Color.WHITE, "chat")

	if not bool(Global.p2.get("gold_md_2f_rooftop", false)):
		spawn_mystery_data("gold_md_2f_rooftop", "GOLD MYSTERY DATA", Vector3(19.0, Y_2F, -5.0), MYSTERY_DATA_GOLD_TEX, NetPalette.GOLD_LIGHT)

func _on_quest_changed_home(_qid: String = "") -> void:
	if is_instance_valid(self):
		_spawn_quest_nodes()

func _spawn_quest_nodes() -> void:
	var scanned: Array = Global.p2.get("mika_scanned_nodes", []) if Global.p2.get("mika_scanned_nodes") is Array else []
	var glitch_spots: Array = []
	for gspec in [
		{"key": "glitch_nw", "title": "FLICKERING LAMP (SW)", "pos": Vector3(-3.4, Y_MAIN, 7.2)},
		{"key": "glitch_ne", "title": "FLICKERING LAMP (SE)", "pos": Vector3(3.0, Y_MAIN, 7.4)},
		{"key": "glitch_sw", "title": "FLICKERING LAMP (W)", "pos": Vector3(-3.8, Y_MAIN, 0.6)},
		{"key": "glitch_se", "title": "FLICKERING LAMP (E)", "pos": Vector3(4.0, Y_MAIN, 0.8)}
	]:
		if not scanned.has(gspec["key"]):
			glitch_spots.append({
				"title": gspec["title"],
				"action": "CHECK LAMP",
				"pos": gspec["pos"],
				"color": NetPalette.TEAL_LIGHT,
				"tex": null,
				"fx_kind": "spark",
				"spot_key": gspec["key"]
			})

	var prisma_spots: Array = []
	if not NetInteractionHandler.is_qspot_collected("prisma_swatch_2f"):
		prisma_spots.append({"title": "DUSK SWATCH (2F CAFE)", "action": "SCAN SWATCH", "pos": Vector3(14.8, Y_2F, 1.6), "color": NetPalette.CORAL_LIGHT, "tex": MYSTERY_DATA_ECHO_TEX, "spot_key": "prisma_swatch_2f"})

	var hangout_spots: Array = []
	for hspec in [
		{"key": "iris_hang_fountain", "title": "VANTAGE: FOUNTAIN", "pos": Vector3(1.6, Y_CRYSTAL, 2.0)},
		{"key": "iris_hang_cafe", "title": "VANTAGE: 2F BALCONY", "pos": Vector3(14.8, Y_2F, -4.0)},
		{"key": "iris_hang_gate", "title": "VANTAGE: GATE OVERLOOK", "pos": Vector3(-1.8, Y_DAIS, -7.2)}
	]:
		if not NetInteractionHandler.is_qspot_collected(str(hspec["key"])):
			hangout_spots.append({"title": str(hspec["title"]), "action": "LOOK OUT", "pos": hspec["pos"], "color": NetPalette.GOLD_LIGHT, "tex": null, "fx_kind": "vantage", "spot_key": str(hspec["key"]), "height": 0.48})

	spawn_quest_collectibles({
		"glitch_node": glitch_spots,
		"data_tea": [
			{"title": "DATA TEA (2F)", "action": "PICK UP TEA", "pos": Vector3(16.0, Y_2F, -1.2), "color": NetPalette.CORAL_LIGHT, "tex": DATA_TEA_TEX, "height": 0.48}
		],
		"echo_frag_home": [
			{"title": "ECHO FRAGMENT (2F)", "action": "COLLECT ECHO", "pos": Vector3(16.8, Y_2F, 3.0), "color": NetPalette.TEAL_LIGHT, "tex": MYSTERY_DATA_ECHO_TEX, "height": 0.52}
		],
		"prisma_swatch": prisma_spots,
		"iris_hangout": hangout_spots
	})

	if QuestManager.get_state("pop_arcade_challenge") == "active" and int(QuestManager.get_progress("pop_arcade_challenge")[0]) < 1 and get_node_or_null("q_pop_arcade_node") == null:
		var snoozle_tex: Texture2D = BnAtlas.get_texture("v_snoozle")
		spawn_interactable("q_pop_arcade_node", "SNOOZLE EXHIBITION", "START MATCH", Vector3(6.0, Y_MAIN, 4.4), NetPalette.CORAL_LIGHT, snoozle_tex, 0.96, 0.35, 0.40)

func _maybe_spawn_clearance_intro() -> void:
	if StoryManager.is_ch1_complete() and StoryManager.is_net_tour_done() and not bool(Global.p2.get("ch2_clearance_intro_seen", false)):
		var intro := NetClearanceIntro.new()
		add_child(intro)

func _maybe_spawn_pixel_escort() -> void:
	if QuestManager.get_state("pixel_ran_away") == "active" and int(QuestManager.get_progress("pixel_ran_away")[0]) >= 1:
		var escort := NetPixelEscort.new()
		add_child(escort)
		escort.setup(get_player_node())

func _setup_iris_or_tour() -> void:
	if StoryManager.is_net_tour_done():
		var iris_tex: Texture2D = load("res://assets/sprites/net/ow_chars/ow_iris.png") as Texture2D
		if iris_tex == null:
			iris_tex = load(AgentRoster.IRIS_MODEL_PATH) as Texture2D
		if iris_tex == null:
			iris_tex = CharacterManager.get_model_texture("iris")
		var iris_ctx: Dictionary = {"ch2_active_sub": StoryManager.get_active_subchapter(2) if StoryManager.get_chapter() == 2 else 0}
		spawn_quest_npc("iris", "IRIS", iris_tex, 1.08, [Vector3(2.2, Y_MAIN, 6.2)], NetDialogueDB.get_npc_chatter("iris_idle", true, iris_ctx), NetPalette.TEAL_MID)
		return

	var wait_for_welcome := not bool(Global.p2.get("ch2_net20_intro_seen", false))
	var iris_guide := NetIrisGuide.new()
	add_child(iris_guide)
	iris_guide.setup(get_player_node(), true, wait_for_welcome)

	if _net_tab:
		iris_guide.tour_step_changed.connect(func(_idx: int, _total: int, obj: String):
			if _net_tab and _net_tab.has_method("set_tour_banner"):
				_net_tab.set_tour_banner(obj)
		)
		iris_guide.tour_stop_dialogue_state.connect(func(active: bool, focus_pos: Vector3):
			if _net_tab and _net_tab.has_method("set_camera_focus"):
				_net_tab.set_camera_focus(focus_pos, active)
		)
		iris_guide.tour_completed.connect(func():
			if _net_tab:
				if _net_tab.has_method("set_tour_banner"):
					_net_tab.set_tour_banner("")
				if _net_tab.has_method("set_guide_target"):
					_net_tab.set_guide_target(null)
			DialogueManager.play("ch2_1_tour_to_fw", func():
				UIManager.show_toast("✦ Subchapter 2.1 Complete! Head north to Quarantine Firewall.")
			)
		)
		if _net_tab.has_method("set_guide_target"):
			_net_tab.set_guide_target(iris_guide)

	if wait_for_welcome:
		Global.p2["ch2_net20_intro_seen"] = true
		Global.p2.erase("net_tour_skipped")
		SaveManager.save_game()
		DialogueManager.play("net_2_0_welcome", func():
			if not is_instance_valid(self):
				return
			if bool(Global.p2.get("net_tour_skipped", false)):
				Global.p2["net_iris_tour_done"] = true
				StoryManager.mark_subchapter_cleared(2, 1)
				SaveManager.save_game()
				if _net_tab:
					if _net_tab.has_method("set_tour_banner"):
						_net_tab.set_tour_banner("")
					if _net_tab.has_method("set_guide_target"):
						_net_tab.set_guide_target(null)
				if is_instance_valid(iris_guide):
					iris_guide.queue_free()
				var iris_idle_tex: Texture2D = load("res://assets/sprites/net/ow_chars/ow_iris.png") as Texture2D
				if iris_idle_tex == null:
					iris_idle_tex = CharacterManager.get_model_texture("iris")
				var iris_skip_ctx: Dictionary = {"ch2_active_sub": StoryManager.get_active_subchapter(2) if StoryManager.get_chapter() == 2 else 0}
				spawn_quest_npc("iris", "IRIS", iris_idle_tex, 1.08, [Vector3(2.2, Y_MAIN, 6.2)], NetDialogueDB.get_npc_chatter("iris_idle", true, iris_skip_ctx), NetPalette.TEAL_MID)
				UIManager.show_toast("✦ Net 2.0 is yours to explore! Head north to the Quarantine Firewall to meet Sentinel.")
			elif is_instance_valid(iris_guide):
				iris_guide.start_tour_walk()
		)
	else:
		iris_guide.start_tour_walk()

func _spawn_jack_in_pad(pos: Vector3) -> void:
	var pad := MeshInstance3D.new()
	pad.name = "JackInPad"
	var quad := QuadMesh.new()
	quad.size = Vector2(1.4, 1.4)
	pad.mesh = quad
	pad.rotation_degrees.x = -90.0
	var mat := ShaderMaterial.new()
	mat.shader = RING_FX_SHADER
	mat.set_shader_parameter("accent_color", NetPalette.TEAL_MID)
	mat.set_shader_parameter("mode", 1)
	mat.set_shader_parameter("intensity", 0.65)
	mat.set_shader_parameter("speed", 1.2)
	pad.material_override = mat
	pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pad.position = pos
	add_child(pad)

func refresh_hub_signs() -> void:
	if _fountain_sign:
		if not NetHubBuffService.is_crystal_claimed_today():
			_fountain_sign.text = "✦ BLESSING READY"
			_fountain_sign.modulate = NetPalette.GOLD_LIGHT
		else:
			var cry: Dictionary = NetHubBuffService.get_active_crystal_blessing()
			if not cry.is_empty():
				var cdef: Dictionary = cry["def"] as Dictionary
				_fountain_sign.text = "✦ %s (%d)" % [str(cdef.get("short", "SYNC")), int(cry["charges"])]
				_fountain_sign.modulate = cdef.get("color", NetPalette.TEAL_LIGHT) as Color
			else:
				_fountain_sign.text = "✦ SYNCED"
				_fountain_sign.modulate = NetPalette.TEAL_LIGHT
	if _cafe_sign:
		if not NetHubBuffService.is_daily_tea_claimed():
			_cafe_sign.text = "⊕ FREE TEA!"
			_cafe_sign.modulate = NetPalette.CORAL_LIGHT
		else:
			var cafe: Dictionary = NetHubBuffService.get_active_cafe_buff()
			if not cafe.is_empty():
				var ddef: Dictionary = cafe["def"] as Dictionary
				_cafe_sign.text = "⊕ %s (%d)" % [str(ddef.get("short", "BREW")), int(cafe["charges"])]
				_cafe_sign.modulate = ddef.get("color", NetPalette.CORAL_LIGHT) as Color
			else:
				_cafe_sign.text = "⊕ BREW MENU"
				_cafe_sign.modulate = NetPalette.CORAL_LIGHT
	if _quest_board_sign:
		var posted_cnt: int = QuestManager.get_posted_count()
		if posted_cnt > 0:
			_quest_board_sign.text = "≡ %d NEW JOBS!" % posted_cnt
			_quest_board_sign.modulate = NetPalette.GOLD_LIGHT
		else:
			_quest_board_sign.text = "QUEST BOARD"
			_quest_board_sign.modulate = NetPalette.TEAL_LIGHT
	if _arcade_sign:
		if str(Global.p2.get("pixelpop_free_day", "")) != Global.today_key():
			_arcade_sign.text = "★ FREE PULL!"
			_arcade_sign.modulate = NetPalette.GOLD_LIGHT
		else:
			var pstats: Variant = Global.p2.get("pixelpop_stats", {})
			var best_st: int = int((pstats as Dictionary).get("best_streak", 0)) if pstats is Dictionary else 0
			if best_st > 0:
				_arcade_sign.text = "BEST ×%d" % best_st
				_arcade_sign.modulate = NetPalette.CORAL_LIGHT
			else:
				_arcade_sign.text = "CAPSULE DROP"
				_arcade_sign.modulate = NetPalette.CORAL_LIGHT
	if _undernet_sign and is_instance_valid(_undernet_sign):
		var has_upass: bool = ModService.has_pass("undernet_pass")
		_undernet_sign.text = "▼ UNDERNET ALLEY" if has_upass else "⊘ UNDERNET (PASS)"
		_undernet_sign.modulate = Color(0.75, 0.52, 0.98) if has_upass else NetPalette.GOLD_LIGHT

func _spawn_daily_glitch_if_ready() -> void:
	if not NetExplorationService.is_daily_glitch_available():
		return
	var spec: Dictionary = NetExplorationService.get_daily_glitch_spec()
	var rv: Node3D = ROAMING_VIRUS_SCRIPT.new() as Node3D
	add_child(rv)
	rv.call("setup", "home_daily_glitch", "STRAY GLITCH (%s)" % str(spec.get("area_name", "PLAZA")).to_upper(), spec["waypoints"] as Array, spec["battle_config"] as Dictionary, NetPalette.CRIMSON, 1.45)
	rv.connect("engaged", _on_roaming_engaged)

func _on_roaming_engaged(_virus_id: String, bcfg: Dictionary) -> void:
	NetInteractionHandler.trigger_net_battle(self, _net_tab, bcfg)

func on_battle_returned(battle_id: String, victory: bool) -> void:
	if not victory:
		return
	if battle_id == "home_daily_glitch":
		NetExplorationService.mark_daily_glitch_cleared()
		var vn := get_node_or_null("Virus_home_daily_glitch")
		if vn:
			vn.queue_free()
		UIManager.show_toast("★ Home Base Glitch Purged! +10 Synapse & Plaza Restored!")
	elif battle_id == "q_pop_arcade_battle":
		UIManager.show_toast("★ Arcade Exhibition Won! High-five Pop beside PixelPop Arcade!")
		var pn := get_node_or_null("q_pop_arcade_node")
		if pn:
			pn.queue_free()

func on_interact(interact_id: String) -> void:
	if interact_id == "home_to_undernet" or interact_id == "portal:home_to_undernet":
		if not ModService.has_pass("undernet_pass"):
			SoundManager.play_cancel()
			UIManager.show_toast("⊘ Undernet Alley requires an Undernet Pass (Hex's Mod Forge, Subchapter 2.3).")
			return
		if _net_tab and _net_tab.has_method("change_floor"):
			_net_tab.change_floor("net_undernet_alley", Vector3(0.0, 0.0, 5.4))
		return
	if interact_id == "gold_md_2f_rooftop":
		Global.p2["gold_md_2f_rooftop"] = true
		InventoryManager.add_prompt("Heal", 1)
		InventoryManager.add_tokens(45, "gold_mystery_data")
		Global.add_exp(80)
		SaveManager.save_game()
		SoundManager.play_victory()
		var gnode := get_node_or_null("gold_md_2f_rooftop") as Node3D
		if gnode:
			spawn_collect_burst(gnode.position, NetPalette.GOLD_LIGHT, "★ +1 HEAL, +45 Tk, +80 EXP!")
			gnode.queue_free()
		UIManager.show_toast("★ Rooftop Gold Data: +1 Heal, +45 Tk & +80 EXP!")
		return
	NetInteractionHandler.handle_common_interaction(self, _net_tab, interact_id)

func _spawn_living_npcs(net_open: bool) -> void:
	spawn_quest_npc("kairo", "KAIRO", NPC_KAIRO_TEX, 1.08, [Vector3(-6.3, Y_MARKET, -3.4)], NetDialogueDB.get_npc_chatter("kairo", net_open), NetPalette.GOLD_MID)
	spawn_quest_npc("hex", "HEX", NPC_HEX_TEX, 1.08, [Vector3(-6.3, Y_MARKET, -7.2)], NetDialogueDB.get_npc_chatter("hex", net_open, {"mods_unlocked": ModService.is_mods_unlocked()}), NetPalette.COBALT_LIGHT)
	spawn_quest_npc("prisma", "PRISMA", NPC_PRISMA_TEX, 1.08, [Vector3(-6.3, Y_MARKET, 4.6)], NetDialogueDB.get_npc_chatter("prisma", net_open), NetPalette.GREEN_LIGHT)
	spawn_quest_npc("handler", "HANDLER", NPC_HANDLER_TEX, 1.08, [Vector3(7.5, Y_MAIN, -4.4)], NetDialogueDB.get_npc_chatter("handler", net_open), NetPalette.GREEN_MID)
	spawn_quest_npc("pop", "POP", NPC_POP_TEX, 1.08, [Vector3(7.5, Y_MAIN, 4.6)], NetDialogueDB.get_npc_chatter("pop", net_open), NetPalette.CORAL_MID)

	spawn_quest_npc("byte", "BYTE", NPC_CITIZEN_A_TEX, 1.08, [
		Vector3(-2.6, Y_MAIN, -4.4), Vector3(2.2, Y_MAIN, -4.4), Vector3(2.2, Y_MAIN, -1.0), Vector3(-2.6, Y_MAIN, -1.0)
	], NetDialogueDB.get_npc_chatter("byte", net_open), NetPalette.TEAL_MID, 1.32, NPC_CITIZEN_A_WALK_TEX)
	spawn_quest_npc("nori", "NORI", NPC_CITIZEN_B_TEX, 1.08, [
		Vector3(4.6, Y_MAIN, 4.2), Vector3(4.6, Y_MAIN, -1.8), Vector3(5.4, Y_MAIN, -1.8), Vector3(5.4, Y_MAIN, 4.2)
	], NetDialogueDB.get_npc_chatter("nori", net_open), NetPalette.CORAL_MID, 1.35, NPC_CITIZEN_B_WALK_TEX)
	spawn_quest_npc("ren", "REN", NPC_CITIZEN_A_TEX, 1.08, [
		Vector3(-2.8, Y_MAIN, 7.6), Vector3(-1.4, Y_MAIN, 6.2), Vector3(1.6, Y_MAIN, 6.2), Vector3(2.8, Y_MAIN, 7.6)
	], NetDialogueDB.get_npc_chatter("ren", net_open), NetPalette.GREEN_MID, 1.26, NPC_CITIZEN_A_WALK_TEX, Color(0.88, 1.0, 0.92))
	spawn_quest_npc("mika", "MIKA", NPC_CITIZEN_B_TEX, 1.08, [
		Vector3(-2.8, Y_MAIN, -5.2), Vector3(4.4, Y_MAIN, -5.2), Vector3(4.4, Y_MAIN, -4.4), Vector3(-2.8, Y_MAIN, -4.4)
	], NetDialogueDB.get_npc_chatter("mika", net_open), NetPalette.GOLD_MID, 1.30, NPC_CITIZEN_B_WALK_TEX, Color(1.0, 0.94, 0.86))

	if bool(Global.p2.get("pixel_rescued", false)):
		spawn_npc("RescuedPixel", PIXEL_PET_TEX, 0.52, [
			Vector3(5.4, Y_MAIN, 6.4), Vector3(7.4, Y_MAIN, 6.4)
		], ["BEEP ✦", "HAPPY!"], NetPalette.TEAL_LIGHT, 1.5, false)

	spawn_npc("HoverDrone1", HOVER_DRONE_TEX, 0.60, [
		Vector3(-5.2, 1.55, -5.6), Vector3(5.2, 1.15, -5.6), Vector3(5.2, 1.15, 6.2), Vector3(-5.2, 1.55, 6.2)
	], NetDialogueDB.get_npc_chatter("drone_perimeter"), NetPalette.TEAL_MID, 1.75, true)

func _spawn_daily_and_secret_md() -> void:
	var claimed := NetInteractionHandler.get_today_claimed_md()
	var pool: Array[Vector3] = [
		Vector3(-6.2, Y_MARKET, -8.6),
		Vector3(9.6, Y_MAIN, -8.4),
		Vector3(-9.8, Y_MARKET, 2.4),
		Vector3(9.6, Y_MAIN, 5.8),
		Vector3(-3.2, Y_MAIN, 8.6),
		Vector3(4.8, Y_MAIN, -8.4)
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = Time.get_date_string_from_system().hash() + 901
	var idx_a := rng.randi() % pool.size()
	var idx_b := (idx_a + 1 + (rng.randi() % (pool.size() - 1))) % pool.size()
	if not claimed.has("md_west"):
		spawn_mystery_data("md_west", "MYSTERY DATA", pool[idx_a], MYSTERY_DATA_TEX, NetPalette.GREEN_MID)
	if not claimed.has("md_east"):
		spawn_mystery_data("md_east", "MYSTERY DATA", pool[idx_b], MYSTERY_DATA_TEX, NetPalette.TEAL_MID)
