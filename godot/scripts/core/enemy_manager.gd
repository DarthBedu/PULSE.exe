extends Node

## Global EnemyManager autoload — single source of truth for virus/boss definitions,
## encounter config builders, bestiary intel, counter hints, and skill summaries.

const EXCLUDED_BESTIARY_IDS: Array[String] = ["dummy", "trojan_tut"]

const STORY_TRIAL_PRESETS: Dictionary = {
	0: {
		"area": "task", "name": "CH 1.6 // GATEKEEPER",
		"enemies": [["gatekeeper", 4, 1]],
		"traps": {"1,1": "overclock", "2,0": "spike", "2,2": "spike"},
		"reward": "Barrier", "boss": true, "wave": 0, "wave_key": "0",
		"scrap": "s02", "next_chapter": 2, "tokens": 90, "exp": 180
	}
}

const ENEMY_TIPS: Dictionary = {
	"worm": "WORM CLONES ITSELF — FINISH IT FAST",
	"trojan": "TROJAN DISGUISE ABSORBS 1ST HIT",
	"gatekeeper": "GATEKEEPER: FIREWALL ROW BARRAGE & SUMMONS",
	"lacuna": "LACUNA: MEMORY VOIDS & DISMISSED DEBUFF (PARRY TO CLEAR)",
	"adware": "ADWARE GREYS OUT YOUR PROMPTS",
	"ransomware": "RANSOMWARE LOCKS PROMPTS",
	"phishing": "PHISHING FADES. HIT IT WHEN VISIBLE",
	"blob": "BLOB: DODGE THE ACID SHOT",
	"spike": "SPIKEBUG DASHES DOWN A LANE",
	"tank": "TANK: HEAVY SHELL, WATCH THE LANE",
	"drone": "DRONE FIRES RAPID PULSES",
	"snoozle": "SNOOZLE: 2X DAMAGE WHILE ASLEEP",
	"backlog": "BACKLOG GROWS OVER TIME. BE FAST",
	"blotch": "BLOTCH GREYS PROMPTS",
	"mothball": "MOTHBALL DROPS SPIKE TRAPS",
	"klaxon": "KLAXON ECHOES: EXPECT A DOUBLE SHOT",
	"nightjar": "NIGHTJAR GOES DARK. USE LANTERN",
	"husk": "HUSK IS ARMORED. USE BREAKER",
	"blotch_un": "SHADE BLOTCH: UNDERNET VARIANT — FAST FADE & GREYS PROMPTS",
	"klaxon_un": "SIREN KLAXON: UNDERNET VARIANT — HEAVY DOUBLE ECHO",
	"husk_un": "IRON HUSK: UNDERNET VARIANT — REINFORCED ARMOR",
	"rootkit_un": "DEEP ROOTKIT: UNDERNET VARIANT — HIGH-HP BRUISER",
	"keylogger_un": "CIPHER KEYLOGGER: UNDERNET VARIANT — ECHO & PROMPT GREY",
}

const ENEMY_HABITATS: Dictionary = {
	"worm": "CH 1 STORY / DEEP SCAN",
	"adware": "CH 1 STORY / DEEP SCAN",
	"trojan": "CH 1 STORY / DEEP SCAN",
	"ransomware": "CH 1 STORY / DEEP SCAN",
	"phishing": "CH 1 STORY / DEEP SCAN",
	"rootkit": "CH 1 STORY / DEEP SCAN",
	"keylogger": "CH 1 STORY / DEEP SCAN",
	"gatekeeper": "CH 1.6 BOSS / DAILY PATROL",
	"blob": "SECTOR PATROLS / DEEP SCAN",
	"spike": "SECTOR PATROLS / DEEP SCAN",
	"tank": "SECTOR PATROLS / DEEP SCAN",
	"drone": "SECTOR PATROLS / DEEP SCAN",
	"snoozle": "SECTOR PATROLS / DEEP SCAN",
	"backlog": "SECTOR PATROLS / DEEP SCAN",
	"nag": "SECTOR PATROLS / DEEP SCAN",
	"undone": "SECTOR PATROLS / DEEP SCAN",
	"mothball": "SECTOR BOSS / DEEP SCAN",
	"overlord": "SECTOR BOSS / DEEP SCAN",
	"klaxon": "QUARANTINE / DMZ (CH 2.2+)",
	"blotch": "QUARANTINE / DMZ (CH 2.2+)",
	"husk": "QUARANTINE / DMZ (CH 2.2+)",
	"blotch_un": "UNDERNET ALLEY (CH 2.4+)",
	"klaxon_un": "UNDERNET ALLEY (CH 2.4+)",
	"husk_un": "UNDERNET ALLEY (CH 2.4+)",
	"rootkit_un": "UNDERNET ALLEY (CH 2.4+)",
	"keylogger_un": "UNDERNET ALLEY (CH 2.4+)",
	"nightjar": "OLD NET ARCHIVE (CH 2.6+)",
	"lacuna": "DMZ / OLD NET (CH 2.2+)",
}

func get_habitat_hint(vid: String) -> String:
	return str(ENEMY_HABITATS.get(vid, "TENSOR GRID PATROLS"))

var _tips_seen: Dictionary = {}


func _ready() -> void:
	if not EventManager.enemy_intel_event.is_connected(_on_enemy_intel_event):
		EventManager.enemy_intel_event.connect(_on_enemy_intel_event)


func _on_enemy_intel_event(virus_id: String, event_kind: StringName) -> void:
	Global.record_enemy_intel(virus_id, String(event_kind))


func get_enemy_def(vid: String) -> Dictionary:
	return VirusDatabase.get_virus(vid)


func get_virus_frames(vid: String) -> SpriteFrames:
	var v: Dictionary = get_enemy_def(vid)
	var art_id: String = str(v.get("art", vid))
	return BnAtlas.get_virus_frames(art_id)


func get_virus_preview_tex(vid: String) -> Texture2D:
	var sf := get_virus_frames(vid)
	if sf and sf.has_animation("idle") and sf.get_frame_count("idle") > 0:
		return sf.get_frame_texture("idle", 0)
	return null


func get_sorted_bestiary_ids() -> Array[String]:
	var regulars: Array[String] = []
	var bosses: Array[String] = []
	for k in VirusDatabase.TYPES.keys():
		var vid := str(k)
		if vid in EXCLUDED_BESTIARY_IDS:
			continue
		var v: Dictionary = VirusDatabase.TYPES[vid]
		if bool(v.get("boss", false)):
			bosses.append(vid)
		else:
			regulars.append(vid)
	regulars.sort()
	bosses.sort()
	var out: Array[String] = []
	out.append_array(regulars)
	out.append_array(bosses)
	return out


func get_intel(vid: String) -> Dictionary:
	return Global.get_enemy_intel(vid)


func get_spawn_tip(vid: String) -> String:
	if ENEMY_TIPS.has(vid) and not _tips_seen.has(vid):
		_tips_seen[vid] = true
		return str(ENEMY_TIPS[vid])
	return ""


func get_counter_hint(v_data: Dictionary, v_id: String) -> String:
	var tt := str(v_data.get("tele_type", "STRIKE")).to_upper()
	if float(v_data.get("dark_every", 0.0)) > 0.0:
		return "GOES DARK: WAIT, THEN HIT"
	if tt == "SWEEP":
		return "BOSS SWEEP: WATCH THE LANES"
	if bool(v_data.get("ram", false)) or "trojan" in v_id:
		return "DASHES: PARRY IT"
	if tt == "ECHO" or float(v_data.get("echo", 0.0)) > 0.0:
		return "HITS TWICE: PARRY BOTH"
	if float(v_data.get("fade_for", 0.0)) > 0.0:
		return "FADES: HIT WHEN VISIBLE"
	if tt == "LOCK":
		return "LOCKS CHIPS: PARRY THE LOCK"
	if float(v_data.get("greys", 0.0)) > 0.0:
		return "GREYS CHIPS: PARRY THE DRAIN"
	return "STRIKE: SIDESTEP OR PARRY"


func get_ability_lines(e: Dictionary) -> String:
	var a: Array[String] = []
	var tt: String = str(e.get("tele_type", "STRIKE")).to_upper()
	a.append("%s attack" % tt.capitalize())
	if bool(e.get("boss", false)): a.append("Boss sweep")
	if bool(e.get("ram", false)): a.append("Ram dash")
	if float(e.get("echo", 0.0)) > 0.0: a.append("Echo repeat")
	if float(e.get("dark_every", 0.0)) > 0.0: a.append("Goes dark")
	if float(e.get("fade_for", 0.0)) > 0.0: a.append("Cloaks")
	if float(e.get("greys", 0.0)) > 0.0: a.append("Greys tiles")
	if float(e.get("mark_every", 0.0)) > 0.0: a.append("Marks you")
	if float(e.get("revive", 0.0)) > 0.0: a.append("Revives once")
	if int(e.get("sleep_every", 0)) > 0: a.append("Sleep strike")
	if float(e.get("spread_every", 0.0)) > 0.0: a.append("Clones itself")
	if float(e.get("grow_every", 0.0)) > 0.0: a.append("Grows stronger over time")
	if bool(e.get("disguise", false)): a.append("Disguise absorbs 1st hit")
	if bool(e.get("encrypt", false)): a.append("Encrypts Prompts & drains Compute")
	if float(e.get("drawer_every", 0.0)) > 0.0: a.append("Memory Voids & Dismissed fizzle")
	return ", ".join(a)


func get_skill_summary(v: Dictionary) -> String:
	var parts: Array[String] = []
	var tt := str(v.get("tele_type", "STRIKE")).to_upper()
	if bool(v.get("ram", false)) or tt in ["DASH", "RAM"]:
		parts.append("Lane Dash Rush (Parryable)")
	if float(v.get("echo", 0.0)) > 0.0 or tt == "ECHO":
		parts.append("Echo Double-Shot (fires twice)")
	if float(v.get("dark_every", 0.0)) > 0.0 or float(v.get("fade_for", 0.0)) > 0.0:
		parts.append("Stealth Cloak (use Disrupt/Lantern)")
	if float(v.get("mark_every", 0.0)) > 0.0:
		parts.append("Drops Spike Traps on player tiles")
	if float(v.get("greys", 0.0)) > 0.0 or tt in ["LOCK", "DRAIN"]:
		parts.append("Locks/Greys Battle Prompts")
	if int(v.get("sleep_every", 0)) > 0:
		parts.append("Naps periodically (2× Wake-up DMG)")
	if float(v.get("revive", 0.0)) > 0.0:
		parts.append("Revives once at 50% HP")
	if tt == "SWEEP":
		parts.append("Wide Multi-Lane Boss Sweep")
	if str(v.get("summon", "")) != "":
		parts.append("Summons %s adds" % str(v.get("summon", "")).to_upper())
	if float(v.get("spread_every", 0.0)) > 0.0:
		parts.append("Clones itself")
	if float(v.get("grow_every", 0.0)) > 0.0:
		parts.append("Grows stronger over time")
	if bool(v.get("disguise", false)):
		parts.append("Disguise absorbs 1st hit")
	if bool(v.get("encrypt", false)):
		parts.append("Encrypts Prompts & drains Compute")
	if float(v.get("drawer_every", 0.0)) > 0.0:
		parts.append("Memory Voids & Dismissed fizzle")
	if parts.is_empty():
		parts.append("Telegraphed %s attack" % tt)
	var vid: String = str(v.get("id", ""))
	if vid != "":
		var mat_id: String = PromptUpgradeService.get_enemy_material_id(vid)
		parts.append("Drops %s" % PromptUpgradeService.get_material_name(mat_id))
	return " • ".join(parts)


func has_story_trial(wave: int) -> bool:
	return STORY_TRIAL_PRESETS.has(wave)


func build_story_trial_config(wave: int) -> Dictionary:
	if not STORY_TRIAL_PRESETS.has(wave):
		return {}
	var preset: Dictionary = STORY_TRIAL_PRESETS[wave].duplicate(true)
	preset["id"] = "%s_wave_%d" % [preset["area"], wave]
	return preset


func build_sector_battle_config(arg1, arg2 = null) -> Dictionary:
	var sector_id := "task"
	var node_idx := 0
	if arg2 != null:
		sector_id = str(arg1)
		node_idx = int(arg2)
	else:
		var w := int(arg1)
		match w:
			0, 1: sector_id = "task"
			2: sector_id = "body"
			3: sector_id = "memory"
			4: sector_id = "undernet"
			5: sector_id = "core"
			_: sector_id = "task"
		node_idx = w

	var db_sector_id := "boss" if sector_id == "core" else sector_id
	var sec: Dictionary = VirusDatabase.get_sector(db_sector_id)
	var nets: Array = sec.get("nets", [])
	var net: Dictionary = nets[node_idx % nets.size()] if not nets.is_empty() else {}
	var is_boss := bool(net.get("boss", false))
	var scale_lvl: int = LevelManager.get_level() if LevelManager else Global.level
	var hp_mult: float = 1.0 + float(maxi(0, scale_lvl - 1)) * 0.12
	var dmg_mult: float = 1.0 + float(maxi(0, scale_lvl - 1)) * 0.08

	return {
		"id": "%s_node_%d" % [sector_id, node_idx],
		"area": "core" if sector_id == "boss" else sector_id,
		"name": "%s (LV %d)" % [str(net.get("name", "%s NODE %d" % [sector_id.to_upper(), node_idx + 1])), scale_lvl],
		"enemies": net.get("enemies", [["trojan", 4, 1]]).duplicate(true),
		"traps": net.get("traps", {}).duplicate(true),
		"reward": str(net.get("reward", "Cannon")),
		"boss": is_boss,
		"wave": 4 if is_boss else (node_idx % 4),
		"wave_key": str(node_idx),
		"enemy_scale_level": scale_lvl,
		"hp_mult": hp_mult,
		"dmg_mult": dmg_mult,
		"tokens": 30 + node_idx * 10 + scale_lvl * 4,
		"exp": 60 + node_idx * 15 + scale_lvl * 10
	}
