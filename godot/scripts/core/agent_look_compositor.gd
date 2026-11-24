extends RefCounted
class_name AgentLookCompositor

## GDScript Port of agent_look.js (ALOOK):
## 1. Parses res://assets/sprites/creator/parts.json
## 2. Composites 128x128 Full-Body Paper-Doll Model with 1-to-1 Color Ramp Swapping
## 3. Composites 128x128 High-Detail Bust Portrait Layers (p_*) with Normal / Blink / Talk States
## 4. Dynamically Builds the 26-Frame (149x133) Articulated Cybernetic / Tron Combat SpriteFrames

const MANIFEST_PATH = "res://assets/sprites/creator/parts.json"
const IRIS_BATTLE_SHEET = "res://assets/sprites/agent/iris/iris_tensorgrid.png"
const IRIS_SOUTH_PATH = "res://assets/sprites/agent/iris/iris_px_south.png"

const B_FW: int = 149
const B_FH: int = 133
const B_AX: int = 75
const B_AY: int = 119
const B_NF: int = 26

const C_OUTLINE := Color8(14, 12, 24, 255)
const C_CYAN_BRIGHT := Color8(232, 255, 255, 255)
const C_CYAN_NEON := Color8(95, 245, 255, 255)
const C_CYAN_MID := Color8(25, 190, 185, 255)
const C_CYAN_DARK := Color8(12, 65, 88, 255)
const C_RED_GLITCH := Color8(255, 68, 105, 255)

static var _manifest: Dictionary = {}
static var _img_cache: Dictionary = {}
static var _body_cache: Dictionary = {}
static var _portrait_cache: Dictionary = {}
static var _battle_cache: Dictionary = {}

static func _ensure_manifest() -> void:
	if not _manifest.is_empty():
		return
	if FileAccess.file_exists(MANIFEST_PATH):
		var txt = FileAccess.get_file_as_string(MANIFEST_PATH)
		var parsed = JSON.parse_string(txt)
		if parsed is Dictionary:
			_manifest = parsed

static func get_manifest() -> Dictionary:
	_ensure_manifest()
	return _manifest

static func _load_part_image(src_rel: String) -> Image:
	if src_rel == "":
		return null
	var res_path = src_rel
	if res_path.begins_with("art/creator/"):
		res_path = "res://assets/sprites/creator/" + res_path.trim_prefix("art/creator/")
	elif not res_path.begins_with("res://"):
		res_path = "res://assets/sprites/creator/" + res_path

	if _img_cache.has(res_path):
		return _img_cache[res_path]

	var img: Image = null
	if ResourceLoader.exists(res_path):
		var tex = load(res_path)
		if tex is Texture2D:
			img = tex.get_image()
	if img == null:
		var global_p = ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(global_p):
			img = Image.load_from_file(global_p)
	if img != null:
		if img.get_format() != Image.FORMAT_RGBA8:
			img.convert(Image.FORMAT_RGBA8)
		_img_cache[res_path] = img
	return img

static func gender_of(body_id: String) -> String:
	return "male" if body_id == "male" else "female"

static func set_of(body_id: String) -> String:
	_ensure_manifest()
	var bodies = _manifest.get("parts", {}).get("body", [])
	for b in bodies:
		if b.get("id", "") == body_id:
			return b.get("set", "std")
	return "std"

static func angle_of(look: Dictionary) -> String:
	var f = str(look.get("face", "base"))
	if f == "bright" or f == "male_bright":
		return "bright"
	if f == "sharp" or f == "male_sharp":
		return "sharp"
	return "calm"

static func list_for(category: String, body_id: String = "base") -> Array:
	_ensure_manifest()
	var shapes = ["body", "face", "hair", "outfit"]
	var col_map = {
		"skin": "skin",
		"hairColor": "hair",
		"hair_color": "hair",
		"eyes": "eyes",
		"outfitColor": "outfit",
		"outfit_color": "outfit"
	}
	if not (category in shapes):
		var c_key = col_map.get(category, category)
		return _manifest.get("colours", {}).get(c_key, [])
	var all_parts: Array = _manifest.get("parts", {}).get(category, [])
	if category == "body" or body_id == "all":
		return all_parts
	var g = gender_of(body_id)
	var s = set_of(body_id)
	var filtered: Array = []
	for x in all_parts:
		var xg = x.get("gender", "")
		var xs = x.get("set", "std")
		if (xg == "" or xg == "unisex" or xg == g) and xs == s:
			filtered.append(x)
	return filtered if not filtered.is_empty() else all_parts

static func _pick(list: Array, id_val: String) -> Dictionary:
	for item in list:
		if item is Dictionary and str(item.get("id", "")) == id_val:
			return item
	if not list.is_empty() and list[0] is Dictionary:
		return list[0]
	return {}

static func normalize(raw_look: Dictionary) -> Dictionary:
	_ensure_manifest()
	var face_pair = {
		"base": "male", "bright": "male_bright", "sharp": "male_sharp",
		"male": "base", "male_bright": "bright", "male_sharp": "sharp"
	}
	var out: Dictionary = {}
	var b_list = list_for("body", "all")
	var b_val = str(raw_look.get("body", "base"))
	var found_b = false
	for x in b_list:
		if x.get("id", "") == b_val:
			found_b = true
			break
	out["body"] = b_val if found_b else "base"

	for f in ["face", "hair", "outfit"]:
		var v = str(raw_look.get(f, ""))
		var l = list_for(f, out["body"])
		var valid = false
		for x in l:
			if x.get("id", "") == v:
				valid = true
				break
		if not valid:
			if f == "face" and face_pair.has(v):
				var paired = face_pair[v]
				for x in l:
					if x.get("id", "") == paired:
						v = paired
						valid = true
						break
			if not valid:
				v = l[0].get("id", "base") if not l.is_empty() else "base"
		out[f] = v

	# Normalize color keys (support both camelCase from JS and snake_case from GDScript)
	var col_keys = [
		["skin", "skin", "light"],
		["hairColor", "hair_color", "midnight"],
		["eyes", "eyes", "teal"],
		["outfitColor", "outfit_color", "navy"]
	]
	for ck in col_keys:
		var js_k = ck[0]
		var gd_k = ck[1]
		var def_v = ck[2]
		var raw_v = str(raw_look.get(js_k, raw_look.get(gd_k, def_v)))
		var l = list_for(js_k, out["body"])
		var matched_id = ""
		for x in l:
			if x.get("id", "") == raw_v:
				matched_id = raw_v
				break
		if matched_id == "" and raw_v.begins_with("#"):
			# Map legacy hex hair color to closest manifest palette ID
			var h_low = raw_v.to_lower()
			if "00e5ff" in h_low or "00ffff" in h_low:
				matched_id = "midnight"
			elif "ffd" in h_low or "ff0" in h_low or "d9" in h_low:
				matched_id = "blonde"
			elif "ff3" in h_low or "ff2" in h_low or "e0" in h_low:
				matched_id = "red"
			elif "e8" in h_low or "f0" in h_low or "fff" in h_low:
				matched_id = "silver"
			else:
				matched_id = "black"
			# Keep only ids this colour key really has
			var in_list := false
			for x in l:
				if x.get("id", "") == matched_id:
					in_list = true
			if not in_list:
				matched_id = ""
		if matched_id == "":
			matched_id = l[0].get("id", def_v) if not l.is_empty() else def_v
		out[js_k] = matched_id
		out[gd_k] = matched_id

	out["persona"] = raw_look.get("persona", "Classic Assistant")
	return out

static func randomize_look(preferred_body: String = "") -> Dictionary:
	_ensure_manifest()
	var b_list = list_for("body", "all")
	var body_id = preferred_body
	if body_id == "":
		var std_bodies = ["base", "male"]
		body_id = std_bodies[randi() % std_bodies.size()]
	var raw: Dictionary = {"body": body_id}
	for f in ["face", "hair", "outfit", "skin", "hairColor", "eyes", "outfitColor"]:
		var l = list_for(f, body_id)
		if not l.is_empty():
			raw[f] = l[randi() % l.size()].get("id", "base")
	return normalize(raw)

static func _get_targets(look: Dictionary) -> Dictionary:
	_ensure_manifest()
	var t: Dictionary = {}
	var col_groups = {
		"skin": "skin",
		"hairColor": "hair",
		"eyes": "eyes",
		"outfitColor": "outfit"
	}
	for f in col_groups.keys():
		var group_name = col_groups[f]
		var list = _manifest.get("colours", {}).get(group_name, [])
		var entry = _pick(list, str(look.get(f, "")))
		var ramps = entry.get("ramps", {})
		for r_key in ramps.keys():
			t[r_key] = ramps[r_key]
	return t

static func _hex_to_rgb_int(hex_str: String) -> int:
	var clean = hex_str.strip_edges().trim_prefix("#")
	if clean.length() >= 6:
		return clean.substr(0, 6).hex_to_int()
	return 0

static func _hex_to_color8(hex_str: String) -> Color:
	var v = _hex_to_rgb_int(hex_str)
	return Color8((v >> 16) & 255, (v >> 8) & 255, v & 255, 255)

static func _colour_of(spec: String, targets: Dictionary) -> String:
	if ":" in spec:
		var parts = spec.split(":")
		var r_name = parts[0]
		var idx = int(parts[1])
		var r_arr: Array = targets.get(r_name, [])
		if not r_arr.is_empty():
			return str(r_arr[mini(idx, r_arr.size() - 1)])
		return "#000000"
	return spec if spec != "" else "#000000"

static func _recolor_layer(cat: String, part_id: String, targets: Dictionary, use_portrait: bool, angle: String, gender: String) -> Dictionary:
	_ensure_manifest()
	var part = _pick(_manifest.get("parts", {}).get(cat, []), part_id)
	var src_key = str(part.get("src", ""))
	if use_portrait and part.has("pSrc"):
		var p_src = part["pSrc"]
		if p_src is Dictionary:
			if gender != "" and p_src.has(gender):
				var sub = p_src[gender]
				if sub is Dictionary:
					src_key = str(sub.get(angle, sub.get("calm", sub.values()[0] if not sub.is_empty() else "")))
				else:
					src_key = str(sub)
			else:
				src_key = str(p_src.get(angle, p_src.get("calm", p_src.values()[0] if not p_src.is_empty() else "")))
		elif p_src is String:
			src_key = p_src

	var src_img = _load_part_image(src_key)
	var out_img = Image.create(128, 128, false, Image.FORMAT_RGBA8)
	if src_img == null:
		return {"part": part, "image": out_img}

	# Build 1-to-1 RGB integer replacement map
	var color_map: Dictionary = {}
	var ramps: Dictionary = part.get("ramps", {})
	for role in ramps.keys():
		var src_arr: Array = ramps[role]
		var dst_arr: Array = targets.get(role, [])
		if dst_arr.is_empty():
			continue
		for i in range(src_arr.size()):
			var s_int = _hex_to_rgb_int(str(src_arr[i]))
			var d_hex = str(dst_arr[mini(i, dst_arr.size() - 1)])
			color_map[s_int] = _hex_to_color8(d_hex)

	var w = mini(128, src_img.get_width())
	var h = mini(128, src_img.get_height())
	for y in range(h):
		for x in range(w):
			var c = src_img.get_pixel(x, y)
			if c.a <= 0.001:
				continue
			var r8 = roundi(c.r * 255.0)
			var g8 = roundi(c.g * 255.0)
			var b8 = roundi(c.b * 255.0)
			var rgb_int = (r8 << 16) | (g8 << 8) | b8
			if color_map.has(rgb_int):
				var mapped: Color = color_map[rgb_int]
				mapped.a = c.a
				out_img.set_pixel(x, y, mapped)
			else:
				out_img.set_pixel(x, y, c)

	return {"part": part, "image": out_img}

static func _compose_raw_layers(raw_look: Dictionary) -> Dictionary:
	_ensure_manifest()
	var look = normalize(raw_look)
	var key = JSON.stringify(look)
	if _body_cache.has(key):
		return _body_cache[key]

	var targets = _get_targets(look)
	var gender = gender_of(look["body"])
	var angle = angle_of(look)
	var order: Array = _manifest.get("order", ["body", "outfit", "face", "hair"])

	var full_img = Image.create(128, 128, false, Image.FORMAT_RGBA8)
	var layers: Dictionary = {}
	var parts: Dictionary = {}

	for cat in order:
		var res = _recolor_layer(cat, look[cat], targets, false, angle, gender)
		var l_img: Image = res["image"]
		parts[cat] = res["part"]
		layers[cat] = l_img
		for y in range(128):
			for x in range(128):
				var px = l_img.get_pixel(x, y)
				if px.a > 0.001:
					full_img.set_pixel(x, y, px)

	var face_part: Dictionary = parts.get("face", {})
	var blink_hex = _colour_of(str(face_part.get("blink", "skin:0")), targets)
	var lash_hex = str(face_part.get("lash", "#161023"))

	var data = {
		"image": full_img,
		"texture": ImageTexture.create_from_image(full_img),
		"look": look,
		"targets": targets,
		"parts": parts,
		"layers": layers,
		"face": face_part,
		"blink": blink_hex,
		"lash": lash_hex
	}
	if _body_cache.size() > 30:
		_body_cache.clear()
	_body_cache[key] = data
	return data

static func compose_full_body(raw_look: Dictionary, use_iris_override: bool = false) -> Texture2D:
	if use_iris_override:
		return load(IRIS_SOUTH_PATH)
	var data = _compose_raw_layers(raw_look)
	return data["texture"]

## Composites 128x128 dedicated p_* bust portrait textures with "normal", "blink", and "talk" states
static func compose_portrait_states(raw_look: Dictionary, use_iris_override: bool = false) -> Dictionary:
	if use_iris_override:
		var iris_img = _load_part_image(IRIS_SOUTH_PATH)
		if iris_img:
			var crop = iris_img.get_region(Rect2i(32, 10, 64, 64))
			var tex = ImageTexture.create_from_image(crop)
			return {"normal": tex, "blink": tex, "talk": tex}

	_ensure_manifest()
	var look = normalize(raw_look)
	var key = JSON.stringify(look)
	if _portrait_cache.has(key):
		return _portrait_cache[key]

	var targets = _get_targets(look)
	var gender = gender_of(look["body"])
	var angle = angle_of(look)
	var order: Array = _manifest.get("order", ["body", "outfit", "face", "hair"])

	var base_img = Image.create(128, 128, false, Image.FORMAT_RGBA8)
	var parts: Dictionary = {}
	for cat in order:
		var res = _recolor_layer(cat, look[cat], targets, true, angle, gender)
		parts[cat] = res["part"]
		var l_img: Image = res["image"]
		for y in range(128):
			for x in range(128):
				var px = l_img.get_pixel(x, y)
				if px.a > 0.001:
					base_img.set_pixel(x, y, px)

	var face_part: Dictionary = parts.get("face", {})
	var blink_col = _hex_to_color8(_colour_of(str(face_part.get("blink", "skin:0")), targets))
	var lash_col = _hex_to_color8(str(face_part.get("lash", "#161023")))

	# 1. Blink Image
	var blink_img = base_img.duplicate() as Image
	var p_eyes: Array = face_part.get("pEyes", face_part.get("eyes", []))
	var p_lash_row: int = int(face_part.get("pLashRow", face_part.get("lashRow", 60)))
	for rect_arr in p_eyes:
		if rect_arr is Array and rect_arr.size() >= 4:
			var ex = int(rect_arr[0])
			var ey = int(rect_arr[1])
			var ew = int(rect_arr[2])
			var eh = int(rect_arr[3])
			for yy in range(ey, ey + eh):
				for xx in range(ex, ex + ew):
					if xx >= 0 and xx < 128 and yy >= 0 and yy < 128:
						blink_img.set_pixel(xx, yy, blink_col)
			for xx in range(ex, ex + ew):
				if xx >= 0 and xx < 128 and p_lash_row >= 0 and p_lash_row < 128:
					blink_img.set_pixel(xx, p_lash_row, lash_col)

	# 2. Talk Image (open speaking mouth)
	var talk_img = base_img.duplicate() as Image
	var p_mouths: Array = face_part.get("pMouths", face_part.get("mouths", []))
	if p_mouths.size() > 1 and p_mouths[1] is Array:
		for m_op in p_mouths[1]:
			if m_op is Array and m_op.size() >= 5:
				var mx = int(m_op[0])
				var my = int(m_op[1])
				var mw = int(m_op[2])
				var mh = int(m_op[3])
				var m_col = _hex_to_color8(_colour_of(str(m_op[4]), targets))
				for yy in range(my, my + mh):
					for xx in range(mx, mx + mw):
						if xx >= 0 and xx < 128 and yy >= 0 and yy < 128:
							talk_img.set_pixel(xx, yy, m_col)

	var states = {
		"normal": ImageTexture.create_from_image(base_img),
		"blink": ImageTexture.create_from_image(blink_img),
		"talk": ImageTexture.create_from_image(talk_img)
	}
	if _portrait_cache.size() > 30:
		_portrait_cache.clear()
	_portrait_cache[key] = states
	return states

static func compose_bust_portrait(raw_look: Dictionary, state: String = "normal", use_iris_override: bool = false) -> Texture2D:
	var states = compose_portrait_states(raw_look, use_iris_override)
	if states.has(state):
		return states[state]
	return states.get("normal", null)

# ==============================================================================
# 26-FRAME ARTICULATED CYBERNETIC / TRON BATTLE SPRITE SHEET GENERATOR
# ==============================================================================

static func _b_put_px(img: Image, x: float, y: float, col: Color) -> void:
	var ix = roundi(x)
	var iy = roundi(y)
	if ix >= 0 and ix < B_FW and iy >= 0 and iy < B_FH and col.a > 0.001:
		img.set_pixel(ix, iy, col)

static func _b_draw_rect(img: Image, x: float, y: float, w: float, h: float, col: Color) -> void:
	var x0 = roundi(x)
	var y0 = roundi(y)
	var x1 = x0 + roundi(w)
	var y1 = y0 + roundi(h)
	for yy in range(y0, y1):
		for xx in range(x0, x1):
			_b_put_px(img, xx, yy, col)

static func _b_draw_line(img: Image, x0_f: float, y0_f: float, x1_f: float, y1_f: float, col: Color) -> void:
	var x0 = roundi(x0_f)
	var y0 = roundi(y0_f)
	var x1 = roundi(x1_f)
	var y1 = roundi(y1_f)
	var dx = absi(x1 - x0)
	var dy = -absi(y1 - y0)
	var sx = 1 if x0 < x1 else -1
	var sy = 1 if y0 < y1 else -1
	var err = dx + dy
	while true:
		_b_put_px(img, x0, y0, col)
		if x0 == x1 and y0 == y1:
			break
		var e2 = 2 * err
		if e2 >= dy:
			err += dy
			x0 += sx
		if e2 <= dx:
			err += dx
			y0 += sy

static func _b_draw_capsule(img: Image, x0: float, y0: float, x1: float, y1: float, r: float, col_top: Color, col_mid: Color, col_bot: Color) -> void:
	var ro = r + 1.0
	var ro2 = ro * ro
	var r2 = (r - 0.1) * (r - 0.1)
	var xmin = floori(minf(x0, x1) - ro - 1.0)
	var xmax = ceili(maxf(x0, x1) + ro + 1.0)
	var ymin = floori(minf(y0, y1) - ro - 1.0)
	var ymax = ceili(maxf(y0, y1) + ro + 1.0)
	var dx = x1 - x0
	var dy = y1 - y0
	var l2 = dx * dx + dy * dy
	for yy in range(ymin, ymax + 1):
		for xx in range(xmin, xmax + 1):
			var t = 0.0 if l2 == 0.0 else clampf(((xx - x0) * dx + (yy - y0) * dy) / l2, 0.0, 1.0)
			var px = x0 + t * dx
			var py = y0 + t * dy
			var d2 = (xx - px) * (xx - px) + (yy - py) * (yy - py)
			if d2 > r2 and d2 <= ro2:
				_b_put_px(img, xx, yy, C_OUTLINE)
	for yy in range(ymin, ymax + 1):
		for xx in range(xmin, xmax + 1):
			var t = 0.0 if l2 == 0.0 else clampf(((xx - x0) * dx + (yy - y0) * dy) / l2, 0.0, 1.0)
			var px = x0 + t * dx
			var py = y0 + t * dy
			var d2 = (xx - px) * (xx - px) + (yy - py) * (yy - py)
			if d2 <= r2:
				var ny = yy - py
				var c = col_top if ny < -0.55 else (col_bot if ny > 0.65 else col_mid)
				_b_put_px(img, xx, yy, c)

## The hex ring under the feet is off: the arena tiles already glow, and the ring clipped against the tile edges.
const B_DRAW_FLOOR_PAD: bool = false

static func _b_draw_tron_floor_pad(img: Image, cx: int, cy: int, phase: int, intense: bool) -> void:
	if not B_DRAW_FLOOR_PAD:
		return
	var rx = 26 + (2 if intense else 0)
	var ry = 6 + (1 if intense else 0)
	var pts = [
		Vector2i(cx - rx, cy),
		Vector2i(cx - (rx >> 1), cy - ry),
		Vector2i(cx + (rx >> 1), cy - ry),
		Vector2i(cx + rx, cy),
		Vector2i(cx + (rx >> 1), cy + ry),
		Vector2i(cx - (rx >> 1), cy + ry)
	]
	var outer_col = C_CYAN_BRIGHT if intense else C_CYAN_MID
	var inner_col = C_CYAN_NEON if intense else C_CYAN_DARK
	for i in range(6):
		var p0 = pts[i]
		var p1 = pts[(i + 1) % 6]
		_b_draw_line(img, p0.x, p0.y, p1.x, p1.y, outer_col if ((i + phase) & 1) == 0 else inner_col)
		_b_draw_rect(img, p0.x - 1, p0.y - 1, 3, 3, C_CYAN_BRIGHT if i == (phase % 6) else C_CYAN_NEON)
	for dx in [-14, 0, 14]:
		_b_put_px(img, cx + dx, cy, C_CYAN_BRIGHT)

static func _b_extract_anatomy(comp: Dictionary) -> Dictionary:
	var body_img: Image = comp["layers"]["body"]
	var outfit_img: Image = comp["layers"]["outfit"]
	var face_img: Image = comp["layers"]["face"]
	var hair_img: Image = comp["layers"]["hair"]
	var face_part: Dictionary = comp["face"]
	var targets: Dictionary = comp["targets"]

	var skin_arr: Array = targets.get("skin", ["#f5c5ad", "#d88b7c", "#a04e51"])
	var skin0 = _hex_to_color8(str(skin_arr[0]))
	var lash_col = _hex_to_color8(str(comp.get("lash", "#161023")))

	var bo = body_img.duplicate() as Image
	for y in range(128):
		for x in range(128):
			var c = outfit_img.get_pixel(x, y)
			if c.a > 0.001:
				bo.set_pixel(x, y, c)

	var heads: Dictionary = {}
	for eye_mode in ["normal", "blink", "visor"]:
		var hc = Image.create(128, 128, false, Image.FORMAT_RGBA8)
		for y in range(18, 47):
			for x in range(44, 73):
				var c = body_img.get_pixel(x, y)
				if c.a > 0.001:
					hc.set_pixel(x, y, c)
		var fc = face_img.duplicate() as Image
		if eye_mode == "blink":
			var eyes: Array = face_part.get("eyes", [[51, 34, 5, 4], [62, 34, 5, 4]])
			for rect_a in eyes:
				if rect_a is Array and rect_a.size() >= 4:
					var ex = int(rect_a[0])
					var ey = int(rect_a[1])
					var ew = int(rect_a[2])
					var eh = int(rect_a[3])
					for yy in range(ey, ey + eh):
						for xx in range(ex, ex + ew):
							if xx >= 0 and xx < 128 and yy >= 0 and yy < 128:
								fc.set_pixel(xx, yy, skin0)
					var l_row = int(face_part.get("lashRow", ey + eh - 1))
					for xx in range(ex, ex + ew):
						if xx >= 0 and xx < 128 and l_row >= 0 and l_row < 128:
							fc.set_pixel(xx, l_row, lash_col)
		# Shift face +2px East inside head dome for 3/4 East combat turn
		for y in range(18, 46):
			for x in range(44, 72):
				var c = fc.get_pixel(x, y)
				if c.a > 0.001 and x + 2 < 128:
					if hc.get_pixel(x + 2, y).a > 0.001:
						hc.set_pixel(x + 2, y, c)
		if eye_mode == "visor":
			var eyes: Array = face_part.get("eyes", [[51, 34, 5, 4], [62, 34, 5, 4]])
			for rect_a in eyes:
				if rect_a is Array and rect_a.size() >= 4:
					var px = mini(127, int(rect_a[0]) + 2 + (int(rect_a[2]) >> 1))
					var py = mini(127, int(rect_a[1]) + (int(rect_a[3]) >> 1))
					hc.set_pixel(px, py, C_CYAN_BRIGHT)
		# Overlay hair shifted +1px East on crown/fringe
		for y in range(12, 47):
			for x in range(36, 82):
				var c = hair_img.get_pixel(x, y)
				if c.a > 0.001:
					var tx = x + (1 if x >= 55 else 0)
					if tx >= 0 and tx < 128:
						hc.set_pixel(tx, y, c)
		heads[eye_mode] = hc

	var back_hair = Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in range(45, 82):
		for x in range(34, 82):
			var c = hair_img.get_pixel(x, y)
			if c.a > 0.001:
				back_hair.set_pixel(x, y, c)

	return {"bo": bo, "heads": heads, "back_hair": back_hair}

static func _b_draw_articulated_leg(img: Image, bo: Image, is_front: bool, hip_x: float, hip_y: float, knee_x: float, knee_y: float, foot_x: float, foot_y: float) -> void:
	var x_min = 59 if is_front else 48
	var x_max = 69 if is_front else 58
	var src_cx = 64 if is_front else 53

	# 1. Thigh
	var y0 = roundi(hip_y)
	var y1 = roundi(knee_y)
	var dy = maxi(1, y1 - y0)
	for dst_y in range(y0, y1 + 1):
		var t = float(dst_y - y0) / float(dy)
		var src_y = roundi(83.0 + t * 15.0)
		var cur_cx = roundi(hip_x + t * (knee_x - hip_x))
		for src_x in range(x_min, x_max + 1):
			var c = bo.get_pixel(src_x, src_y)
			if c.a > 0.001:
				_b_put_px(img, cur_cx + (src_x - src_cx), dst_y, c)

	# 2. Shin
	var sy0 = roundi(knee_y)
	var sy1 = roundi(foot_y - 6.0)
	var sdy = maxi(1, sy1 - sy0)
	for dst_y in range(sy0, sy1 + 1):
		var t = float(dst_y - sy0) / float(sdy)
		var src_y = roundi(98.0 + t * 12.0)
		var cur_cx = roundi(knee_x + t * (foot_x - knee_x))
		for src_x in range(x_min, x_max + 1):
			var c = bo.get_pixel(src_x, src_y)
			if c.a > 0.001:
				_b_put_px(img, cur_cx + (src_x - src_cx), dst_y, c)

	# 3. Boot
	var boot_cx = 64 if is_front else 52
	var bx_min = 59 if is_front else 47
	var bx_max = 70 if is_front else 58
	var r_foot_x = roundi(foot_x)
	for by in range(7):
		var src_y = 110 + by
		var dst_y = roundi(foot_y - 6.0) + by
		var toe_shift = 1 if (by >= 3 and is_front) else 0
		for src_x in range(bx_min, bx_max + 1):
			var c = bo.get_pixel(src_x, src_y)
			if c.a > 0.001:
				_b_put_px(img, r_foot_x + (src_x - boot_cx) + toe_shift, dst_y, c)
				if toe_shift > 0 and src_x == bx_max - 1:
					_b_put_px(img, r_foot_x + (src_x - boot_cx) + 2, dst_y, c)

static func _b_draw_articulated_agent(img: Image, anat: Dictionary, look: Dictionary, targets: Dictionary, frame_idx: int, p: Dictionary) -> Dictionary:
	var bo: Image = anat["bo"]
	var heads: Dictionary = anat["heads"]
	var back_hair: Image = anat["back_hair"]

	var skin_hex: Array = targets.get("skin", ["#f5c5ad", "#d88b7c", "#a04e51"])
	var outfit_hex: Array = targets.get("outfit", ["#5e6173", "#3e425d", "#302d49", "#201c39", "#161023"])
	var accent_hex: Array = targets.get("accent", ["#38aaab", "#317d89"])

	var skin0 = _hex_to_color8(str(skin_hex[0]))
	var skin1 = _hex_to_color8(str(skin_hex[mini(1, skin_hex.size() - 1)]))
	var out0 = _hex_to_color8(str(outfit_hex[0]))
	var out1 = _hex_to_color8(str(outfit_hex[mini(1, outfit_hex.size() - 1)]))
	var out2 = _hex_to_color8(str(outfit_hex[mini(2, outfit_hex.size() - 1)]))
	var out3 = _hex_to_color8(str(outfit_hex[mini(3, outfit_hex.size() - 1)]))
	var acc0 = _hex_to_color8(str(accent_hex[0]))

	var hip_dx: int = p.get("hipDx", 0)
	var hip_dy: int = p.get("hipDy", 0)
	var torso_lean: int = p.get("torsoLean", 2)
	var torso_squash: int = p.get("torsoSquash", 0)
	var head_dx: int = p.get("headDx", 0)
	var head_dy: int = p.get("headDy", 0)
	var coat_sway: int = p.get("coatSway", 0)
	var hair_sway: int = p.get("hairSway", 0)

	var hip_x = B_AX + hip_dx
	var hip_y = B_AY - 34 + hip_dy
	var sh_x = hip_x + torso_lean
	var sh_y = hip_y - 36 + torso_squash

	var r_foot_x = B_AX + int(p.get("rFootDx", -11))
	var r_foot_y = B_AY + int(p.get("rFootDy", -2))
	var r_knee_x = B_AX + int(p.get("rKneeDx", -8))
	var r_knee_y = B_AY - 17 + int(p.get("rKneeDy", hip_dy >> 1))

	var f_foot_x = B_AX + int(p.get("fFootDx", 10))
	var f_foot_y = B_AY + int(p.get("fFootDy", 0))
	var f_knee_x = B_AX + int(p.get("fKneeDx", 12))
	var f_knee_y = B_AY - 16 + int(p.get("fKneeDy", hip_dy >> 1))

	# 1. Rear Arm
	var r_sh_x = sh_x - 6
	var r_sh_y = sh_y + 6
	var r_el_x = r_sh_x + int(p.get("rElDx", -5))
	var r_el_y = r_sh_y + int(p.get("rElDy", 9))
	var r_ha_x = r_el_x + int(p.get("rHaDx", 7))
	var r_ha_y = r_el_y + int(p.get("rHaDy", -2))

	_b_draw_capsule(img, r_sh_x, r_sh_y, r_el_x, r_el_y, 2.7, out1, out2, out3)
	_b_draw_capsule(img, r_el_x, r_el_y, r_ha_x, r_ha_y, 2.4, out1, out2, out3)
	_b_draw_rect(img, r_ha_x - 2, r_ha_y - 2, 5, 5, C_OUTLINE)
	_b_draw_rect(img, r_ha_x - 1, r_ha_y - 1, 3, 3, skin1)

	# 2. Flowing Back Hair & Coat Tails
	var head_base_x = sh_x + 1 + head_dx
	var head_base_y = sh_y + 1 + head_dy
	for src_y in range(46, 80):
		var t = float(src_y - 46) / 34.0
		var sway = roundi(hair_sway * t)
		var dst_y = head_base_y + (src_y - 46)
		for src_x in range(36, 78):
			var c = back_hair.get_pixel(src_x, src_y)
			if c.a > 0.001:
				_b_put_px(img, head_base_x + (src_x - 58) + sway, dst_y, c)

	var out_id = str(look.get("outfit", ""))
	if "coat" in out_id:
		for src_y in range(82, 106):
			var t = float(src_y - 82) / 24.0
			var sway = roundi(coat_sway * t)
			var dst_y = hip_y + (src_y - 84)
			for src_x in range(41, 76):
				if src_x >= 48 and src_x < 68:
					continue
				var c = bo.get_pixel(src_x, src_y)
				if c.a > 0.001:
					_b_put_px(img, hip_x + (src_x - 58) + sway, dst_y, c)

	# 3 & 4. Rear & Front Legs
	_b_draw_articulated_leg(img, bo, false, hip_x - 5, hip_y, r_knee_x, r_knee_y, r_foot_x, r_foot_y)
	_b_draw_articulated_leg(img, bo, true, hip_x + 5, hip_y, f_knee_x, f_knee_y, f_foot_x, f_foot_y)

	# 5. Core Torso & Pelvis
	var ty0 = sh_y
	var ty1 = hip_y + 1
	var tdy = maxi(1, ty1 - ty0)
	for dst_y in range(ty0, ty1 + 1):
		var t = float(dst_y - ty0) / float(tdy)
		var src_y = roundi(46.0 + t * 39.0)
		var cur_cx = roundi(sh_x + t * (hip_x - sh_x))
		var tx_min = 49 if src_y >= 75 else 50
		var tx_max = 67 if src_y >= 75 else 66
		for src_x in range(tx_min, tx_max + 1):
			var c = bo.get_pixel(src_x, src_y)
			if c.a > 0.001:
				var east_shift = 1 if (src_x >= 53 and src_x <= 64 and src_y < 76) else 0
				var col = C_OUTLINE if (src_x == tx_min or src_x == tx_max) else c
				_b_put_px(img, cur_cx + (src_x - 58) + east_shift, dst_y, col)

	# Glowing Cybernetic Chest Reactor Conduit
	var core_x = roundi((sh_x + hip_x) * 0.5) + 3
	var core_y = sh_y + 12
	_b_draw_rect(img, core_x - 1, core_y - 1, 4, 4, C_OUTLINE)
	_b_draw_rect(img, core_x, core_y, 2, 2, C_CYAN_BRIGHT if (frame_idx % 2 == 0) else C_CYAN_NEON)

	# 6. Head, Face & Hair
	var eye_state = str(p.get("eyeState", "normal"))
	var head_canvas: Image = heads.get(eye_state, heads["normal"])
	for src_y in range(12, 47):
		var dst_y = head_base_y - (46 - src_y)
		for src_x in range(36, 82):
			var c = head_canvas.get_pixel(src_x, src_y)
			if c.a > 0.001:
				_b_put_px(img, head_base_x + (src_x - 58), dst_y, c)

	# 7. Front Arm
	var f_sh_x = sh_x + 6
	var f_sh_y = sh_y + 6
	var f_el_x = f_sh_x + int(p.get("fElDx", 4))
	var f_el_y = f_sh_y + int(p.get("fElDy", 9))
	var f_ha_x = f_el_x + int(p.get("fHaDx", 9))
	var f_ha_y = f_el_y + int(p.get("fHaDy", -3))

	_b_draw_capsule(img, f_sh_x, f_sh_y, f_el_x, f_el_y, 2.8, out0, out1, out2)
	_b_draw_line(img, f_sh_x - 1, f_sh_y - 2, f_sh_x + 2, f_sh_y - 1, acc0)
	_b_draw_capsule(img, f_el_x, f_el_y, f_ha_x, f_ha_y, 2.5, out0, out1, out2)
	_b_draw_line(img, f_el_x + 2, f_el_y, f_ha_x - 1, f_ha_y, acc0)
	_b_draw_rect(img, f_ha_x - 2, f_ha_y - 2, 5, 5, C_OUTLINE)
	_b_draw_rect(img, f_ha_x - 1, f_ha_y - 1, 3, 3, skin0)
	_b_put_px(img, f_ha_x, f_ha_y, acc0)

	return {
		"shX": sh_x, "shY": sh_y, "hipX": hip_x, "hipY": hip_y,
		"fHaX": f_ha_x, "fHaY": f_ha_y, "rHaX": r_ha_x, "rHaY": r_ha_y,
		"out0": out0, "out1": out1, "out2": out2, "out3": out3, "acc0": acc0
	}

static func _b_draw_buster_cannon(img: Image, cx: int, cy: int, info: Dictionary, firing: bool) -> void:
	var x0 = cx - 6
	var y0 = cy - 5
	var out0: Color = info["out0"]
	var out1: Color = info["out1"]
	var out2: Color = info["out2"]
	var out3: Color = info["out3"]
	var acc0: Color = info["acc0"]

	_b_draw_rect(img, x0, y0, 20, 10, C_OUTLINE)
	_b_draw_rect(img, x0 + 1, y0 + 1, 18, 2, out0)
	_b_draw_rect(img, x0 + 1, y0 + 3, 18, 4, out1)
	_b_draw_rect(img, x0 + 1, y0 + 7, 18, 2, out3)
	_b_draw_rect(img, x0 + 2, y0 - 2, 7, 3, C_OUTLINE)
	_b_draw_rect(img, x0 + 3, y0 - 1, 5, 1, acc0)
	_b_draw_rect(img, x0 - 2, y0 + 1, 3, 8, C_OUTLINE)
	_b_draw_rect(img, x0 - 1, y0 + 2, 2, 6, out2)
	for vx in [x0 + 4, x0 + 8, x0 + 12]:
		_b_draw_rect(img, vx, y0 + 3, 2, 4, C_CYAN_BRIGHT if firing else C_CYAN_NEON)
	_b_draw_rect(img, x0 + 16, y0 - 1, 5, 12, C_OUTLINE)
	_b_draw_rect(img, x0 + 17, y0, 3, 10, acc0)
	_b_draw_rect(img, x0 + 18, y0 + 2, 2, 6, C_CYAN_BRIGHT if firing else C_CYAN_NEON)

static func compose_battle_frames(raw_look: Dictionary, use_iris_override: bool = false) -> SpriteFrames:
	var cache_key = "IRIS_OVERRIDE" if use_iris_override else JSON.stringify(normalize(raw_look))
	if _battle_cache.has(cache_key):
		return _battle_cache[cache_key]

	var sf = SpriteFrames.new()
	sf.remove_animation("default")

	var anim_defs = [
		["idle", [0, 1, 2, 3, 4, 5, 6, 7], true, 8.0],
		["move", [8, 9, 10], false, 14.0],
		["shoot", [11, 12, 13], false, 12.0],
		["charge", [14, 15, 16, 17, 18, 19], true, 12.0],
		["sword", [20, 21, 22, 23], false, 14.0],
		["hurt", [24, 25], false, 8.0]
	]

	if use_iris_override and ResourceLoader.exists(IRIS_BATTLE_SHEET):
		var sheet_tex: Texture2D = load(IRIS_BATTLE_SHEET)
		for ad in anim_defs:
			var a_name = ad[0]
			var f_indices: Array = ad[1]
			sf.add_animation(a_name)
			sf.set_animation_loop(a_name, ad[2])
			sf.set_animation_speed(a_name, ad[3])
			for fi in f_indices:
				var at = AtlasTexture.new()
				at.atlas = sheet_tex
				at.region = Rect2(fi * B_FW, 0, B_FW, B_FH)
				sf.add_frame(a_name, at)
		_battle_cache[cache_key] = sf
		return sf

	# Dynamically build 26-frame articulated custom Agent sheet
	var comp = _compose_raw_layers(raw_look)
	var look: Dictionary = comp["look"]
	var targets: Dictionary = comp["targets"]
	var anat = _b_extract_anatomy(comp)

	var frame_textures: Array[ImageTexture] = []
	frame_textures.resize(B_NF)

	# 1. IDLE (Frames 0..7)
	var idle_hip_dy = [0, 1, 2, 2, 1, 0, -1, 0]
	var idle_lean = [2, 2, 3, 3, 2, 1, 1, 2]
	var idle_head_dy = [0, 0, 1, 2, 2, 1, 0, 0]
	var idle_coat = [-1, 0, 2, 3, 2, 0, -2, -1]
	var idle_hair = [0, 1, 2, 2, 1, 0, -1, 0]
	var idle_arm_dy = [-4, -3, -2, -3, -4, -5, -5, -4]

	for i in range(8):
		var f_img = Image.create(B_FW, B_FH, false, Image.FORMAT_RGBA8)
		_b_draw_tron_floor_pad(f_img, B_AX, B_AY, i, false)
		var info = _b_draw_articulated_agent(f_img, anat, look, targets, i, {
			"hipDy": idle_hip_dy[i], "torsoLean": idle_lean[i], "headDy": idle_head_dy[i],
			"coatSway": idle_coat[i], "hairSway": idle_hair[i],
			"rFootDx": -11, "rFootDy": -2, "rKneeDx": -8,
			"fFootDx": 10, "fFootDy": 0, "fKneeDx": 12 + (1 if idle_hip_dy[i] > 0 else 0),
			"rElDx": -5, "rElDy": 8, "rHaDx": 7, "rHaDy": -2,
			"fElDx": 4, "fElDy": 9, "fHaDx": 10, "fHaDy": idle_arm_dy[i],
			"eyeState": "blink" if i == 6 else "normal"
		})
		var hx = int(info["fHaX"]) + 7
		var hy = int(info["fHaY"]) - 2
		_b_draw_line(f_img, info["fHaX"] + 2, info["fHaY"], hx, hy - 4, C_CYAN_DARK)
		_b_draw_line(f_img, info["fHaX"] + 2, info["fHaY"], hx, hy + 2, C_CYAN_DARK)
		_b_draw_line(f_img, hx, hy - 8, hx + 8, hy - 11, C_CYAN_NEON)
		_b_draw_line(f_img, hx, hy + 6, hx + 8, hy + 3, C_CYAN_NEON)
		_b_draw_line(f_img, hx, hy - 8, hx, hy + 6, C_CYAN_NEON)
		_b_draw_line(f_img, hx + 8, hy - 11, hx + 8, hy + 3, C_CYAN_BRIGHT)
		for r_off in [-4, 0, 4]:
			_b_draw_line(f_img, hx + 2, hy + r_off - 1, hx + 6, hy + r_off - 3, C_CYAN_BRIGHT if r_off == 0 else C_CYAN_MID)
		for n in range(3):
			var ang = (i * PI / 4.0) + (n * 2.0 * PI / 3.0)
			var nx = roundi(hx + 4.0 + cos(ang) * 9.0)
			var ny = roundi(hy - 2.0 + sin(ang) * 8.0)
			_b_draw_rect(f_img, nx - 1, ny - 1, 3, 3, C_OUTLINE)
			_b_put_px(f_img, nx, ny, C_CYAN_BRIGHT if n == (i % 3) else C_CYAN_NEON)
		frame_textures[i] = ImageTexture.create_from_image(f_img)

	# 2. MOVE (Frames 8..10)
	for m_i in range(3):
		var fi = 8 + m_i
		var f_img = Image.create(B_FW, B_FH, false, Image.FORMAT_RGBA8)
		_b_draw_tron_floor_pad(f_img, B_AX, B_AY, fi, true)
		_b_draw_articulated_agent(f_img, anat, look, targets, fi, {
			"hipDx": 6 if m_i == 1 else 2, "hipDy": -2 if m_i == 1 else 3,
			"torsoLean": 7 if m_i == 1 else 4, "torsoSquash": 1,
			"headDx": 2, "headDy": 1, "coatSway": -7, "hairSway": -6,
			"rFootDx": -18, "rFootDy": -4, "rKneeDx": -9,
			"fFootDx": 12, "fFootDy": -4 if m_i == 1 else 0, "fKneeDx": 17,
			"rElDx": -7, "rElDy": 5, "rHaDx": -6, "rHaDy": 4,
			"fElDx": 6, "fElDy": 5, "fHaDx": 10, "fHaDy": -2,
			"eyeState": "visor"
		})
		for ry in [B_AY - 76, B_AY - 58, B_AY - 40, B_AY - 22]:
			_b_draw_line(f_img, B_AX - 36, ry, B_AX - 10, ry, C_CYAN_NEON)
		frame_textures[fi] = ImageTexture.create_from_image(f_img)

	# 3. SHOOT (Frames 11..13)
	for s_i in range(3):
		var fi = 11 + s_i
		var f_img = Image.create(B_FW, B_FH, false, Image.FORMAT_RGBA8)
		_b_draw_tron_floor_pad(f_img, B_AX, B_AY, s_i * 2, true)
		var info_s = _b_draw_articulated_agent(f_img, anat, look, targets, fi, {
			"hipDx": -2 if s_i == 1 else 1, "hipDy": 2,
			"torsoLean": -2 if s_i == 1 else 2,
			"coatSway": 3 if s_i == 1 else -1, "hairSway": 2 if s_i == 1 else -1,
			"rFootDx": -13, "rFootDy": -2, "rKneeDx": -8,
			"fFootDx": 10, "fFootDy": 0, "fKneeDx": 12,
			"rElDx": 4, "rElDy": 4, "rHaDx": 8, "rHaDy": -3,
			"fElDx": 7, "fElDy": 0, "fHaDx": 9, "fHaDy": 0,
			"eyeState": "visor"
		})
		var bx = int(info_s["fHaX"])
		var by = int(info_s["fHaY"])
		_b_draw_buster_cannon(f_img, bx, by, info_s, s_i == 1)
		if s_i == 1:
			var mx = bx + 17
			_b_draw_rect(f_img, mx, by - 3, B_FW - mx, 7, C_CYAN_NEON)
			_b_draw_rect(f_img, mx, by - 1, B_FW - mx, 3, C_CYAN_BRIGHT)
		frame_textures[fi] = ImageTexture.create_from_image(f_img)

	# 4. CHARGE (Frames 14..19)
	var c_hip_dy = [3, 4, 4, 3, 2, 3]
	var c_sway = [-2, -4, -6, -7, -5, -3]
	for c_i in range(6):
		var fi = 14 + c_i
		var f_img = Image.create(B_FW, B_FH, false, Image.FORMAT_RGBA8)
		_b_draw_tron_floor_pad(f_img, B_AX, B_AY, c_i, true)
		var info_c = _b_draw_articulated_agent(f_img, anat, look, targets, fi, {
			"hipDy": c_hip_dy[c_i], "torsoLean": 2, "headDy": 1,
			"coatSway": c_sway[c_i], "hairSway": c_sway[c_i],
			"rFootDx": -13, "rFootDy": -2, "rKneeDx": -9,
			"fFootDx": 11, "fFootDy": 0, "fKneeDx": 14,
			"rElDx": 4, "rElDy": 5, "rHaDx": 11, "rHaDy": -4 + (c_i % 2),
			"fElDx": 5, "fElDy": 8, "fHaDx": 10, "fHaDy": -3 - (c_i % 2),
			"eyeState": "visor"
		})
		var ox = int(info_c["fHaX"]) + 7
		var oy = int(info_c["fHaY"]) - 2
		var orb_r = 6 + c_i
		for deg in range(0, 360, 15):
			var rad = deg_to_rad(deg + c_i * 25)
			_b_put_px(f_img, ox + cos(rad) * orb_r, oy + sin(rad) * orb_r, C_CYAN_BRIGHT if (deg % 45 == 0) else C_CYAN_NEON)
		var core_r = 2 + (c_i >> 1)
		_b_draw_rect(f_img, ox - core_r, oy - core_r, core_r * 2 + 1, core_r * 2 + 1, C_CYAN_NEON)
		_b_draw_rect(f_img, ox - core_r + 1, oy - core_r + 1, core_r * 2 - 1, core_r * 2 - 1, C_CYAN_BRIGHT)
		frame_textures[fi] = ImageTexture.create_from_image(f_img)

	# 5. SWORD (Frames 20..23)
	for sw_i in range(4):
		var fi = 20 + sw_i
		var f_img = Image.create(B_FW, B_FH, false, Image.FORMAT_RGBA8)
		_b_draw_tron_floor_pad(f_img, B_AX + (3 if sw_i in [1, 2] else 0), B_AY, sw_i, true)
		var info_sw = _b_draw_articulated_agent(f_img, anat, look, targets, fi, {
			"hipDx": 7 if sw_i in [1, 2] else -2, "hipDy": 4 if sw_i in [1, 2] else 2,
			"torsoLean": 6 if sw_i in [1, 2] else -1, "torsoSquash": 1,
			"coatSway": -6 if sw_i in [1, 2] else 2, "hairSway": -5 if sw_i in [1, 2] else 1,
			"rFootDx": -14, "rFootDy": -2, "rKneeDx": -6,
			"fFootDx": 16 if sw_i in [1, 2] else 9, "fFootDy": 0, "fKneeDx": 19 if sw_i in [1, 2] else 11,
			"rElDx": -6, "rElDy": 6, "rHaDx": -4, "rHaDy": 4,
			"fElDx": 10 if sw_i in [1, 2] else 0, "fElDy": 2 if sw_i in [1, 2] else -6,
			"fHaDx": 11 if sw_i in [1, 2] else 3, "fHaDy": 2 if sw_i in [1, 2] else -9,
			"eyeState": "visor"
		})
		if sw_i in [1, 2]:
			var scx = int(info_sw["shX"]) + 8
			var scy = int(info_sw["shY"]) + 14
			for deg in range(-72, 73, 2):
				var rad = deg_to_rad(deg)
				for r in range(34, 48):
					var px = scx + cos(rad) * r
					var py = scy + sin(rad) * (r * 1.08)
					_b_put_px(f_img, px, py, C_CYAN_BRIGHT if r >= 46 else C_CYAN_NEON)
		frame_textures[fi] = ImageTexture.create_from_image(f_img)

	# 6. HURT (Frames 24..25)
	for h_i in range(2):
		var fi = 24 + h_i
		var f_img = Image.create(B_FW, B_FH, false, Image.FORMAT_RGBA8)
		_b_draw_tron_floor_pad(f_img, B_AX - 2, B_AY, h_i, false)
		_b_draw_articulated_agent(f_img, anat, look, targets, fi, {
			"hipDx": -5 if h_i == 0 else -3, "hipDy": 3,
			"torsoLean": -5 if h_i == 0 else -3,
			"headDx": -3, "headDy": -1, "coatSway": 6, "hairSway": 5,
			"rFootDx": -15, "rFootDy": -2, "rKneeDx": -10,
			"fFootDx": 7, "fFootDy": -2 if h_i == 0 else 0, "fKneeDx": 8,
			"rElDx": -7, "rElDy": 3, "rHaDx": -5, "rHaDy": -3,
			"fElDx": -3, "fElDy": 4, "fHaDx": 4, "fHaDy": -5,
			"eyeState": "blink"
		})
		if h_i == 0:
			for gy in [32, 54, 78, 96]:
				_b_draw_line(f_img, B_AX - 24, gy, B_AX + 24, gy, C_RED_GLITCH)
		frame_textures[fi] = ImageTexture.create_from_image(f_img)

	for ad in anim_defs:
		var a_name = ad[0]
		var f_indices: Array = ad[1]
		sf.add_animation(a_name)
		sf.set_animation_loop(a_name, ad[2])
		sf.set_animation_speed(a_name, ad[3])
		for fi in f_indices:
			sf.add_frame(a_name, frame_textures[fi])

	if _battle_cache.size() > 15:
		_battle_cache.clear()
	_battle_cache[cache_key] = sf
	return sf
