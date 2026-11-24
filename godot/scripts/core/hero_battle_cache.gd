extends RefCounted
class_name HeroBattleCache

## Saves the baked Tensor Grid sprite of the player's custom look to user:// so later launches skip the build.
## All 26 battle frames are stored side by side in one PNG strip, one file per look.
## The look dictionary stays the source of truth. These PNGs are only a cache and are safe to delete.
## Use get_frames(look) in place of AgentLookCompositor.compose_battle_frames(look).

## Bump this when the battle art or the composer code changes, so old cache files are ignored.
const ART_VERSION: int = 2
const CACHE_DIR: String = "user://hero_cache"
const KEEP_FILES: int = 4
const PARTS_JSON: String = "res://assets/sprites/creator/parts.json"

## Same animation table as AgentLookCompositor.compose_battle_frames: [name, frame indices, loop, fps]
const ANIM_DEFS: Array = [
	["idle", [0, 1, 2, 3, 4, 5, 6, 7], true, 8.0],
	["move", [8, 9, 10], false, 14.0],
	["shoot", [11, 12, 13], false, 12.0],
	["charge", [14, 15, 16, 17, 18, 19], true, 12.0],
	["sword", [20, 21, 22, 23], false, 14.0],
	["hurt", [24, 25], false, 8.0],
]

static var _mem: Dictionary = {}
## Where the last result came from: "memory", "disk" or "built" (for logs and tests).
static var last_source: String = ""
static var last_ms: int = 0
## True when the last result is a hand-drawn sheet (also when it came from memory).
static var last_is_art: bool = false
static var _art_keys: Dictionary = {}

static func get_frames(raw_look: Dictionary) -> SpriteFrames:
	var t0 := Time.get_ticks_msec()
	var key := _cache_key(raw_look)
	if _mem.has(key):
		last_source = "memory"
		last_is_art = _art_keys.has(key)
		last_ms = Time.get_ticks_msec() - t0
		return _mem[key]

	# Hand-drawn art wins over the code-drawn sprite: res://assets/sprites/agent/battle/<body>.png
	var art := _load_handdrawn(raw_look)
	if art != null:
		last_source = "art"
		last_is_art = true
		_art_keys[key] = true
		_mem[key] = art
		last_ms = Time.get_ticks_msec() - t0
		return art

	var path := "%s/hero_battle_%s.png" % [CACHE_DIR, key]
	var frames: SpriteFrames = _load_from_disk(path)
	if frames != null:
		last_source = "disk"
		last_is_art = false
	else:
		frames = AgentLookCompositor.compose_battle_frames(raw_look)
		_save_to_disk(frames, path)
		# This class keeps its own copy and the disk file, so drop the composer's duplicate (about 2 MB per look).
		AgentLookCompositor._battle_cache.clear()
		last_source = "built"
		last_is_art = false

	if _mem.size() > 3:
		_mem.clear()
	_mem[key] = frames
	last_ms = Time.get_ticks_msec() - t0
	return frames

## Forget the in-memory copies (the files on disk stay).
static func clear_memory() -> void:
	_mem.clear()

## Delete every cached file and the in-memory copies.
static func clear_all() -> void:
	_mem.clear()
	var dir := DirAccess.open(CACHE_DIR)
	if dir == null:
		return
	for f in dir.get_files():
		if f.begins_with("hero_battle_") and f.ends_with(".png"):
			dir.remove(f)

static func _cache_key(raw_look: Dictionary) -> String:
	var look_json := JSON.stringify(AgentLookCompositor.normalize(raw_look))
	return ("v%d|%s|%s" % [ART_VERSION, FileAccess.get_md5(PARTS_JSON), look_json]).md5_text()

static func _build_from_strip(tex: Texture2D) -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for ad in ANIM_DEFS:
		var anim_name: String = ad[0]
		sf.add_animation(anim_name)
		sf.set_animation_loop(anim_name, ad[2])
		sf.set_animation_speed(anim_name, ad[3])
		for fi in ad[1]:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(int(fi) * AgentLookCompositor.B_FW, 0, AgentLookCompositor.B_FW, AgentLookCompositor.B_FH)
			sf.add_frame(anim_name, at)
	return sf

## Hand-drawn sheets are fixed looks: the hair, outfit and colours are painted in. A sheet is used only
## when the player's body, outfit and hair match its preset (face and colours are ignored). Any other look
## keeps the code-drawn sprite. Strip layout: 26 frames of 149x133 side by side.
const ART_PRESETS: Array = [
	{"body": "base", "outfit": "f_combat", "hair": "long", "file": "res://assets/sprites/agent/battle/base_f_combat_long.png"},
]

static func _load_handdrawn(raw_look: Dictionary) -> SpriteFrames:
	var look: Dictionary = AgentLookCompositor.normalize(raw_look)
	for preset in ART_PRESETS:
		if str(look.get("body", "")) != preset["body"] or str(look.get("outfit", "")) != preset["outfit"] or str(look.get("hair", "")) != preset["hair"]:
			continue
		var p: String = preset["file"]
		if not ResourceLoader.exists(p):
			return null
		var tex := load(p) as Texture2D
		if tex == null or tex.get_width() != AgentLookCompositor.B_NF * AgentLookCompositor.B_FW or tex.get_height() != AgentLookCompositor.B_FH:
			push_warning("[HeroBattleCache] %s ignored: expected %dx%d" % [p, AgentLookCompositor.B_NF * AgentLookCompositor.B_FW, AgentLookCompositor.B_FH])
			return null
		return _build_from_strip(tex)
	return null

static func _load_from_disk(path: String) -> SpriteFrames:
	if not FileAccess.file_exists(path):
		return null
	var img := Image.load_from_file(path)
	if img == null or img.is_empty():
		return null
	if img.get_width() != AgentLookCompositor.B_NF * AgentLookCompositor.B_FW or img.get_height() != AgentLookCompositor.B_FH:
		return null
	img.convert(Image.FORMAT_RGBA8)
	return _build_from_strip(ImageTexture.create_from_image(img))

static func _save_to_disk(frames: SpriteFrames, path: String) -> void:
	if frames == null:
		return
	DirAccess.make_dir_recursive_absolute(CACHE_DIR)
	var fw: int = AgentLookCompositor.B_FW
	var fh: int = AgentLookCompositor.B_FH
	var strip := Image.create(AgentLookCompositor.B_NF * fw, fh, false, Image.FORMAT_RGBA8)
	for ad in ANIM_DEFS:
		var idxs: Array = ad[1]
		for k in range(idxs.size()):
			var tex := frames.get_frame_texture(ad[0], k)
			if tex == null:
				return
			var img := tex.get_image()
			if img == null or img.is_empty():
				return
			img.convert(Image.FORMAT_RGBA8)
			strip.blit_rect(img, Rect2i(0, 0, fw, fh), Vector2i(int(idxs[k]) * fw, 0))
	if strip.save_png(path) == OK:
		_prune(path)

## Keep only the newest few cache files so old looks do not pile up.
static func _prune(keep_path: String) -> void:
	var dir := DirAccess.open(CACHE_DIR)
	if dir == null:
		return
	var files: Array = []
	for f in dir.get_files():
		if f.begins_with("hero_battle_") and f.ends_with(".png"):
			var p := "%s/%s" % [CACHE_DIR, f]
			files.append({"name": f, "path": p, "time": FileAccess.get_modified_time(p)})
	files.sort_custom(func(a, b): return a["time"] > b["time"])
	for i in range(files.size()):
		if i >= KEEP_FILES and files[i]["path"] != keep_path:
			dir.remove(files[i]["name"])
