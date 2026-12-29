extends Node

## Global CharacterManager autoload.
## Provides 1-line factories for reusable CharacterPortrait / CharacterModel scenes,
## unified texture/metadata lookups (Iris + all playable agents), and tagged shortcuts.

const PORTRAIT_SCENE: PackedScene = preload("res://scenes/character/character_portrait.tscn")
const MODEL_SCENE: PackedScene = preload("res://scenes/character/character_model.tscn")

var _registered_portraits: Dictionary = {}
var _registered_models: Dictionary = {}
var _npc_bust_cache: Dictionary = {}

func _exit_tree() -> void:
	_registered_portraits.clear()
	_registered_models.clear()
	_npc_bust_cache.clear()

const NPC_PORTRAIT_SPECS: Dictionary = {
	"kairo":     {"sprite": "ow_kairo.png",     "role": "PROMPT MART",    "accent": Color("#D99338"), "crop": Rect2(10, 0, 44, 44)},
	"hex":       {"sprite": "ow_hex.png",       "role": "MOD FORGE",      "accent": Color("#5E6885"), "crop": Rect2(10, 0, 44, 44)},
	"prisma":    {"sprite": "ow_prisma.png",    "role": "BOUTIQUE",       "accent": Color("#6B8C70"), "crop": Rect2(10, 0, 44, 44)},
	"barista":   {"sprite": "ow_barista.png",   "role": "BYTE & BREW",    "accent": Color("#B55469"), "crop": Rect2(10, 0, 44, 44)},
	"pop":       {"sprite": "ow_pop.png",       "role": "PIXELPOP",       "accent": Color("#E38C9C"), "crop": Rect2(10, 0, 44, 44)},
	"handler":   {"sprite": "ow_handler.png",   "role": "GUILD DESK",     "accent": Color("#6B8C70"), "crop": Rect2(10, 0, 44, 44)},
	"sentinel":  {"sprite": "ow_sentinel.png",  "role": "FIREWALL WATCH", "accent": Color("#D99338"), "crop": Rect2(10, 0, 44, 44)},
	"archivist": {"sprite": "ow_archivist.png", "role": "ARCHIVE 01",     "accent": Color("#7CE0DB"), "crop": Rect2(10, 0, 44, 44)},
	"byte":      {"sprite": "ow_citizen_a.png", "role": "DECK TINKERER",  "accent": Color("#339EA6"), "crop": Rect2(10, 0, 44, 44)},
	"ren":       {"sprite": "ow_citizen_a.png", "role": "COURIER",        "accent": Color("#6B8C70"), "crop": Rect2(10, 0, 44, 44)},
	"nori":      {"sprite": "ow_citizen_b.png", "role": "RESIDENT",       "accent": Color("#E38C9C"), "crop": Rect2(10, 0, 44, 44)},
	"mika":      {"sprite": "ow_citizen_b.png", "role": "NEWSBOARD",      "accent": Color("#FFD078"), "crop": Rect2(10, 0, 44, 44)},
	"noir":      {"sprite": "noir.png",         "portrait": "res://assets/sprites/characters/noir/portrait.png", "talk_sheet": "res://assets/sprites/characters/noir/portrait_talk_sheet.png", "role": "INTEL BROKER", "accent": Color("#D8DCE6"), "crop": Rect2(10, 0, 44, 44), "faces_right": true},
}

func get_npc_portrait_info(speaker_key: String) -> Dictionary:
	var key: String = speaker_key.strip_edges().to_lower()
	if not NPC_PORTRAIT_SPECS.has(key):
		return {}
	var spec: Dictionary = NPC_PORTRAIT_SPECS[key] as Dictionary
	var override_path: String = str(spec.get("portrait", "res://assets/sprites/net/portraits/%s.png" % key))
	var talk_sheet_path: String = str(spec.get("talk_sheet", ""))
	var tex: Texture2D = null
	var talk_tex: Texture2D = null
	var is_dedicated: bool = false
	if _npc_bust_cache.has(key):
		var cached: Dictionary = _npc_bust_cache[key] as Dictionary
		tex = cached.get("texture", null) as Texture2D
		talk_tex = cached.get("talk_sheet", null) as Texture2D
		is_dedicated = bool(cached.get("is_portrait", false))
	elif ResourceLoader.exists(override_path):
		tex = load(override_path) as Texture2D
		if talk_sheet_path != "" and ResourceLoader.exists(talk_sheet_path):
			talk_tex = load(talk_sheet_path) as Texture2D
		if tex != null:
			is_dedicated = true
			_npc_bust_cache[key] = {"texture": tex, "talk_sheet": talk_tex, "is_portrait": true}
	else:
		var sheet_path: String = "res://assets/sprites/net/ow_chars/%s" % str(spec["sprite"])
		if ResourceLoader.exists(sheet_path):
			var base_tex: Texture2D = load(sheet_path) as Texture2D
			if base_tex != null:
				var atlas := AtlasTexture.new()
				atlas.atlas = base_tex
				atlas.region = spec["crop"] as Rect2
				tex = atlas
				_npc_bust_cache[key] = {"texture": tex, "talk_sheet": null, "is_portrait": false}
	if tex == null:
		return {}
	return {
		"texture": tex,
		"talk_sheet": talk_tex,
		"accent": spec["accent"] as Color,
		"role": str(spec["role"]),
		"is_portrait": is_dedicated,
		"faces_right": bool(spec.get("faces_right", false))
	}


# --- Factory Helpers ---

func create_portrait(cid: String = "iris", emotion: String = "neutral", min_size: Vector2 = Vector2(82, 82), show_frame: bool = true) -> CharacterPortrait:
	var p: CharacterPortrait = PORTRAIT_SCENE.instantiate()
	p.custom_minimum_size = min_size
	p.show_frame = show_frame
	p.set_character(cid, emotion)
	return p


func create_iris_portrait(emotion: String = "neutral", talking: bool = false, min_size: Vector2 = Vector2(82, 82), show_frame: bool = true) -> CharacterPortrait:
	var p := create_portrait("iris", emotion, min_size, show_frame)
	if talking:
		p.talk(emotion)
	return p


func create_agent_portrait(emotion: String = "neutral", talking: bool = false, min_size: Vector2 = Vector2(82, 82), show_frame: bool = true) -> CharacterPortrait:
	var p := create_portrait("active", emotion, min_size, show_frame)
	if talking:
		p.talk(emotion)
	return p


func create_model(cid: String = "active", min_size: Vector2 = Vector2(180, 180), breathing: bool = true) -> CharacterModel:
	var m: CharacterModel = MODEL_SCENE.instantiate()
	m.custom_minimum_size = min_size
	m.idle_breathing = breathing
	m.set_character(cid)
	return m


# --- Direct Texture & Metadata Helpers ---

func resolve_id(cid: String) -> String:
	var key := cid.strip_edges().to_lower()
	if key == "active":
		return Global.get_character_id()
	if AgentRoster.is_iris(key):
		return "iris"
	return AgentRoster.resolve_id(key)


func get_portrait_texture(cid: String = "active", emotion: String = "neutral", pose: String = "idle", talk_step: int = 0) -> Texture2D:
	return AgentRoster.get_any_portrait_expression(resolve_id(cid), emotion, pose, talk_step)


func get_iris_texture(emotion: String = "neutral", pose: String = "idle", talk_step: int = 0) -> Texture2D:
	return AgentRoster.get_iris_portrait_expr(emotion, pose, talk_step)


func get_model_texture(cid: String = "active") -> Texture2D:
	return AgentRoster.get_any_model(resolve_id(cid))

func get_walk_texture(cid: String = "active") -> Texture2D:
	var id := resolve_id(cid)
	var p := "res://assets/sprites/characters/%s/walk.png" % id
	if ResourceLoader.exists(p):
		return load(p) as Texture2D
	return null


func get_battle_frames(cid: String = "active") -> SpriteFrames:
	return AgentRoster.get_battle_frames(resolve_id(cid))


func get_accent(cid: String = "active") -> Color:
	return AgentRoster.get_accent_for(resolve_id(cid))


func get_emotions(cid: String = "active") -> Array[String]:
	return AgentRoster.get_emotions_for(resolve_id(cid))


func get_celebrate_textures(cid: String = "active") -> Array[Texture2D]:
	return AgentRoster.get_celebrate_textures(resolve_id(cid))


func get_celebrate_frames(cid: String = "active") -> SpriteFrames:
	return AgentRoster.get_celebrate_frames(resolve_id(cid))


const ULTIMATE_IMPACT_SPECS: Dictionary = {
	"irene": {"move_name": "GUNBLAZED", "color": Color(1.0, 0.65, 0.20)},
	"sera": {"move_name": "CHECKMATE", "color": Color(0.95, 0.25, 0.45)},
	"rook": {"move_name": "BULWARK SWEEP", "color": Color(0.25, 0.95, 0.85)},
}

const POKE_RESPONSES: Dictionary = {
	"sera": [
		["smug", "\"All variables accounted for. Checkmate in three moves, Operator.\""],
		["happy", "\"Good to see you focused. Shall we review our next move?\""],
		["think", "\"Interesting timing... Let's plan the next engagement carefully.\""],
		["blush", "\"A-Ah—I wasn't expecting a tap right now. Focus, Operator.\""],
		["neutral", "\"My grimoire is synced. Point the way and I'll handle the board.\""],
	],
	"irene": [
		["tsundere", "\"Hmph. Don't poke me like a toy—I've got a loaded mag, you know.\""],
		["blush", "\"I-It's not like I was waiting for you to port in or anything...\""],
		["smug", "\"Keep your hands steady, Operator. Let's go clear some viruses.\""],
		["surprised", "\"Hey! Watch it! ...Fine, what do you need?\""],
		["happy", "\"Not bad. At least you're paying attention today.\""],
	],
	"rook": [
		["neutral", "\"Standing by, Operator. Perimeter is secure.\""],
		["happy", "\"Good form today. Keep that momentum going.\""],
		["smug", "\"My Bulwark shield is charged. Point me at the breach.\""],
		["think", "\"Let's check the task queue before we port in.\""],
		["surprised", "\"Hmm? Need something, Operator?\""],
	],
}


func get_ultimate_impact_spec(cid: String = "active") -> Dictionary:
	var key := resolve_id(cid)
	return ULTIMATE_IMPACT_SPECS.get(key, {"move_name": "ULTIMATE", "color": get_accent(key)})


func get_poke_response(cid: String = "active") -> Dictionary:
	var key := resolve_id(cid)
	var lines: Array = POKE_RESPONSES.get(key, [])
	if lines.is_empty():
		return {"emotion": "happy", "line": "\"All subroutines optimal. Operator, lead the way!\""}
	var pick: Array = lines.pick_random()
	return {"emotion": str(pick[0]), "line": str(pick[1])}


func get_snack_line(cid: String, healed: int, cost: int) -> String:
	match resolve_id(cid):
		"irene":
			return "\"Thanks, Operator. Integrity patched +%d (-%d Tk).\"" % [healed, cost]
		"sera":
			return "\"Appreciated, Operator. PET HP restored +%d (-%d Tk).\"" % [healed, cost]
		"rook":
			return "\"Solid fuel. Integrity up +%d (-%d Tk).\"" % [healed, cost]
		_:
			return "\"Snack absorbed! PET HP +%d (-%d Tk).\"" % [healed, cost]


# --- Scene-Registered Shortcuts ---

func register_portrait(tag: String, portrait: CharacterPortrait) -> void:
	if portrait == null:
		return
	_registered_portraits[tag] = portrait
	var cb := unregister_portrait.bind(tag, portrait)
	if not portrait.tree_exited.is_connected(cb):
		portrait.tree_exited.connect(cb)


func unregister_portrait(tag: String, portrait: CharacterPortrait = null) -> void:
	if not _registered_portraits.has(tag):
		return
	if portrait == null or _registered_portraits[tag] == portrait:
		_registered_portraits.erase(tag)


func register_model(tag: String, model: CharacterModel) -> void:
	if model == null:
		return
	_registered_models[tag] = model
	var cb := unregister_model.bind(tag, model)
	if not model.tree_exited.is_connected(cb):
		model.tree_exited.connect(cb)


func unregister_model(tag: String, model: CharacterModel = null) -> void:
	if not _registered_models.has(tag):
		return
	if model == null or _registered_models[tag] == model:
		_registered_models.erase(tag)


func get_portrait(tag: String) -> CharacterPortrait:
	var p = _registered_portraits.get(tag, null)
	return p if is_instance_valid(p) else null


func get_model(tag: String) -> CharacterModel:
	var m = _registered_models.get(tag, null)
	return m if is_instance_valid(m) else null


func speak(tag: String, emotion: String = "neutral", duration: float = 0.0) -> void:
	var p := get_portrait(tag)
	if p == null:
		push_warning("CharacterManager: No portrait registered for tag '%s'." % tag)
		return
	p.talk(emotion, duration)


func stop(tag: String) -> void:
	var p := get_portrait(tag)
	if p:
		p.stop_talking()


func set_expression(tag: String, emotion: String) -> void:
	var p := get_portrait(tag)
	if p:
		p.set_emotion(emotion)


func iris_speak(emotion: String = "neutral", duration: float = 0.0) -> void:
	speak("iris", emotion, duration)


func iris_stop() -> void:
	stop("iris")


func iris_expression(emotion: String) -> void:
	set_expression("iris", emotion)

var _agent_profiles: Dictionary = {}

func _ensure_agent_profiles() -> void:
	if not _agent_profiles.is_empty():
		return
	for res in DataRegistry.load_dir("res://data/agents"):
		if res is AgentProfile:
			var prof := res as AgentProfile
			_agent_profiles[prof.id] = prof

func get_agent_profile(agent_id: String = "active") -> AgentProfile:
	_ensure_agent_profiles()
	var key := Global.get_character_id() if agent_id == "active" else agent_id
	if _agent_profiles.has(key):
		return _agent_profiles[key] as AgentProfile
	return _agent_profiles.get("irene", null) as AgentProfile

func get_all_agent_profiles() -> Array[AgentProfile]:
	_ensure_agent_profiles()
	var out: Array[AgentProfile] = []
	for p in _agent_profiles.values():
		if p is AgentProfile:
			out.append(p as AgentProfile)
	return out
