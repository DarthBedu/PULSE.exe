extends RefCounted
class_name BnAtlas

## Exact Sprite Atlas Registry from bn_assets.js & iris_tensorgrid_fx.png

const BN_ASSETS_PATH = "res://assets/sprites/tensor_grid/enemy/bn_assets.png"
const IRIS_BATTLE_SHEET_PATH = "res://assets/sprites/agent/iris/iris_battle.png"
const IRIS_FX_SHEET_PATH = "res://assets/sprites/agent/iris/iris_tensorgrid_fx.png"

const REGIONS: Dictionary = {
	"v_overlord": Rect2i(0, 0, 169, 128),
	"v_overlord_atk": Rect2i(171, 0, 169, 128),
	"chip_back": Rect2i(342, 0, 96, 95),
	"chip_Cannon": Rect2i(440, 0, 96, 94),
	"chip_Jump": Rect2i(538, 0, 96, 94),
	"chip_Spread": Rect2i(636, 0, 96, 93),
	"chip_Heal": Rect2i(734, 0, 96, 93),
	"chip_Barrier": Rect2i(832, 0, 96, 92),
	"chip_Bomb": Rect2i(0, 130, 96, 92),
	"chip_Sword": Rect2i(98, 130, 96, 92),
	"v_spike": Rect2i(196, 130, 97, 79),
	"v_spike_atk": Rect2i(295, 130, 97, 79),
	"v_tank": Rect2i(394, 130, 103, 70),
	"v_tank_atk": Rect2i(499, 130, 103, 70),
	"v_blob": Rect2i(604, 130, 103, 66),
	"v_blob_atk": Rect2i(709, 130, 103, 66),
	"panel_blue": Rect2i(814, 130, 96, 56),
	"panel_red": Rect2i(912, 130, 96, 56),
	"v_drone": Rect2i(0, 224, 94, 52),
	"v_drone_atk": Rect2i(96, 224, 94, 52),
	"trap_spike": Rect2i(192, 224, 82, 31),
	"trap_heal": Rect2i(276, 224, 30, 31),
	"v_snoozle": Rect2i(0, 284, 96, 96),
	"v_snoozle_atk": Rect2i(100, 284, 96, 96),
	"v_snoozle_sleep": Rect2i(200, 284, 96, 96),
	"v_backlog": Rect2i(300, 284, 96, 96),
	"v_backlog_atk": Rect2i(400, 284, 96, 96),
	"v_backlog_sleep": Rect2i(500, 284, 96, 96),
	"v_blotch": Rect2i(600, 284, 96, 96),
	"v_blotch_atk": Rect2i(700, 284, 96, 96),
	"v_blotch_sleep": Rect2i(800, 284, 96, 96),
	"v_mothball": Rect2i(0, 384, 168, 128),
	"v_mothball_atk": Rect2i(170, 384, 168, 128),
	"v_mothball_sleep": Rect2i(340, 384, 168, 128),
	"v_lacuna": Rect2i(512, 384, 128, 128),
	"v_lacuna_atk": Rect2i(642, 384, 128, 128)
}

const STANDALONE_VIRUS_ART: Dictionary = {
	"gatekeeper": {
		"idle": "res://assets/sprites/tensor_grid/enemy/v_gatekeeper.png",
		"atk": "res://assets/sprites/tensor_grid/enemy/v_gatekeeper_atk.png"
	},
	"nightjar": {
		"idle": "res://assets/sprites/tensor_grid/enemy/v_nightjar.png",
		"atk": "res://assets/sprites/tensor_grid/enemy/v_nightjar_atk.png"
	},
	"undone": {
		"idle": "res://assets/sprites/tensor_grid/enemy/v_undone.png",
		"atk": "res://assets/sprites/tensor_grid/enemy/v_undone_atk.png"
	},
	"trojan": {
		"idle": "res://assets/sprites/tensor_grid/enemy/v_trojan.png",
		"atk": "res://assets/sprites/tensor_grid/enemy/v_trojan_atk.png"
	}
}

# Maps canonical AI Battle Prompts and legacy names to their card art in bn_assets.png
const CHIP_ART_MAP: Dictionary = {
	"Tensor Beam": "chip_Cannon",
	"Cannon": "chip_Cannon",
	"Multi-Head": "chip_Spread",
	"Spread": "chip_Spread",
	"Checkpoint": "chip_Heal",
	"Heal": "chip_Heal",
	"Latent Warp": "chip_Jump",
	"Jump": "chip_Jump",
	"Guardrail": "chip_Barrier",
	"Barrier": "chip_Barrier",
	"Adversarial": "chip_Bomb",
	"Bomb": "chip_Bomb",
	"Zero-Shot": "chip_Sword",
	"Sword": "chip_Sword",
	"Token Stream": "chip_Cannon",
	"QuickShot": "chip_Cannon",
	"Rate Limit": "chip_Barrier",
	"Snooze": "chip_Barrier",
	"Tick": "chip_Cannon",
	"Clearout": "chip_Spread",
	"Priority": "chip_Bomb",
	"Recall": "chip_Jump",
	"Restore": "chip_Heal",
	"Lantern": "chip_Spread",
	"Lullaby": "chip_Barrier",
	"Dawn": "chip_Heal",
	"Breaker": "chip_Sword",
	"Keepsake": "chip_Barrier",
	"Streak": "chip_Cannon",
	"Done": "chip_Bomb"
}

static var _sheet_tex: Texture2D = null
static var _atlas_cache: Dictionary = {}

static func clear_caches() -> void:
	_sheet_tex = null
	_atlas_cache.clear()

static func _get_sheet() -> Texture2D:
	if _sheet_tex == null:
		_sheet_tex = load(BN_ASSETS_PATH)
	return _sheet_tex

static func get_texture(key: String) -> AtlasTexture:
	if _atlas_cache.has(key):
		return _atlas_cache[key]
	var sheet = _get_sheet()
	if not sheet or not REGIONS.has(key):
		return null
	var at = AtlasTexture.new()
	at.atlas = sheet
	at.region = Rect2(REGIONS[key])
	_atlas_cache[key] = at
	return at

static func get_virus_texture(art_id: String) -> Texture2D:
	if STANDALONE_VIRUS_ART.has(art_id):
		var path: String = str((STANDALONE_VIRUS_ART[art_id] as Dictionary).get("idle", ""))
		if path != "" and ResourceLoader.exists(path):
			return load(path) as Texture2D
	return get_texture("v_" + art_id)

static func get_chip_texture(chip_name: String) -> AtlasTexture:
	var key = CHIP_ART_MAP.get(chip_name, "chip_Cannon")
	return get_texture(key)

static func get_virus_frames(art_id: String) -> SpriteFrames:
	var cache_key = "vf_" + art_id
	if _atlas_cache.has(cache_key):
		return _atlas_cache[cache_key]

	var sf = SpriteFrames.new()
	var clean_id: String = art_id.trim_prefix("v_")
	var idle_tex: Texture2D = null
	var atk_tex: Texture2D = null
	var sleep_tex: Texture2D = null
	if STANDALONE_VIRUS_ART.has(clean_id):
		var paths: Dictionary = STANDALONE_VIRUS_ART[clean_id]
		var idle_path: String = str(paths.get("idle", ""))
		var atk_path: String = str(paths.get("atk", ""))
		if idle_path != "" and ResourceLoader.exists(idle_path):
			idle_tex = load(idle_path) as Texture2D
		if atk_path != "" and ResourceLoader.exists(atk_path):
			atk_tex = load(atk_path) as Texture2D
		if idle_tex != null:
			if atk_tex == null:
				atk_tex = idle_tex
			sleep_tex = idle_tex
	if idle_tex == null:
		var base_key = "v_" + art_id if not art_id.begins_with("v_") else art_id
		idle_tex = get_texture(base_key)
		if idle_tex == null:
			idle_tex = get_texture("v_blob")
		atk_tex = get_texture(base_key + "_atk")
		if atk_tex == null:
			atk_tex = idle_tex
		sleep_tex = get_texture(base_key + "_sleep")
		if sleep_tex == null:
			sleep_tex = idle_tex

	sf.remove_animation("default")

	sf.add_animation("idle")
	sf.set_animation_loop("idle", true)
	sf.set_animation_speed("idle", 4.0)
	sf.add_frame("idle", idle_tex)

	sf.add_animation("attack")
	sf.set_animation_loop("attack", false)
	sf.set_animation_speed("attack", 6.0)
	sf.add_frame("attack", atk_tex)
	sf.add_frame("attack", idle_tex)

	sf.add_animation("sleep")
	sf.set_animation_loop("sleep", true)
	sf.set_animation_speed("sleep", 2.0)
	sf.add_frame("sleep", sleep_tex)

	_atlas_cache[cache_key] = sf
	return sf
