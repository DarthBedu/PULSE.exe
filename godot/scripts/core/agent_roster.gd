extends RefCounted
class_name AgentRoster

## Single source of truth for all predefined playable agents in PULSE.
## Every character has a unified pack under res://assets/sprites/characters/<id>/:
##   - portrait.png : Top bar mini avatar, Talk tab portrait, Agent Persona card
##   - model.png    : PET stage companion, Onboarding & Switcher preview
##   - battle.png   : 26-frame Tensor Grid combat strip (149x133 per frame, 3874x133 total)
##
## Players choose a predefined character here and may still set any custom agent name.

const DEFAULT_ID: String = "irene"
const CHAR_ROOT: String = "res://assets/sprites/characters"

const FRAME_W: int = 149
const FRAME_H: int = 133
const FRAME_COUNT: int = 26

const ANIM_DEFS: Array = [
	["idle", [0, 1, 2, 3, 4, 5, 6, 7], true, 8.0],
	["move", [8, 9, 10], false, 14.0],
	["shoot", [11, 12, 13], false, 12.0],
	["charge", [14, 15, 16, 17, 18, 19], true, 12.0],
	["sword", [20, 21, 22, 23], false, 14.0],
	["hurt", [24, 25], false, 8.0],
]

const ROSTER: Array = [
	{
		"id": "irene",
		"name": "Irene",
		"role": "Gunner // Tsundere",
		"tagline": "Quickshot 4-burst | Gunblazed 8-burst | Run-and-Gun & Dodge Snap-Shot",
		"personality": "matured_tsundere",
		"voice_profile": "irene",
		"standard_attack": "quickshot",
		"charged_attack": "gunblazed",
		"passive": "prompt_crit_5x",
		"portrait_sheet": "res://assets/sprites/characters/irene/portrait_sheet.png",
		"portrait_frame_w": 128,
		"celebrate_sheet": "res://assets/sprites/characters/irene/celebrate.png",
		"celebrate_frame_w": 128,
		"portrait_emotions": {
			"neutral": {"idle": 0, "talk": [1, 3, 1], "blink": 13},
			"happy": {"idle": 17, "talk": [14, 18, 16], "blink": 13},
			"smug": {"idle": 15, "talk": [16, 15, 14], "blink": 13},
			"angry": {"idle": 12, "talk": [2, 19, 4], "blink": 6},
			"tsundere": {"idle": 10, "talk": [11, 5, 12], "blink": 13},
			"blush": {"idle": 5, "talk": [11, 9, 10], "blink": 13},
			"surprised": {"idle": 9, "talk": [8, 9, 3], "blink": 13},
			"think": {"idle": 4, "talk": [7, 1, 4], "blink": 6},
			"sad": {"idle": 23, "talk": [20, 23, 6], "blink": 23},
			"hurt": {"idle": 21, "talk": [20, 22, 21], "blink": 21},
		},
		"accent": Color("#FF9E3D"),
	},
	{
		"id": "sera",
		"name": "Sera",
		"role": "Strategist // Grimoire",
		"tagline": "Tactical Mark (+20% dmg) | Checkmate! (All-Board) | +1 Hand & Parry Chess Trap",
		"personality": "tactical_strategist",
		"voice_profile": "sera",
		"standard_attack": "tactical_mark",
		"charged_attack": "checkmate",
		"passive": "mastermind",
		"portrait_sheet": "res://assets/sprites/characters/sera/portrait_sheet.png",
		"portrait_frame_w": 128,
		"celebrate_sheet": "res://assets/sprites/characters/sera/celebrate.png",
		"celebrate_frame_w": 128,
		"portrait_emotions": {
			"neutral": {"idle": 0, "talk": [1, 7, 1], "blink": 2},
			"happy": {"idle": 8, "talk": [4, 8, 1], "blink": 2},
			"smug": {"idle": 3, "talk": [9, 3, 7], "blink": 2},
			"think": {"idle": 5, "talk": [10, 5, 7], "blink": 2},
			"angry": {"idle": 11, "talk": [12, 11, 10], "blink": 2},
			"surprised": {"idle": 6, "talk": [6, 7, 6], "blink": 2},
			"blush": {"idle": 13, "talk": [13, 7, 13], "blink": 2},
			"tsundere": {"idle": 13, "talk": [13, 9, 3], "blink": 2},
			"sad": {"idle": 14, "talk": [14, 7, 14], "blink": 2},
			"hurt": {"idle": 15, "talk": [15, 14, 15], "blink": 15},
		},
		"accent": Color("#E84A5F"),
	},
	{
		"id": "rook",
		"name": "Rook",
		"role": "Guard // Stoic",
		"tagline": "Anchor Shot (heavy) | Bulwark Sweep (knockback) | Ice Anchor & Parry Shockwave",
		"personality": "steady_stoic",
		"voice_profile": "rook",
		"standard_attack": "anchor_shot",
		"charged_attack": "bulwark_sweep",
		"passive": "iron_guard_15",
		"portrait_sheet": "res://assets/sprites/characters/rook/portrait_sheet.png",
		"portrait_frame_w": 128,
		"celebrate_sheet": "res://assets/sprites/characters/rook/celebrate.png",
		"celebrate_frame_w": 128,
		# 16-frame pixel-locked anime expression layout (same structure as Sera).
		"portrait_emotions": {
			"neutral": {"idle": 0, "talk": [1, 7, 1], "blink": 2},
			"happy": {"idle": 8, "talk": [4, 8, 1], "blink": 2},
			"smug": {"idle": 3, "talk": [9, 3, 7], "blink": 2},
			"think": {"idle": 5, "talk": [10, 5, 7], "blink": 2},
			"angry": {"idle": 11, "talk": [12, 11, 10], "blink": 2},
			"surprised": {"idle": 6, "talk": [6, 7, 6], "blink": 2},
			"blush": {"idle": 13, "talk": [13, 7, 13], "blink": 2},
			"tsundere": {"idle": 13, "talk": [13, 9, 3], "blink": 2},
			"sad": {"idle": 14, "talk": [14, 7, 14], "blink": 2},
			"hurt": {"idle": 15, "talk": [15, 14, 15], "blink": 15},
		},
		"accent": Color("#46C8B4"),
	},
]

const IRIS_PORTRAIT_SHEET: String = "res://assets/sprites/characters/iris/portrait_sheet.png"
const IRIS_PORTRAIT_FALLBACK: String = "res://assets/sprites/characters/iris/portrait.png"
const IRIS_PORTRAIT_TALK: String = "res://assets/sprites/characters/iris/portrait_talk.png"
const IRIS_MODEL_PATH: String = "res://assets/sprites/characters/iris/model.png"
const IRIS_MODEL_FRAME_W: int = 128
const IRIS_ACCENT: Color = Color(1.0, 0.85, 0.25)
const IRIS_PORTRAIT_FRAME_W: int = 128
const IRIS_EMOTIONS: Dictionary = {
	"neutral": {"idle": 0, "talk": [0, 1, 0], "blink": 2},
	"smug": {"idle": 4, "talk": [3, 4, 3], "blink": 5},
	"surprised": {"idle": 9, "talk": [9, 10, 9], "blink": 11},
	"sad": {"idle": 12, "talk": [12, 13, 12], "blink": 14},
	"angry": {"idle": 15, "talk": [15, 16, 15], "blink": 17},
	"happy": {"idle": 18, "talk": [18, 19, 18], "blink": 20},
	"think": {"idle": 21, "talk": [21, 22, 21], "blink": 23},
}

static var _tex_cache: Dictionary = {}
static var _frames_cache: Dictionary = {}
static var _expr_cache: Dictionary = {}

static func clear_caches() -> void:
	_tex_cache.clear()
	_frames_cache.clear()
	_expr_cache.clear()
	_celebrate_cache.clear()

static func get_iris_portrait_expr(emotion: String = "neutral", pose: String = "idle", talk_step: int = 0) -> Texture2D:
	var sheet := _load_tex(IRIS_PORTRAIT_SHEET)
	if sheet == null:
		return _load_tex(IRIS_PORTRAIT_FALLBACK)
	var emo_key := emotion.strip_edges().to_lower()
	if not IRIS_EMOTIONS.has(emo_key):
		emo_key = "neutral"
	var spec: Dictionary = IRIS_EMOTIONS.get(emo_key, {"idle": 0, "talk": [1], "blink": 2})
	var frame_idx: int = int(spec.get("idle", 0))
	if pose == "blink":
		frame_idx = int(spec.get("blink", frame_idx))
	elif pose == "talk":
		var t_arr: Array = spec.get("talk", [frame_idx])
		if not t_arr.is_empty():
			frame_idx = int(t_arr[posmod(talk_step, t_arr.size())])
	var fh: int = sheet.get_height()
	var max_frames: int = maxi(1, int(sheet.get_width() / IRIS_PORTRAIT_FRAME_W))
	frame_idx = clampi(frame_idx, 0, max_frames - 1)
	var cache_key := "iris_expr_%d" % frame_idx
	if _expr_cache.has(cache_key):
		return _expr_cache[cache_key]
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = Rect2(frame_idx * IRIS_PORTRAIT_FRAME_W, 0, IRIS_PORTRAIT_FRAME_W, fh)
	_expr_cache[cache_key] = atlas
	return atlas


static func is_iris(cid: String) -> bool:
	return cid.strip_edges().to_lower() == "iris"


static func get_iris_portrait() -> Texture2D:
	return _load_tex(IRIS_PORTRAIT_FALLBACK)


static func get_iris_portrait_talk() -> Texture2D:
	var tex := _load_tex(IRIS_PORTRAIT_TALK)
	if tex == null:
		tex = get_iris_portrait()
	return tex


static func get_iris_model() -> Texture2D:
	var sheet := _load_tex(IRIS_MODEL_PATH)
	if sheet == null:
		return get_iris_portrait()
	if sheet.get_width() > IRIS_MODEL_FRAME_W:
		var cache_key := "iris_model_frame_0"
		if _expr_cache.has(cache_key):
			return _expr_cache[cache_key]
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(0, 0, IRIS_MODEL_FRAME_W, sheet.get_height())
		_expr_cache[cache_key] = atlas
		return atlas
	return sheet


static func get_iris_model_frames() -> Array[Texture2D]:
	var sheet := _load_tex(IRIS_MODEL_PATH)
	var out: Array[Texture2D] = []
	if sheet != null and sheet.get_width() > IRIS_MODEL_FRAME_W:
		var fw := IRIS_MODEL_FRAME_W
		var fh := sheet.get_height()
		var count: int = maxi(1, int(sheet.get_width() / fw))
		for i in range(count):
			var cache_key := "iris_model_frame_%d" % i
			if _expr_cache.has(cache_key):
				out.append(_expr_cache[cache_key])
			else:
				var atlas := AtlasTexture.new()
				atlas.atlas = sheet
				atlas.region = Rect2(i * fw, 0, fw, fh)
				_expr_cache[cache_key] = atlas
				out.append(atlas)
		return out
	var fallback := get_iris_model()
	if fallback != null:
		out.append(fallback)
	return out


static func get_any_portrait(cid: String) -> Texture2D:
	if is_iris(cid):
		return get_iris_portrait()
	return get_portrait(cid)


static func get_any_portrait_expression(cid: String, emotion: String = "neutral", pose: String = "idle", talk_step: int = 0) -> Texture2D:
	if is_iris(cid):
		return get_iris_portrait_expr(emotion, pose, talk_step)
	return get_portrait_expression(cid, emotion, pose, talk_step)


static func get_any_model(cid: String) -> Texture2D:
	if is_iris(cid):
		return get_iris_model()
	return get_model(cid)


static func get_emotions_for(cid: String) -> Array[String]:
	var out: Array[String] = []
	var dict: Dictionary = IRIS_EMOTIONS if is_iris(cid) else get_character(cid).get("portrait_emotions", {})
	for k in dict.keys():
		out.append(str(k))
	return out


static func get_accent_for(cid: String) -> Color:
	if is_iris(cid):
		return IRIS_ACCENT
	return get_character(cid).get("accent", Color(0.25, 0.85, 1.0))


static func get_all() -> Array:
	return ROSTER


static func get_ids() -> Array[String]:
	var out: Array[String] = []
	for entry in ROSTER:
		out.append(str(entry["id"]))
	return out


static func has_character(cid: String) -> bool:
	for entry in ROSTER:
		if str(entry["id"]) == cid:
			return true
	return false


static func resolve_id(cid: String) -> String:
	if has_character(cid):
		return cid
	return DEFAULT_ID


static func get_character(cid: String) -> Dictionary:
	var key := resolve_id(cid)
	for entry in ROSTER:
		if str(entry["id"]) == key:
			return entry
	return ROSTER[0]

static func get_playstyle_card(cid: String) -> Dictionary:
	match resolve_id(cid):
		"sera":
			return {
				"name": "SERA",
				"role": "STRATEGIST",
				"basic": "Tactical Mark (+20% dmg on hit foe)",
				"ult": "Checkmate! (hits entire enemy grid)",
				"passive": "Mastermind (+12% Compute on Prompt/Parry)",
				"trait": "Hand holds 6 Prompts · Perfect Parry arms a Chess Trap (28 DMG)"
			}
		"rook":
			return {
				"name": "ROOK",
				"role": "GUARD",
				"basic": "Anchor Shot (slow, heavy hit)",
				"ult": "Bulwark Sweep (pierce, knockback + 1.5s shield)",
				"passive": "Iron Guard (-15% damage taken)",
				"trait": "No Ice slip while guarding · Perfect Parry pushes front row back"
			}
		_:
			return {
				"name": "IRENE",
				"role": "GUNNER",
				"basic": "Quickshot (rapid 4-burst)",
				"ult": "Gunblazed (8-burst crit barrage)",
				"passive": "12% Prompt Crit (2.25× damage)",
				"trait": "25% faster step after shooting · Last-second dodge fires free Snap-Shot"
			}


static func infer_id_from_legacy_look(look: Dictionary) -> String:
	var explicit := str(look.get("character_id", ""))
	if has_character(explicit):
		return explicit
	return DEFAULT_ID


static func get_portrait_path(cid: String) -> String:
	return "%s/%s/portrait.png" % [CHAR_ROOT, resolve_id(cid)]


static func get_model_path(cid: String) -> String:
	return "%s/%s/model.png" % [CHAR_ROOT, resolve_id(cid)]


static func get_battle_path(cid: String) -> String:
	return "%s/%s/battle.png" % [CHAR_ROOT, resolve_id(cid)]


static func _load_tex(res_path: String) -> Texture2D:
	if _tex_cache.has(res_path):
		return _tex_cache[res_path]
	var tex: Texture2D = null
	if ResourceLoader.exists(res_path):
		var loaded = load(res_path)
		if loaded is Texture2D:
			tex = loaded
	if tex == null:
		var abs_path := ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_path):
			var img := Image.load_from_file(abs_path)
			if img != null:
				tex = ImageTexture.create_from_image(img)
	if tex != null:
		_tex_cache[res_path] = tex
	return tex


static func get_portrait(cid: String) -> Texture2D:
	var tex := _load_tex(get_portrait_path(cid))
	if tex == null and resolve_id(cid) != DEFAULT_ID:
		tex = _load_tex(get_portrait_path(DEFAULT_ID))
	return tex


static func has_expression_sheet(cid: String) -> bool:
	var entry := get_character(cid)
	return str(entry.get("portrait_sheet", "")) != ""


## Returns an animated emotion/talking portrait frame when the character has a portrait_sheet (e.g. Irene),
## or falls back cleanly to their static portrait.png.
## pose: "idle" | "normal" | "talk" | "blink"
static func get_portrait_expression(cid: String, emotion: String = "neutral", pose: String = "idle", talk_step: int = 0) -> Texture2D:
	var key := resolve_id(cid)
	var entry := get_character(key)
	var sheet_path := str(entry.get("portrait_sheet", ""))
	if sheet_path == "":
		return get_portrait(key)
	var sheet := _load_tex(sheet_path)
	if sheet == null:
		return get_portrait(key)
	var emotions: Dictionary = entry.get("portrait_emotions", {})
	var emo_key := emotion.strip_edges().to_lower()
	if not emotions.has(emo_key):
		emo_key = "neutral"
	var spec: Dictionary = emotions.get(emo_key, {"idle": 0, "talk": [1], "blink": 0})
	var frame_idx: int = int(spec.get("idle", 0))
	if pose == "blink":
		frame_idx = int(spec.get("blink", frame_idx))
	elif pose == "talk":
		var t_arr: Array = spec.get("talk", [frame_idx])
		if not t_arr.is_empty():
			frame_idx = int(t_arr[posmod(talk_step, t_arr.size())])
	var fw: int = int(entry.get("portrait_frame_w", 128))
	var fh: int = sheet.get_height()
	var max_frames: int = maxi(1, int(sheet.get_width() / maxi(1, fw)))
	frame_idx = clampi(frame_idx, 0, max_frames - 1)
	var cache_key := "expr_%s_%d" % [key, frame_idx]
	if _expr_cache.has(cache_key):
		return _expr_cache[cache_key]
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = Rect2(frame_idx * fw, 0, fw, fh)
	_expr_cache[cache_key] = atlas
	return atlas


static func get_model(cid: String) -> Texture2D:
	var tex := _load_tex(get_model_path(cid))
	if tex == null and resolve_id(cid) != DEFAULT_ID:
		tex = _load_tex(get_model_path(DEFAULT_ID))
	return tex


static var _celebrate_cache: Dictionary = {}

## Returns an array of celebration animation frames (e.g. Irene's 4-frame celebration strip),
## or a 1-element fallback containing model.png for characters without a celebration sheet.
static func get_celebrate_textures(cid: String) -> Array[Texture2D]:
	var key := resolve_id(cid)
	if _celebrate_cache.has(key):
		return _celebrate_cache[key]
	var entry := get_character(key)
	var cpath := str(entry.get("celebrate_sheet", ""))
	var out: Array[Texture2D] = []
	if cpath != "":
		var sheet := _load_tex(cpath)
		if sheet != null:
			var fw: int = int(entry.get("celebrate_frame_w", 128))
			var fh: int = sheet.get_height()
			var count: int = maxi(1, int(sheet.get_width() / maxi(1, fw)))
			for i in range(count):
				var atlas := AtlasTexture.new()
				atlas.atlas = sheet
				atlas.region = Rect2(i * fw, 0, fw, fh)
				out.append(atlas)
			_celebrate_cache[key] = out
			return out
	var fallback := get_model(key)
	if fallback != null:
		out.append(fallback)
	_celebrate_cache[key] = out
	return out

## Returns cached SpriteFrames for the character's celebration animation (for 3D victory billboard).
static func get_celebrate_frames(cid: String) -> SpriteFrames:
	var key := resolve_id(cid)
	var cache_key := "celeb_" + key
	if _frames_cache.has(cache_key):
		return _frames_cache[cache_key]
	var frames_arr := get_celebrate_textures(key)
	if frames_arr.size() <= 1:
		return null
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	sf.add_animation("celebrate")
	sf.set_animation_loop("celebrate", true)
	sf.set_animation_speed("celebrate", 5.0)
	for tex in frames_arr:
		sf.add_frame("celebrate", tex)
	_frames_cache[cache_key] = sf
	return sf


static func get_battle_frames(cid: String) -> SpriteFrames:
	var key := resolve_id(cid)
	if _frames_cache.has(key):
		return _frames_cache[key]
	var strip := _load_tex(get_battle_path(key))
	if strip == null and key != DEFAULT_ID:
		strip = _load_tex(get_battle_path(DEFAULT_ID))
	if strip == null:
		return null

	var fw := FRAME_W
	var fh := strip.get_height()
	if strip.get_width() >= FRAME_COUNT:
		fw = int(strip.get_width() / FRAME_COUNT)

	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	for anim_def in ANIM_DEFS:
		var aname: String = anim_def[0]
		var indices: Array = anim_def[1]
		var should_loop: bool = anim_def[2]
		var fps: float = anim_def[3]
		sf.add_animation(aname)
		sf.set_animation_loop(aname, should_loop)
		sf.set_animation_speed(aname, fps)
		for idx in indices:
			var atlas := AtlasTexture.new()
			atlas.atlas = strip
			atlas.region = Rect2(int(idx) * fw, 0, fw, fh)
			sf.add_frame(aname, atlas)

	_frames_cache[key] = sf
	return sf
