extends RefCounted
class_name NetAbyssBuilder

## Procedural cyberspace horizon grid, arcology monoliths, sky-rings,
## and streaming data ribbons for Net zones.

const ABYSS_GRID_SHADER: Shader = preload("res://shaders/cyber_grid_floor_3d.gdshader")

static func build_cyberspace_abyss(
	zone: Node3D,
	node_id: String,
	accent_color: Color,
	style_preset: String,
	ribbons_out: Array[Dictionary],
	fx_out: Array[Dictionary]
) -> void:
	ribbons_out.clear()
	fx_out.clear()
	var abyss := Node3D.new()
	abyss.name = "CyberspaceAbyss"
	zone.add_child(abyss)

	var p_node: Node3D = null
	if zone.has_method("get_player_node"):
		var pv = zone.call("get_player_node")
		if pv is Node3D:
			p_node = pv as Node3D

	var grid_bg := Color(0.12, 0.11, 0.19, 1.0)
	var grid_line := Color(0.38, 0.31, 0.48, 1.0)
	if style_preset == "undercroft":
		var sub_slab := MeshInstance3D.new()
		sub_slab.name = "UndercroftVaultFloor"
		var splane := PlaneMesh.new()
		splane.size = Vector2(96.0, 96.0)
		sub_slab.mesh = splane
		var smat := NetMeshBuilder.create_pixel_trim_material(Color(0.055, 0.062, 0.09), Color(0.085, 0.095, 0.135), Color(0.22, 0.28, 0.38), 0.05, 12.0)
		sub_slab.material_override = smat
		sub_slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sub_slab.position = Vector3(0.0, -5.5, 0.0)
		abyss.add_child(sub_slab)

		var col_rng := RandomNumberGenerator.new()
		col_rng.seed = node_id.hash() + 409
		var pier_mat := NetMeshBuilder.create_pixel_trim_material(Color(0.075, 0.084, 0.12), Color(0.12, 0.135, 0.18), NetPalette.GOLD_DARK, 0.06, 16.0, true)
		if p_node != null and p_node.has_method("register_floor_shader_material"):
			p_node.call("register_floor_shader_material", pier_mat)
		for i in 18:
			var ang := (float(i) / 18.0) * TAU + col_rng.randf_range(-0.08, 0.08)
			var rad := col_rng.randf_range(16.5, 24.0)
			var px := cos(ang) * rad
			var pz := sin(ang) * rad
			# Keep foreground South-East camera sightline clear: cap SE piers below deck as structural pilings
			var in_se_front := (px + pz > 8.0) or (px > 2.0 and pz > 2.0)
			var pier := MeshInstance3D.new()
			pier.name = "VaultPier_%d" % i
			var pw := col_rng.randf_range(1.2, 2.2)
			var pd := col_rng.randf_range(1.2, 2.2)
			var ph := 4.8 if in_se_front else 16.0
			var py := -3.6 if in_se_front else 1.5
			var pbox := BoxMesh.new()
			pbox.size = Vector3(pw, ph, pd)
			pier.mesh = pbox
			pier.material_override = pier_mat
			pier.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pier.position = Vector3(px, py, pz)
			abyss.add_child(pier)
		return
	elif style_preset == "quarantine":
		grid_bg = Color(0.10, 0.04, 0.10, 1.0)
		grid_line = Color(1.0, 0.46, 0.24, 1.0)
	elif style_preset == "old_net":
		grid_bg = Color(0.05, 0.03, 0.14, 1.0)
		grid_line = Color(0.75, 0.36, 1.0, 1.0)

	# Layer 1: Luminous horizon grid plane
	var deep_grid := MeshInstance3D.new()
	deep_grid.name = "AbyssDeepGrid"
	var gplane := PlaneMesh.new()
	gplane.size = Vector2(96.0, 96.0)
	deep_grid.mesh = gplane
	var gmat := ShaderMaterial.new()
	gmat.shader = ABYSS_GRID_SHADER
	gmat.set_shader_parameter("grid_color", grid_line)
	gmat.set_shader_parameter("bg_color", grid_bg)
	deep_grid.material_override = gmat
	deep_grid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	deep_grid.position = Vector3(0.0, -11.5, 0.0)
	abyss.add_child(deep_grid)

	# Layer 2: Deterministic arcology skyline spires + floating sky-rings
	var rng := RandomNumberGenerator.new()
	rng.seed = node_id.hash() + 2037

	var tower_mat_a := NetMeshBuilder.create_pixel_trim_material(
		Color(0.24, 0.21, 0.32) if style_preset == "net_2_0" else Color(0.05, 0.06, 0.12),
		Color(0.38, 0.33, 0.46) if style_preset == "net_2_0" else Color(0.10, 0.10, 0.20),
		NetPalette.GOLD_MID if style_preset == "net_2_0" else accent_color, 0.10 if style_preset == "net_2_0" else 0.22, 6.0, true
	)
	var tower_mat_b := NetMeshBuilder.create_pixel_trim_material(
		Color(0.18, 0.17, 0.27) if style_preset == "net_2_0" else Color(0.08, 0.05, 0.14),
		Color(0.30, 0.27, 0.40) if style_preset == "net_2_0" else Color(0.14, 0.09, 0.24),
		NetPalette.TEAL_MID if style_preset == "net_2_0" else accent_color, 0.08 if style_preset == "net_2_0" else 0.16, 6.0, true
	)
	if p_node != null and p_node.has_method("register_floor_shader_material"):
		p_node.call("register_floor_shader_material", tower_mat_a)
		p_node.call("register_floor_shader_material", tower_mat_b)

	var strip_palette := [
		NetPalette.GOLD_LIGHT,
		NetPalette.CORAL_LIGHT,
		NetPalette.TEAL_MID,
		NetPalette.GOLD_MID
	] if style_preset == "net_2_0" else [accent_color, accent_color.lerp(Color.WHITE, 0.25)]

	for i in 24:
		var angle := (float(i) / 24.0) * TAU + rng.randf_range(-0.12, 0.12)
		var rad := rng.randf_range(23.0, 34.0)
		var tx := cos(angle) * rad
		var tz := sin(angle) * rad
		var in_se := (tx + tz > 14.0) or (tx > 5.0 and tz > 5.0)
		if in_se and rad < 28.0:
			continue
		var tw := rng.randf_range(1.1, 2.4)
		var td := rng.randf_range(1.1, 2.4)
		var th := rng.randf_range(5.5, 9.0) if in_se else rng.randf_range(8.0, 18.0)
		var tower := MeshInstance3D.new()
		tower.name = "Monolith_%d" % i
		var tbox := BoxMesh.new()
		tbox.size = Vector3(tw, th, td)
		tower.mesh = tbox
		tower.material_override = tower_mat_a if (i % 2 == 0) else tower_mat_b
		tower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tower.position = Vector3(tx, -13.0 + th * 0.5, tz)
		abyss.add_child(tower)

		var strip := MeshInstance3D.new()
		strip.name = "MonolithStrip_%d" % i
		var sbox := BoxMesh.new()
		sbox.size = Vector3(0.09, th * 0.85, 0.09)
		strip.mesh = sbox
		var scol: Color = strip_palette[i % strip_palette.size()]
		var smat := StandardMaterial3D.new()
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.albedo_color = Color(scol.r, scol.g, scol.b, 0.22)
		strip.material_override = smat
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		strip.position = Vector3(tx + tw * 0.51, -13.0 + th * 0.5, tz + td * 0.51)
		abyss.add_child(strip)

	# Layer 3: Subtle restrained streaming data ribbons
	for i in 14:
		var along_x := (i % 2) == 0
		var mi := MeshInstance3D.new()
		mi.name = "AbyssRibbon_%d" % i
		var box := BoxMesh.new()
		var len_u := rng.randf_range(5.0, 10.5)
		box.size = Vector3(len_u, 0.04, 0.09) if along_x else Vector3(0.09, 0.04, len_u)
		mi.mesh = box
		var r_col: Color = strip_palette[i % strip_palette.size()]
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(r_col.r, r_col.g, r_col.b, rng.randf_range(0.14, 0.24))
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(
			rng.randf_range(-12.0, 12.0),
			rng.randf_range(-4.2, -2.0),
			rng.randf_range(-12.0, 12.0)
		)
		abyss.add_child(mi)
		ribbons_out.append({
			"node": mi,
			"along_x": along_x,
			"speed": rng.randf_range(1.6, 3.6)
		})
