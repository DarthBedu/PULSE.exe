extends RefCounted
class_name NetTerrainBuilder

## Modular Pattern A static builder for multi-elevation 2.5D Net terrain:
## sculpted decks with notched edges, solid pixel-trimmed retaining walls,
## recessed data/coolant channels, footbridges, corner buttresses, and
## stair-aware ledge collisions.

static func hide_flat_base_floor(zone: NetZoneBase) -> void:
	if zone == null or zone._net_tab == null:
		return
	var fm = zone._net_tab.get("floor_mesh")
	if fm is Node3D:
		(fm as Node3D).visible = false

static func _register_fade_mat(zone: NetZoneBase, mat: ShaderMaterial) -> void:
	var p: Node3D = zone.get_player_node()
	if p != null and p.has_method("register_floor_shader_material"):
		p.call("register_floor_shader_material", mat)

static func _subtract_intervals(a0: float, a1: float, gaps: Array) -> Array[Vector2]:
	var segs: Array[Vector2] = [Vector2(a0, a1)]
	for g in gaps:
		if not (g is Vector2):
			continue
		var gv: Vector2 = g as Vector2
		var g0: float = minf(gv.x, gv.y)
		var g1: float = maxf(gv.x, gv.y)
		var next_segs: Array[Vector2] = []
		for s in segs:
			if g1 <= s.x + 0.02 or g0 >= s.y - 0.02:
				next_segs.append(s)
			else:
				if g0 > s.x + 0.04:
					next_segs.append(Vector2(s.x, g0))
				if g1 < s.y - 0.04:
					next_segs.append(Vector2(g1, s.y))
		segs = next_segs
	return segs

static func _spawn_curb_line(
	zone: NetZoneBase,
	seg_name: String,
	p0: float,
	p1: float,
	fixed_coord: float,
	along_x: bool,
	y_top: float,
	curb_mat: ShaderMaterial,
	trim_mat: StandardMaterial3D
) -> void:
	var length: float = p1 - p0
	if length <= 0.14:
		return
	var mid: float = (p0 + p1) * 0.5
	var pos := Vector3(mid, y_top, fixed_coord) if along_x else Vector3(fixed_coord, y_top, mid)
	var curb_sz := Vector3(length, 0.14, 0.18) if along_x else Vector3(0.18, 0.14, length)
	var trim_sz := Vector3(length, 0.036, 0.06) if along_x else Vector3(0.06, 0.036, length)

	var curb := MeshInstance3D.new()
	curb.name = seg_name + "_Curb"
	var cm := BoxMesh.new()
	cm.size = curb_sz
	curb.mesh = cm
	curb.material_override = curb_mat
	curb.position = pos + Vector3(0.0, 0.07, 0.0)
	curb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	zone.add_child(curb)

	var trim := MeshInstance3D.new()
	trim.name = seg_name + "_Trim"
	var tm := BoxMesh.new()
	tm.size = trim_sz
	trim.mesh = tm
	trim.material_override = trim_mat
	trim.position = pos + Vector3(0.0, 0.155, 0.0)
	trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone.add_child(trim)

static func spawn_sculpted_deck(
	zone: NetZoneBase,
	deck_name: String,
	center_xz: Vector2,
	size_xz: Vector2,
	y_top: float,
	slab_h: float,
	tile_tex: Texture2D,
	curb_col: Color,
	accent_col: Color,
	floor_label: String = "1F",
	tint: Color = Color.WHITE,
	open_edges: Dictionary = {},
	register_height: bool = true,
	tile_scale: float = 1.0
) -> MeshInstance3D:
	var slab_base := curb_col.darkened(0.32)
	var use_fade: bool = slab_h >= 0.45
	var smat := NetMeshBuilder.create_pixel_trim_material(slab_base, curb_col, accent_col, 0.09, 36.0, use_fade)
	if use_fade:
		_register_fade_mat(zone, smat)

	var slab := MeshInstance3D.new()
	slab.name = deck_name
	var sbox := BoxMesh.new()
	sbox.size = Vector3(size_xz.x, slab_h, size_xz.y)
	slab.mesh = sbox
	slab.material_override = smat
	slab.position = Vector3(center_xz.x, y_top - slab_h * 0.5, center_xz.y)
	slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone.add_child(slab)

	if tile_tex != null:
		var top_plane := MeshInstance3D.new()
		top_plane.name = deck_name + "_Floor"
		var plane := PlaneMesh.new()
		plane.size = size_xz
		top_plane.mesh = plane
		var fmat := ShaderMaterial.new()
		fmat.shader = NetZoneBase.FLOOR_SHADER
		fmat.set_shader_parameter("floor_tex", tile_tex)
		fmat.set_shader_parameter("use_floor_tex", true)
		fmat.set_shader_parameter("tint_color", tint)
		fmat.set_shader_parameter("accent_color", accent_col)
		fmat.set_shader_parameter("tile_scale", tile_scale)
		fmat.set_shader_parameter("trace_glow_strength", 0.0)
		fmat.set_shader_parameter("foot_glow_strength", 0.18)
		top_plane.material_override = fmat
		top_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		top_plane.position = Vector3(center_xz.x, y_top + 0.002, center_xz.y)
		zone.add_child(top_plane)
		_register_fade_mat(zone, fmat)

	var cmat := NetMeshBuilder.create_pixel_trim_material(curb_col, curb_col.lightened(0.16), accent_col, 0.08, 40.0, use_fade)
	if use_fade:
		_register_fade_mat(zone, cmat)
	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = curb_col.darkened(0.28)
	trim_mat.roughness = 0.84
	trim_mat.metallic = 0.12
	trim_mat.emission_enabled = false

	var x0: float = center_xz.x - size_xz.x * 0.5
	var x1: float = center_xz.x + size_xz.x * 0.5
	var z0: float = center_xz.y - size_xz.y * 0.5
	var z1: float = center_xz.y + size_xz.y * 0.5

	for side_key in ["north", "south", "west", "east"]:
		var spec = open_edges.get(side_key, [])
		if spec is String and str(spec) == "open":
			continue
		var gaps: Array = spec if spec is Array else []
		if side_key == "north":
			for seg in _subtract_intervals(x0 - 0.08, x1 + 0.08, gaps):
				_spawn_curb_line(zone, deck_name + "_N", seg.x, seg.y, z0 - 0.06, true, y_top, cmat, trim_mat)
		elif side_key == "south":
			for seg in _subtract_intervals(x0 - 0.08, x1 + 0.08, gaps):
				_spawn_curb_line(zone, deck_name + "_S", seg.x, seg.y, z1 + 0.06, true, y_top, cmat, trim_mat)
		elif side_key == "west":
			for seg in _subtract_intervals(z0 - 0.08, z1 + 0.08, gaps):
				_spawn_curb_line(zone, deck_name + "_W", seg.x, seg.y, x0 - 0.06, false, y_top, cmat, trim_mat)
		elif side_key == "east":
			for seg in _subtract_intervals(z0 - 0.08, z1 + 0.08, gaps):
				_spawn_curb_line(zone, deck_name + "_E", seg.x, seg.y, x1 + 0.06, false, y_top, cmat, trim_mat)

	if register_height:
		var p: Node3D = zone.get_player_node()
		if p != null and p.has_method("add_height_region"):
			p.call("add_height_region", Rect2(x0, z0, size_xz.x, size_xz.y), y_top, y_top, "flat", floor_label)

	return slab

static func spawn_retaining_ledge_collisions(
	zone: NetZoneBase,
	deck_rect: Rect2,
	sides: Array[String],
	openings: Array[Rect2]
) -> void:
	var thick: float = 0.22
	var half_t: float = thick * 0.5
	for side_key in sides:
		var gaps: Array = []
		if side_key == "north" or side_key == "south":
			var edge_z: float = deck_rect.position.y if side_key == "north" else deck_rect.end.y
			for op in openings:
				if op.position.y - 0.45 <= edge_z and op.end.y + 0.45 >= edge_z:
					gaps.append(Vector2(op.position.x, op.end.x))
			for seg in _subtract_intervals(deck_rect.position.x, deck_rect.end.x, gaps):
				if seg.y - seg.x > 0.12:
					zone.register_rect_obstacle(Rect2(seg.x, edge_z - half_t, seg.y - seg.x, thick))
		else:
			var edge_x: float = deck_rect.position.x if side_key == "west" else deck_rect.end.x
			for op in openings:
				if op.position.x - 0.45 <= edge_x and op.end.x + 0.45 >= edge_x:
					gaps.append(Vector2(op.position.y, op.end.y))
			for seg in _subtract_intervals(deck_rect.position.y, deck_rect.end.y, gaps):
				if seg.y - seg.x > 0.12:
					zone.register_rect_obstacle(Rect2(edge_x - half_t, seg.x, thick, seg.y - seg.x))

static func spawn_recessed_channel(
	zone: NetZoneBase,
	chan_name: String,
	center_xz: Vector2,
	size_xz: Vector2,
	y_bottom: float,
	y_rim: float,
	liquid_col: Color,
	wall_col: Color,
	register_obstacle: bool = true
) -> Node3D:
	var root := Node3D.new()
	root.name = chan_name
	zone.add_child(root)

	var liq := MeshInstance3D.new()
	liq.name = chan_name + "_Liquid"
	var lplane := PlaneMesh.new()
	lplane.size = size_xz
	liq.mesh = lplane
	var lmat := ShaderMaterial.new()
	lmat.shader = NetZoneBase.CONDUIT_SHADER
	lmat.set_shader_parameter("accent_color", liquid_col)
	lmat.set_shader_parameter("length_units", maxf(size_xz.x, size_xz.y))
	lmat.set_shader_parameter("scroll_speed", 0.9)
	lmat.set_shader_parameter("opacity", 0.88)
	liq.material_override = lmat
	liq.position = Vector3(center_xz.x, y_bottom, center_xz.y)
	liq.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(liq)

	var w_h: float = maxf(0.18, y_rim - y_bottom)
	var wmat := NetMeshBuilder.create_pixel_trim_material(wall_col.darkened(0.28), wall_col, liquid_col, 0.12, 36.0, false)
	var hx: float = size_xz.x * 0.5
	var hz: float = size_xz.y * 0.5
	var wt: float = 0.16
	for spec in [
		[Vector3(center_xz.x - hx - wt * 0.5, y_bottom + w_h * 0.5, center_xz.y), Vector3(wt, w_h, size_xz.y + wt * 2.0)],
		[Vector3(center_xz.x + hx + wt * 0.5, y_bottom + w_h * 0.5, center_xz.y), Vector3(wt, w_h, size_xz.y + wt * 2.0)],
		[Vector3(center_xz.x, y_bottom + w_h * 0.5, center_xz.y - hz - wt * 0.5), Vector3(size_xz.x, w_h, wt)],
		[Vector3(center_xz.x, y_bottom + w_h * 0.5, center_xz.y + hz + wt * 0.5), Vector3(size_xz.x, w_h, wt)]
	]:
		var wall := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = spec[1]
		wall.mesh = bm
		wall.material_override = wmat
		wall.position = spec[0]
		wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(wall)

	if register_obstacle:
		zone.register_rect_obstacle(Rect2(center_xz.x - hx, center_xz.y - hz, size_xz.x, size_xz.y))

	return root

static func spawn_footbridge(
	zone: NetZoneBase,
	bridge_name: String,
	center_xz: Vector2,
	size_xz: Vector2,
	y_top: float,
	axis: String,
	deck_col: Color,
	accent_col: Color,
	floor_label: String = "BRIDGE"
) -> Node3D:
	var root := Node3D.new()
	root.name = bridge_name
	zone.add_child(root)

	var dmat := NetMeshBuilder.create_pixel_trim_material(deck_col, deck_col.lightened(0.18), accent_col, 0.08, 40.0, true)
	_register_fade_mat(zone, dmat)

	var deck := MeshInstance3D.new()
	deck.name = bridge_name + "_Deck"
	var dm := BoxMesh.new()
	dm.size = Vector3(size_xz.x, 0.16, size_xz.y)
	deck.mesh = dm
	deck.material_override = dmat
	deck.position = Vector3(center_xz.x, y_top - 0.06, center_xz.y)
	deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(deck)

	var rail_mat := StandardMaterial3D.new()
	rail_mat.albedo_color = deck_col.darkened(0.25)
	rail_mat.roughness = 0.82
	rail_mat.metallic = 0.14
	rail_mat.emission_enabled = false

	var along_x: bool = (axis == "x")
	if along_x:
		for sz_off in [-size_xz.y * 0.5 + 0.08, size_xz.y * 0.5 - 0.08]:
			var par := MeshInstance3D.new()
			var pm := BoxMesh.new()
			pm.size = Vector3(size_xz.x + 0.06, 0.28, 0.12)
			par.mesh = pm
			par.material_override = dmat
			par.position = Vector3(center_xz.x, y_top + 0.14, center_xz.y + sz_off)
			root.add_child(par)
			var cap := MeshInstance3D.new()
			var cm := BoxMesh.new()
			cm.size = Vector3(size_xz.x + 0.08, 0.04, 0.06)
			cap.mesh = cm
			cap.material_override = rail_mat
			cap.position = Vector3(center_xz.x, y_top + 0.30, center_xz.y + sz_off)
			root.add_child(cap)
	else:
		for sx_off in [-size_xz.x * 0.5 + 0.08, size_xz.x * 0.5 - 0.08]:
			var par := MeshInstance3D.new()
			var pm := BoxMesh.new()
			pm.size = Vector3(0.12, 0.28, size_xz.y + 0.06)
			par.mesh = pm
			par.material_override = dmat
			par.position = Vector3(center_xz.x + sx_off, y_top + 0.14, center_xz.y)
			root.add_child(par)
			var cap := MeshInstance3D.new()
			var cm := BoxMesh.new()
			cm.size = Vector3(0.06, 0.04, size_xz.y + 0.08)
			cap.mesh = cm
			cap.material_override = rail_mat
			cap.position = Vector3(center_xz.x + sx_off, y_top + 0.30, center_xz.y)
			root.add_child(cap)

	var p: Node3D = zone.get_player_node()
	if p != null and p.has_method("add_height_region"):
		p.call("add_height_region", Rect2(center_xz.x - size_xz.x * 0.5, center_xz.y - size_xz.y * 0.5, size_xz.x, size_xz.y), y_top, y_top, "flat", floor_label)

	return root

static func spawn_corner_buttresses(
	zone: NetZoneBase,
	corners: Array[Vector3],
	height: float,
	col: Color,
	accent_col: Color
) -> void:
	var bmat := NetMeshBuilder.create_pixel_trim_material(col.darkened(0.24), col.lightened(0.12), accent_col, 0.10, 32.0, true)
	_register_fade_mat(zone, bmat)
	var cap_mat := StandardMaterial3D.new()
	cap_mat.albedo_color = col.lightened(0.08)
	cap_mat.roughness = 0.80
	cap_mat.metallic = 0.22
	cap_mat.emission_enabled = false
	for i in corners.size():
		var c: Vector3 = corners[i]
		var pylon := MeshInstance3D.new()
		pylon.name = "CornerButtress_%d" % i
		var bm := BoxMesh.new()
		bm.size = Vector3(0.62, height, 0.62)
		pylon.mesh = bm
		pylon.material_override = bmat
		pylon.position = Vector3(c.x, c.y - height * 0.5 + 0.24, c.z)
		pylon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		zone.add_child(pylon)

		var cap := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.42, 0.08, 0.42)
		cap.mesh = cm
		cap.material_override = cap_mat
		cap.position = Vector3(c.x, c.y + 0.28, c.z)
		cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		zone.add_child(cap)
