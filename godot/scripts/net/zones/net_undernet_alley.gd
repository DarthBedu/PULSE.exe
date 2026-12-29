extends NetZoneBase
class_name NetUndernetAlleyZone

## Sculpted multi-elevation Undernet Alley beneath Net 2.0 Home Base:
## - Central Alley (y = 0.0) with crates, informants, and roaming virus packs
## - Raised North Safehouse Terrace (y = +0.45) hosting Noir
## - Sunken West Drainage Sump (y = -0.35) with timed pulsing laser & Gold Mystery Data
## - Raised East Black-Market Catwalk (y = +0.45) with crates, amber lanterns, & hidden cache
## Tuned for MOD builds and farming Void Prism / Flux Coil Prompt upgrade materials.

const Y_SUMP: float = -0.35
const Y_MAIN: float = 0.0
const Y_CATWALK: float = 0.45
const Y_NOIR: float = 0.45

const TILE_UNDERCROFT_SLATE: Texture2D = preload("res://assets/sprites/net/tiles/tile_undercroft_slate.png")
const TILE_PLAZA_IVORY: Texture2D = preload("res://assets/sprites/net/tiles/tile_plaza_ivory.png")
const SERVER_PILLAR_TEX: Texture2D = preload("res://assets/sprites/net/server_pillar.png")
const CYBER_LAMP_TEX: Texture2D = preload("res://assets/sprites/net/cyber_lamp.png")
const NPC_NOIR_TEX: Texture2D = preload("res://assets/sprites/net/ow_chars/noir.png")
const NPC_CITIZEN_A_TEX: Texture2D = preload("res://assets/sprites/net/ow_chars/ow_citizen_a.png")
const NPC_CITIZEN_B_TEX: Texture2D = preload("res://assets/sprites/net/ow_chars/ow_citizen_b.png")
const MYSTERY_DATA_GOLD_TEX: Texture2D = preload("res://assets/sprites/net/mystery_data_gold.png")
const ROAMING_VIRUS_SCRIPT: Script = preload("res://scripts/net/net_roaming_virus.gd")
const LASER_PULSE_SCRIPT: Script = preload("res://scripts/net/net_laser_pulse.gd")

func _on_enter_zone() -> void:
	var bounds := Vector2(8.0, 7.6)
	set_zone_atmosphere("undernet")
	set_room_theme(Color.WHITE, bounds, TILE_UNDERCROFT_SLATE, 1.0, Vector2(16.0, 15.0), Color(0.62, 0.48, 0.88), NetPalette.GOLD_LIGHT)
	NetTerrainBuilder.hide_flat_base_floor(self)
	set_player_spawn(Vector3(0.0, Y_MAIN, 5.4))

	spawn_cyberspace_abyss(Color(0.55, 0.42, 0.82), "undercroft")
	_build_sculpted_terrain()
	NetExplorationService.spawn_zone_hidden_caches(self, _node_id)

	spawn_surface_patch("AlleyWalk", Vector2(0.0, 1.8), Vector2(3.0, 8.8), TILE_PLAZA_IVORY, Y_MAIN + 0.008, Color(0.55, 0.52, 0.64))
	spawn_ambient_motes("AlleyMotes", Vector3(0.0, Y_NOIR + 0.45, -4.4), Color(0.85, 0.65, 0.35), 10, 1.1)

	# Alley crates with camera sightline dither fade
	var wmat := create_pixel_trim_material(Color("#1B1E36"), Color("#383C4F"), Color(0.65, 0.48, 0.92), 0.16, 40.0, true)
	var p := get_player_node()
	if p and p.has_method("register_floor_shader_material"):
		p.register_floor_shader_material(wmat)
	for wspec in [
		[Rect2(-3.8, -1.6, 1.2, 1.8), "AlleyCrateNW", Y_MAIN],
		[Rect2(2.6, -1.6, 1.2, 1.8), "AlleyCrateNE", Y_MAIN],
		[Rect2(5.2, -1.2, 1.4, 1.6), "CatwalkCrate", Y_CATWALK]
	]:
		var r: Rect2 = wspec[0]
		var wy: float = float(wspec[2])
		var b := spawn_prop_box(str(wspec[1]), Vector3(r.position.x + r.size.x * 0.5, wy, r.position.y + r.size.y * 0.5), Vector3(r.size.x, 1.10, r.size.y), Color("#1B1E36"))
		b.material_override = wmat
		register_rect_obstacle(r)

	# South Return Portal -> Home Base SE Alley Gate
	spawn_floor_portal("undernet_to_home", "RETURN → HOME BASE", "TO HOME BASE", Vector3(0.0, Y_MAIN, 5.8), "net_2_0_home", Vector3(8.2, 0.0, 5.4), NetPalette.TEAL_LIGHT)

	# Timed pulsing laser in West Drainage Sump guarding Gold Mystery Data
	var pulse: Node3D = LASER_PULSE_SCRIPT.new()
	pulse.name = "AlleyWestLaserPulse"
	pulse.position = Vector3(-6.1, Y_SUMP, 0.2)
	add_child(pulse)
	pulse.call("setup", 3.2, true, Color(0.82, 0.45, 1.0), 1.7, 1.4, 0.55, 2)
	if not bool(Global.p2.get("gold_md_undernet_sump", false)):
		spawn_mystery_data("gold_md_undernet_sump", "GOLD MYSTERY DATA", Vector3(-6.1, Y_SUMP, -3.6), MYSTERY_DATA_GOLD_TEX, NetPalette.GOLD_LIGHT)

	# Decals: puddles, grates, cracks
	for ppos in [Vector3(-1.2, Y_MAIN, 3.2), Vector3(-6.0, Y_SUMP, 2.2), Vector3(1.4, Y_MAIN, 0.4)]:
		NetDecalBuilder.spawn_decal(self, "puddle", ppos, Vector2(1.25, 1.25), randf_range(0.0, 360.0))
	for gpos in [Vector3(0.0, Y_MAIN, 1.4), Vector3(-6.0, Y_SUMP, -1.6)]:
		NetDecalBuilder.spawn_decal(self, "grate", gpos, Vector2(0.84, 0.84), 0.0)
	for cpos in [Vector3(6.0, Y_CATWALK, -2.0), Vector3(-1.6, Y_NOIR, -4.6)]:
		NetDecalBuilder.spawn_decal(self, "crack", cpos, Vector2(0.95, 0.95), randf_range(0.0, 360.0))

	for sp in [Vector3(-7.4, Y_SUMP, -4.2), Vector3(7.4, Y_CATWALK, -4.2), Vector3(-3.6, Y_MAIN, 5.4), Vector3(3.6, Y_MAIN, 5.4)]:
		spawn_sprite_prop("AlleyPillar", sp, SERVER_PILLAR_TEX, 1.75, 0.40, 0.44, true)
	for lp in [Vector3(-2.0, Y_MAIN, 3.8), Vector3(2.0, Y_MAIN, 3.8), Vector3(-1.8, Y_NOIR, -4.8), Vector3(1.8, Y_NOIR, -4.8), Vector3(6.2, Y_CATWALK, 2.8)]:
		spawn_street_lamp(lp, CYBER_LAMP_TEX, Color(0.95, 0.72, 0.35), false)

	# Noir's Safehouse Terrace (North raised deck)
	spawn_status_sign("NoirAlleySign", Vector3(0.0, Y_NOIR + 2.25, -5.8), "NOIR'S BACK ALLEY // INTEL", Color("#D8DCE6"))
	spawn_point_light("NoirAlleyLight", Vector3(0.0, Y_NOIR + 2.1, -4.8), Color(0.95, 0.78, 0.45), 1.6, 6.2)
	spawn_quest_npc("noir", "NOIR", NPC_NOIR_TEX, 1.08, [Vector3(0.0, Y_NOIR, -5.2)], NetDialogueDB.get_npc_chatter("noir"), Color("#D8DCE6"))

	# Shady criminal-alley informants
	spawn_npc("AlleyInformantA", NPC_CITIZEN_A_TEX, 1.08, [Vector3(-5.8, Y_SUMP, 3.8)], [
		"Keep your tokens close and your MODs closer.",
		"Weird packets been bleeding through the floor all week."
	], Color(0.65, 0.68, 0.78), 0.0, false)
	spawn_npc("AlleyInformantB", NPC_CITIZEN_B_TEX, 1.08, [Vector3(6.2, Y_CATWALK, 1.8)], [
		"Tally's the only one who knows what's real down here.",
		"Don't pick a fight without RAM upgrades—viruses hit like trucks."
	], Color(0.65, 0.68, 0.78), 0.0, false)

	# 3 Per-Visit Respawning Undernet Virus Variants (farm Void Prism / Flux Coil!)
	var packs := [
		{
			"id": "un_alley_stalker", "label": "UNDERNET STALKER (LV 7)",
			"pts": [Vector3(-1.8, Y_MAIN, 2.8), Vector3(1.8, Y_MAIN, 2.8)],
			"cfg": {
				"id": "un_alley_stalker", "area": "task", "arena_theme": "undercroft",
				"name": "UNDERNET // ALLEY STALKER",
				"enemies": [["blotch_un", 4, 0], ["klaxon_un", 5, 2]],
				"traps": {"1,1": "spike", "2,0": "lava"},
				"reward": "Breaker", "tokens": 95, "exp": 260
			}
		},
		{
			"id": "un_alley_enforcer", "label": "ALLEY ENFORCER (LV 8)",
			"pts": [Vector3(1.8, Y_MAIN, -0.4), Vector3(-1.8, Y_MAIN, -0.4)],
			"cfg": {
				"id": "un_alley_enforcer", "area": "task", "arena_theme": "undercroft",
				"name": "UNDERNET // ALLEY ENFORCER",
				"enemies": [["husk_un", 4, 0], ["rootkit_un", 5, 2]],
				"traps": {"1,0": "ice", "1,2": "spike"},
				"reward": "Barrier", "tokens": 110, "exp": 290
			}
		},
		{
			"id": "un_alley_broker_bug", "label": "BLACK-MARKET BUG (LV 8)",
			"pts": [Vector3(6.2, Y_CATWALK, -2.0), Vector3(6.2, Y_CATWALK, -4.0)],
			"cfg": {
				"id": "un_alley_broker_bug", "area": "task", "arena_theme": "undercroft",
				"name": "UNDERNET // BLACK-MARKET BUG",
				"enemies": [["keylogger_un", 4, 0], ["klaxon_un", 5, 1], ["blotch_un", 5, 2]],
				"traps": {"0,1": "overclock", "2,1": "spike"},
				"reward": "Spread", "tokens": 120, "exp": 310
			}
		}
	]
	for sp in packs:
		var vid: String = str(sp["id"])
		var cleared: bool = _net_tab != null and _net_tab.has_method("is_visit_enemy_cleared") and bool(_net_tab.call("is_visit_enemy_cleared", _node_id, vid))
		if cleared:
			continue
		var rv: Node3D = ROAMING_VIRUS_SCRIPT.new()
		add_child(rv)
		rv.call("setup", vid, str(sp["label"]), sp["pts"], sp["cfg"], Color(0.75, 0.42, 0.96), 1.50)
		rv.connect("engaged", _on_roaming_engaged)

func _build_sculpted_terrain() -> void:
	# 1. Central Alley (y = 0.0)
	var alley_openings: Array[Rect2] = [
		Rect2(-1.4, -3.0, 2.8, 1.0),
		Rect2(-4.4, 1.4, 0.8, 2.0),
		Rect2(3.6, 1.4, 0.8, 2.0)
	]
	NetTerrainBuilder.spawn_sculpted_deck(
		self, "AlleyCentral", Vector2(0.0, 1.8), Vector2(8.4, 9.6), Y_MAIN, 0.95,
		TILE_UNDERCROFT_SLATE, NetPalette.SLATE_LIGHT, Color(0.68, 0.50, 0.92), "ALLEY", Color.WHITE,
		{"north": [Vector2(-1.4, 1.4)], "west": [Vector2(1.4, 3.4)], "east": [Vector2(1.4, 3.4)]}
	)
	NetTerrainBuilder.spawn_retaining_ledge_collisions(self, Rect2(-4.2, -3.0, 8.4, 9.6), ["west", "east"], alley_openings)

	# 2. Raised North Safehouse Terrace (y = +0.45)
	var noir_openings: Array[Rect2] = [Rect2(-1.4, -3.0, 2.8, 1.0)]
	NetTerrainBuilder.spawn_sculpted_deck(
		self, "NoirTerrace", Vector2(0.0, -5.0), Vector2(8.4, 4.0), Y_NOIR, 1.35,
		TILE_UNDERCROFT_SLATE, NetPalette.SLATE_MID, NetPalette.GOLD_LIGHT, "NOIR", Color(0.95, 0.92, 0.98),
		{"south": [Vector2(-1.4, 1.4)]}
	)
	NetTerrainBuilder.spawn_retaining_ledge_collisions(self, Rect2(-4.2, -7.0, 8.4, 4.0), ["south", "west", "east"], noir_openings)

	# 3. Sunken West Drainage Sump (y = -0.35)
	NetTerrainBuilder.spawn_sculpted_deck(
		self, "AlleyWestSump", Vector2(-6.1, 0.2), Vector2(3.8, 10.0), Y_SUMP, 0.65,
		TILE_UNDERCROFT_SLATE, NetPalette.SLATE_DARK, Color(0.75, 0.45, 0.96), "UN-W", Color(0.84, 0.80, 0.96),
		{"east": [Vector2(1.4, 3.4)]}
	)

	# 4. Raised East Black-Market Catwalk (y = +0.45)
	NetTerrainBuilder.spawn_sculpted_deck(
		self, "AlleyEastCatwalk", Vector2(6.1, 0.2), Vector2(3.8, 10.0), Y_CATWALK, 1.35,
		TILE_UNDERCROFT_SLATE, NetPalette.SLATE_LIGHT, Color(0.95, 0.72, 0.35), "UN-E", Color(0.96, 0.90, 0.82),
		{"west": [Vector2(1.4, 3.4)]}
	)

	# 5. Staircases LAST so height priority resolves cleanly
	spawn_walkable_stairs("NoirStairs", Rect2(-1.4, -3.0, 2.8, 1.2), Y_NOIR, Y_MAIN, "z", 4, NetPalette.GOLD_LIGHT, NetPalette.SLATE_MID)
	spawn_walkable_stairs("WestSumpStairs", Rect2(-4.6, 1.4, 1.0, 2.0), Y_SUMP, Y_MAIN, "x", 3, Color(0.75, 0.45, 0.96), NetPalette.SLATE_MID)
	spawn_walkable_stairs("EastCatwalkStairs", Rect2(3.6, 1.4, 1.0, 2.0), Y_MAIN, Y_CATWALK, "x", 3, Color(0.95, 0.72, 0.35), NetPalette.SLATE_MID)

	NetTerrainBuilder.spawn_corner_buttresses(self, [
		Vector3(-8.0, Y_SUMP, -4.8), Vector3(-8.0, Y_SUMP, 5.2),
		Vector3(-4.2, Y_NOIR, -7.0), Vector3(4.2, Y_NOIR, -7.0),
		Vector3(8.0, Y_CATWALK, -4.8), Vector3(8.0, Y_CATWALK, 5.2)
	], 1.70, NetPalette.SLATE_DARK, Color(0.68, 0.50, 0.92))

func _on_roaming_engaged(_vid: String, cfg: Dictionary) -> void:
	NetInteractionHandler.trigger_net_battle(self, _net_tab, cfg)

func on_battle_returned(battle_id: String, victory: bool) -> void:
	if not victory:
		return
	var vn := get_node_or_null("Virus_" + battle_id)
	if vn:
		vn.queue_free()
	UIManager.show_toast("✦ Undernet threat cleared! Re-enter alley to hunt again.")

func on_interact(interact_id: String) -> void:
	NetInteractionHandler.handle_common_interaction(self, _net_tab, interact_id)
