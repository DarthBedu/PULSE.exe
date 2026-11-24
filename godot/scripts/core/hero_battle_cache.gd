extends RefCounted
class_name HeroBattleCache

## Saves the baked Tensor Grid sprite of the player's custom look to user:// so later launches skip the build.
## All 26 battle frames are stored side by side in one PNG strip, one file per look.
## The look dictionary stays the source of truth. These PNGs are only a cache and are safe to delete.
## Use get_frames(look) in place of AgentLookCompositor.compose_battle_frames(look).

## Bump this when the battle art or the composer code changes, so old cache files are ignored.
const ART_VERSION: int = 7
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
	var layered := _layered_preset(raw_look)
	if frames != null:
		last_source = "disk"
		last_is_art = not layered.is_empty()
	elif not layered.is_empty():
		# Hand-drawn layers (bald body + hair) with the player's hair colour, cached on disk like the rest.
		var strip := _compose_layered(raw_look, layered)
		if strip != null:
			frames = _build_from_strip(ImageTexture.create_from_image(strip))
			DirAccess.make_dir_recursive_absolute(CACHE_DIR)
			if strip.save_png(path) == OK:
				_prune(path)
			last_source = "built"
			last_is_art = true
	if frames == null:
		frames = AgentLookCompositor.compose_battle_frames(raw_look)
		_save_to_disk(frames, path)
		# This class keeps its own copy and the disk file, so drop the composer's duplicate (about 2 MB per look).
		AgentLookCompositor._battle_cache.clear()
		last_source = "built"
		last_is_art = false

	if _mem.size() > 3:
		_mem.clear()
	if last_is_art:
		_art_keys[key] = true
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
	{"body": "base", "outfit": "f_combat", "hair": "long", "hair_color": "silver", "file": "res://assets/sprites/agent/battle/base_f_combat_long.png"},
]

## Layered hand-drawn art: bald body+outfit strip and a hair strip drawn on the same frames. The hair is
## recoloured from the look's hairColor ramp, then laid over the body. Other hair colours of the same preset use this.
const LAYERED_PRESETS: Array = [
	{
		"body": "base", "outfit": "f_combat", "hair": "long",
		"bald": "res://assets/sprites/agent/battle/base_f_combat_bald.png",
		"hair_file": "res://assets/sprites/agent/battle/hair_long_f_combat.png",
	},
	{
		"body": "base", "outfit": "f_hoodie", "hair": "long",
		"bald": "res://assets/sprites/agent/battle/base_f_hoodie_bald.png",
		"hair_file": "res://assets/sprites/agent/battle/hair_long_f_hoodie.png",
	},
	{
		"body": "base", "outfit": "f_combat", "hair": "ponytail",
		"bald": "res://assets/sprites/agent/battle/base_f_combat_bald.png",
		"hair_file": "res://assets/sprites/agent/battle/hair_ponytail_f_combat.png",
	},
	{
		"body": "base", "outfit": "f_hoodie", "hair": "ponytail",
		"bald": "res://assets/sprites/agent/battle/base_f_hoodie_bald.png",
		"hair_file": "res://assets/sprites/agent/battle/hair_ponytail_f_hoodie.png",
	},
	{
		"body": "base", "outfit": "f_coat", "hair": "long",
		"bald": "res://assets/sprites/agent/battle/base_f_coat_bald.png",
		"hair_file": "res://assets/sprites/agent/battle/hair_long_f_coat.png",
	},
	{
		"body": "base", "outfit": "f_coat", "hair": "ponytail",
		"bald": "res://assets/sprites/agent/battle/base_f_coat_bald.png",
		"hair_file": "res://assets/sprites/agent/battle/hair_ponytail_f_coat.png",
	},
]
## Hair strip pixels darker than this keep their colour (outline), the 1 px rim colour is never recoloured.
const HAIR_KEEP_LUM: float = 0.30
const HAIR_LUM_DARK: float = 0.38
const HAIR_LUM_LIGHT: float = 0.95
const RIM_RGB: Array = [215, 242, 255]

static func _layered_preset(raw_look: Dictionary) -> Dictionary:
	var look: Dictionary = AgentLookCompositor.normalize(raw_look)
	for preset in LAYERED_PRESETS:
		if str(look.get("body", "")) == preset["body"] and str(look.get("outfit", "")) == preset["outfit"] and str(look.get("hair", "")) == preset["hair"]:
			if ResourceLoader.exists(preset["bald"]) and ResourceLoader.exists(preset["hair_file"]):
				return preset
	return {}

static func _compose_layered(raw_look: Dictionary, preset: Dictionary) -> Image:
	var look: Dictionary = AgentLookCompositor.normalize(raw_look)
	var want_w: int = AgentLookCompositor.B_NF * AgentLookCompositor.B_FW
	var want_h: int = AgentLookCompositor.B_FH
	var bald_tex := load(preset["bald"]) as Texture2D
	var hair_tex := load(preset["hair_file"]) as Texture2D
	if bald_tex == null or hair_tex == null:
		return null
	var bald: Image = bald_tex.get_image()
	var hair: Image = hair_tex.get_image()
	if bald == null or hair == null or bald.get_width() != want_w or bald.get_height() != want_h or hair.get_width() != want_w or hair.get_height() != want_h:
		push_warning("[HeroBattleCache] layered strips ignored: expected %dx%d" % [want_w, want_h])
		return null
	bald.convert(Image.FORMAT_RGBA8)
	hair.convert(Image.FORMAT_RGBA8)
	var targets: Dictionary = AgentLookCompositor._get_targets(look)
	var mask_path: String = "res://assets/sprites/agent/battle/mask_%s.png" % str(look.get("outfit", ""))
	if ResourceLoader.exists(mask_path):
		var mask_tex := load(mask_path) as Texture2D
		var mask: Image = mask_tex.get_image() if mask_tex != null else null
		if mask != null and mask.get_width() == want_w and mask.get_height() == want_h:
			mask.convert(Image.FORMAT_RGBA8)
			_recolour_outfit(bald, mask, targets.get("outfit", []), targets.get("accent", []))
	var ramp: Array = []
	for hx in targets.get("hair", []):
		ramp.append(AgentLookCompositor._hex_to_color8(str(hx)))
	if ramp.size() >= 2:
		_recolour_hair(hair, ramp)
	bald.blend_rect(hair, Rect2i(0, 0, want_w, want_h), Vector2i.ZERO)
	return bald

## The mask marks the code-drawn outfit pixels: R = position on the outfit ramp (0 light .. 255 dark),
## B = 0 outfit ramp, 100 accent bright, 200 accent, 255 accent dark. Both ramps run light to dark.
static func _recolour_outfit(img: Image, mask: Image, outfit_hex: Array, accent_hex: Array) -> void:
	if outfit_hex.size() < 2:
		return
	var ramp: Array = []
	for hx in outfit_hex:
		ramp.append(AgentLookCompositor._hex_to_color8(str(hx)))
	var acc_a: Color = Color(0.37, 0.96, 1.0)
	var acc_b: Color = Color(0.05, 0.35, 0.43)
	if accent_hex.size() >= 2:
		acc_a = AgentLookCompositor._hex_to_color8(str(accent_hex[0]))
		acc_b = AgentLookCompositor._hex_to_color8(str(accent_hex[1]))
	var data: PackedByteArray = img.get_data()
	var md: PackedByteArray = mask.get_data()
	var n: int = ramp.size()
	for i in range(0, mini(data.size(), md.size()), 4):
		if md[i + 3] == 0 or data[i + 3] == 0:
			continue
		var kind: int = md[i + 2]
		var c: Color
		if kind >= 250:
			c = acc_b
		elif kind >= 190:
			c = acc_a
		elif kind >= 90:
			c = acc_a.lerp(Color.WHITE, 0.45)
		else:
			var pos: float = float(md[i]) / 255.0 * float(n - 1)
			var lo: int = int(floor(pos))
			var hi: int = mini(lo + 1, n - 1)
			c = (ramp[lo] as Color).lerp(ramp[hi] as Color, pos - float(lo))
		data[i] = int(round(c.r * 255.0))
		data[i + 1] = int(round(c.g * 255.0))
		data[i + 2] = int(round(c.b * 255.0))
	img.set_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, data)

## ramp runs light to dark. Silver shades of the drawn hair map onto it by brightness.
static func _recolour_hair(img: Image, ramp: Array) -> void:
	var data: PackedByteArray = img.get_data()
	var n: int = ramp.size()
	var span: float = HAIR_LUM_LIGHT - HAIR_LUM_DARK
	for i in range(0, data.size(), 4):
		if data[i + 3] == 0:
			continue
		var r: int = data[i]
		var g: int = data[i + 1]
		var b: int = data[i + 2]
		if r == RIM_RGB[0] and g == RIM_RGB[1] and b == RIM_RGB[2]:
			continue
		var lum: float = (0.299 * r + 0.587 * g + 0.114 * b) / 255.0
		if lum < HAIR_KEEP_LUM:
			continue
		var t: float = clampf((lum - HAIR_LUM_DARK) / span, 0.0, 1.0)
		var pos: float = (1.0 - t) * float(n - 1)
		var lo: int = int(floor(pos))
		var hi: int = mini(lo + 1, n - 1)
		var c: Color = (ramp[lo] as Color).lerp(ramp[hi] as Color, pos - float(lo))
		data[i] = int(round(c.r * 255.0))
		data[i + 1] = int(round(c.g * 255.0))
		data[i + 2] = int(round(c.b * 255.0))
	img.set_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, data)

static func _load_handdrawn(raw_look: Dictionary) -> SpriteFrames:
	var look: Dictionary = AgentLookCompositor.normalize(raw_look)
	for preset in ART_PRESETS:
		if str(look.get("body", "")) != preset["body"] or str(look.get("outfit", "")) != preset["outfit"] or str(look.get("hair", "")) != preset["hair"]:
			continue
		if preset.has("hair_color") and str(look.get("hairColor", "")) != str(preset["hair_color"]):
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
