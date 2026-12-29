extends RefCounted
class_name NetDecalBuilder

## Pattern A static builder for crisp pixel-art flush ground decals (TEXTURE_FILTER_NEAREST)
## that break floor repetition across Net 2.0, B1 Undercroft, Quarantine Firewall, and Archive 01.
## Strictly uses Warm Dusk Tokyo palette tones.

static var _tex_cache: Dictionary = {}

static func clear_caches() -> void:
	_tex_cache.clear()

static func _get_decal_texture(kind: String) -> ImageTexture:
	if _tex_cache.has(kind):
		return _tex_cache[kind] as ImageTexture
	var img: Image = null
	match kind:
		"mat":
			img = _make_mat_image()
		"grate":
			img = _make_grate_image()
		"leaves":
			img = _make_leaves_image()
		"puddle":
			img = _make_puddle_image()
		"scorch":
			img = _make_scorch_image()
		"crack":
			img = _make_crack_image()
		_:
			img = _make_crack_image()
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache[kind] = tex
	return tex

static func _make_mat_image() -> Image:
	var img := Image.create(24, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var edge := NetPalette.OUTLINE
	var border := NetPalette.CEDAR_DARK
	var body := NetPalette.TERRA_DARK
	var weave := NetPalette.TERRA_MID
	var stripe := NetPalette.GOLD_DARK
	for y in range(1, 15):
		for x in range(1, 23):
			if x == 1 or x == 22 or y == 1 or y == 14:
				img.set_pixel(x, y, Color(edge.r, edge.g, edge.b, 0.85))
			elif x == 2 or x == 21 or y == 2 or y == 13:
				img.set_pixel(x, y, border)
			elif y == 4 or y == 11:
				img.set_pixel(x, y, stripe)
			elif ((x + y) % 2) == 0:
				img.set_pixel(x, y, weave)
			else:
				img.set_pixel(x, y, body)
	# Subtle weathered scuffs
	for p in [Vector2i(5, 7), Vector2i(6, 7), Vector2i(14, 9), Vector2i(15, 8), Vector2i(18, 6)]:
		img.set_pixel(p.x, p.y, NetPalette.SHADOW_MID)
	return img

static func _make_grate_image() -> Image:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rim := NetPalette.SLATE_LIGHT
	var iron := NetPalette.SLATE_DARK
	var hole := NetPalette.OUTLINE
	var rust := NetPalette.TERRA_DARK
	for y in range(1, 15):
		for x in range(1, 15):
			if x == 1 or x == 14 or y == 1 or y == 14:
				img.set_pixel(x, y, Color(hole.r, hole.g, hole.b, 0.90))
			elif x == 2 or x == 13 or y == 2 or y == 13:
				img.set_pixel(x, y, rim)
			elif (x % 3 == 0) and (y >= 4 and y <= 11):
				img.set_pixel(x, y, hole)
			elif (x % 3 == 1) and (y >= 4 and y <= 11):
				img.set_pixel(x, y, Color(hole.r, hole.g, hole.b, 0.85))
			elif y == 7 or y == 8:
				img.set_pixel(x, y, NetPalette.SLATE_MID)
			else:
				img.set_pixel(x, y, iron)
	for rp in [Vector2i(2, 3), Vector2i(12, 12), Vector2i(3, 13), Vector2i(13, 4)]:
		img.set_pixel(rp.x, rp.y, rust)
	return img

static func _make_leaves_image() -> Image:
	var img := Image.create(24, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var leaf_a := NetPalette.GOLD_DARK
	var leaf_b := NetPalette.TERRA_MID
	var leaf_c := NetPalette.CORAL_DARK
	var pebble := NetPalette.IVORY_LIGHT
	var shade := NetPalette.SHADOW_MID
	var clusters := [
		[Vector2i(4, 6), leaf_a],
		[Vector2i(5, 7), leaf_b],
		[Vector2i(10, 4), leaf_b],
		[Vector2i(16, 8), leaf_c],
		[Vector2i(17, 9), leaf_a],
		[Vector2i(7, 15), leaf_a],
		[Vector2i(8, 16), leaf_c],
		[Vector2i(14, 18), leaf_b],
		[Vector2i(19, 15), leaf_a],
		[Vector2i(12, 11), pebble],
		[Vector2i(6, 11), pebble],
		[Vector2i(18, 5), pebble]
	]
	for entry in clusters:
		var pt: Vector2i = entry[0]
		var col: Color = entry[1]
		img.set_pixel(pt.x, pt.y, col)
		if pt.x + 1 < 24:
			img.set_pixel(pt.x + 1, pt.y, col.darkened(0.18))
		if pt.y + 1 < 24:
			img.set_pixel(pt.x, pt.y + 1, Color(shade.r, shade.g, shade.b, 0.55))
	return img

static func _make_puddle_image() -> Image:
	var img := Image.create(24, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rim := Color(NetPalette.SLATE_DARK.r, NetPalette.SLATE_DARK.g, NetPalette.SLATE_DARK.b, 0.55)
	var body := Color(NetPalette.TEAL_DARK.r, NetPalette.TEAL_DARK.g, NetPalette.TEAL_DARK.b, 0.52)
	var deep := Color(NetPalette.OUTLINE.r, NetPalette.OUTLINE.g, NetPalette.OUTLINE.b, 0.62)
	var glint := Color(NetPalette.TEAL_MID.r, NetPalette.TEAL_MID.g, NetPalette.TEAL_MID.b, 0.58)
	for y in range(24):
		for x in range(24):
			var dx := (float(x) - 11.5) / 9.2
			var dy := (float(y) - 11.5) / 6.8
			var wobble := sin(float(x) * 0.65) * 0.14 + cos(float(y) * 0.72) * 0.12
			var d := dx * dx + dy * dy + wobble
			if d < 0.42:
				img.set_pixel(x, y, deep)
			elif d < 0.78:
				img.set_pixel(x, y, body)
			elif d < 0.96:
				img.set_pixel(x, y, rim)
	for gp in [Vector2i(8, 9), Vector2i(9, 9), Vector2i(10, 9), Vector2i(15, 13), Vector2i(16, 13)]:
		img.set_pixel(gp.x, gp.y, glint)
	return img

static func _make_scorch_image() -> Image:
	var img := Image.create(24, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var soot := Color(NetPalette.OUTLINE.r, NetPalette.OUTLINE.g, NetPalette.OUTLINE.b, 0.72)
	var ash := Color(NetPalette.SHADOW_MID.r, NetPalette.SHADOW_MID.g, NetPalette.SHADOW_MID.b, 0.56)
	var rust := Color(NetPalette.TERRA_DARK.r, NetPalette.TERRA_DARK.g, NetPalette.TERRA_DARK.b, 0.52)
	for y in range(24):
		for x in range(24):
			var dx := (float(x) - 11.5) / 8.8
			var dy := (float(y) - 11.5) / 7.5
			var n := absf(sin(float(x) * 1.1 + float(y) * 0.7)) * 0.28
			var d := dx * dx + dy * dy + n
			if d < 0.46:
				img.set_pixel(x, y, soot)
			elif d < 0.76:
				img.set_pixel(x, y, ash)
			elif d < 0.98 and ((x + y) % 2 == 0):
				img.set_pixel(x, y, rust)
	# Subtle chipped hazard bar accents
	for hx in range(5, 19):
		if (hx % 4) < 2:
			img.set_pixel(hx, 3, Color(NetPalette.GOLD_DARK.r, NetPalette.GOLD_DARK.g, NetPalette.GOLD_DARK.b, 0.48))
			img.set_pixel(hx, 20, Color(NetPalette.GOLD_DARK.r, NetPalette.GOLD_DARK.g, NetPalette.GOLD_DARK.b, 0.48))
	return img

static func _make_crack_image() -> Image:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var dark := Color(NetPalette.OUTLINE.r, NetPalette.OUTLINE.g, NetPalette.OUTLINE.b, 0.68)
	var edge := Color(NetPalette.IVORY_LIGHT.r, NetPalette.IVORY_LIGHT.g, NetPalette.IVORY_LIGHT.b, 0.26)
	var pts: Array[Vector2i] = [
		Vector2i(2, 4), Vector2i(3, 5), Vector2i(4, 5), Vector2i(5, 6),
		Vector2i(6, 7), Vector2i(7, 7), Vector2i(8, 8), Vector2i(9, 9),
		Vector2i(10, 10), Vector2i(11, 10), Vector2i(12, 11), Vector2i(13, 12),
		Vector2i(7, 8), Vector2i(6, 9), Vector2i(5, 10), Vector2i(4, 11),
		Vector2i(9, 8), Vector2i(10, 7), Vector2i(11, 6)
	]
	for p in pts:
		img.set_pixel(p.x, p.y, dark)
		if p.y + 1 < 16 and img.get_pixel(p.x, p.y + 1).a < 0.05:
			img.set_pixel(p.x, p.y + 1, edge)
	return img

static func spawn_decal(
	zone: NetZoneBase,
	kind: String,
	pos: Vector3,
	size_xz: Vector2,
	rot_y_deg: float = 0.0,
	tint: Color = Color.WHITE
) -> MeshInstance3D:
	if zone == null:
		return null
	var mi := MeshInstance3D.new()
	mi.name = "Decal_" + kind
	var quad := QuadMesh.new()
	quad.size = size_xz
	mi.mesh = quad
	mi.rotation_degrees = Vector3(-90.0, rot_y_deg, 0.0)
	mi.position = Vector3(pos.x, pos.y + 0.011, pos.z)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _get_decal_texture(kind)
	mat.albedo_color = tint
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mat.roughness = 0.28 if kind == "puddle" else 0.88
	mat.metallic = 0.24 if kind == "grate" else (0.12 if kind == "puddle" else 0.02)
	mi.material_override = mat
	zone.add_child(mi)
	return mi
