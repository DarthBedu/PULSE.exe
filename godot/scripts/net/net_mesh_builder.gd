extends RefCounted
class_name NetMeshBuilder

## Static 3D mesh, material, and texture-padding builders for Net overworld zones.

const ISO_SPRITE_SHADER: Shader = preload("res://shaders/net_iso_sprite.gdshader")
const PIXEL_TRIM_SHADER: Shader = preload("res://shaders/net_pixel_trim.gdshader")
const CHAR_SPRITE_SHADER: Shader = preload("res://shaders/net_char_sprite.gdshader")

static var active_env_tint: Color = Color(0.94, 0.85, 0.88, 1.0)
static var _soft_shadow_tex: ImageTexture = null
static var _bot_pad_cache: Dictionary = {}

static func clear_caches() -> void:
	_soft_shadow_tex = null
	_bot_pad_cache.clear()

static func create_pixel_trim_material(base_col: Color, trim_col: Color, accent_col: Color, accent_strength: float = 0.25, density: float = 40.0, enable_player_fade: bool = false) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = PIXEL_TRIM_SHADER
	mat.set_shader_parameter("base_color", base_col)
	mat.set_shader_parameter("trim_color", trim_col)
	mat.set_shader_parameter("accent_color", accent_col)
	mat.set_shader_parameter("accent_strength", accent_strength)
	mat.set_shader_parameter("pixel_density", density)
	mat.set_shader_parameter("enable_player_fade", enable_player_fade)
	return mat

static func get_texture_bottom_pad(tex: Texture2D) -> float:
	if tex == null:
		return 0.0
	var key := tex.resource_path if tex.resource_path != "" else str(tex.get_instance_id())
	if _bot_pad_cache.has(key):
		return float(_bot_pad_cache[key])
	var pad := 0.0
	var img := tex.get_image()
	if img != null and not img.is_empty():
		var w := img.get_width()
		var h := img.get_height()
		var max_y := -1
		for y in range(h - 1, -1, -1):
			for x in range(w):
				if img.get_pixel(x, y).a > 0.05:
					max_y = y
					break
			if max_y >= 0:
				break
		if max_y >= 0:
			pad = float(h - 1 - max_y)
	_bot_pad_cache[key] = pad
	return pad

static func create_char_sprite_material(
	tex: Texture2D,
	tint: Color = Color.WHITE,
	min_emit_floor: float = 0.40,
	rim_col: Color = Color(1.0, 0.82, 0.47, 1.0),
	rim_strength: float = 0.0,
	preserve_lum: float = 0.0
) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = CHAR_SPRITE_SHADER
	mat.set_shader_parameter("albedo_tex", tex)
	mat.set_shader_parameter("tint_color", tint)
	mat.set_shader_parameter("tint_preserve_lum", preserve_lum)
	mat.set_shader_parameter("min_emit_floor", min_emit_floor)
	mat.set_shader_parameter("rim_color", rim_col)
	mat.set_shader_parameter("rim_strength", rim_strength)
	mat.set_shader_parameter("alpha_mult", 1.0)
	return mat

static func create_iso_sprite_material(tex: Texture2D, tint: Color = Color.WHITE, highlight_col: Color = Color(1.0, 0.80, 0.34)) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = ISO_SPRITE_SHADER
	mat.set_shader_parameter("albedo_tex", tex)
	mat.set_shader_parameter("modulate_color", tint)
	mat.set_shader_parameter("env_tint", active_env_tint)
	mat.set_shader_parameter("env_harmony", 0.12)
	mat.set_shader_parameter("highlight_color", highlight_col)
	mat.set_shader_parameter("highlight_amount", 0.0)
	return mat

## Builds a true zero-distortion 2-face V-fold corner mesh aligned strictly to the
## exact 2:1 ortho-iso floor seams (zero depth_lift, natural SW/SE 2-tone lighting,
## exact 4-sided depth sorting). Falls back to a flat quad only for uncatalogued sprites.
static func create_iso_v_mesh(tex: Texture2D, screen_h: float, ground_rise_ratio: float = 0.185, flip_x: bool = false, _footprint: Vector2 = Vector2.ZERO) -> ArrayMesh:
	var tw := maxf(1.0, float(tex.get_width())) if tex else 160.0
	var th := maxf(1.0, float(tex.get_height())) if tex else 160.0
	var spec: Dictionary = NetBuildingDefs.get_spec(tex)
	if not spec.is_empty():
		var raw_tip_x := float(spec["tip_x_uv"])
		var tip_y := maxf(0.1, float(spec["tip_y_uv"]))
		var raw_left_u := float(spec["left_u"])
		var raw_right_u := float(spec["right_u"])
		var tip_x_eff := (1.0 - raw_tip_x) if flip_x else raw_tip_x
		var left_u_eff := (1.0 - raw_right_u) if flip_x else raw_left_u
		var right_u_eff := (1.0 - raw_left_u) if flip_x else raw_right_u

		# Footprint mode locks total iso horizontal span directly to (W + D) with exact 1:1 pixel AR;
		# height mode keeps small kiosks/props calibrated to physical screen_h.
		var ar := tw / th
		var screen_per_u := 1.0
		var screen_per_v := 1.0
		if str(spec.get("scale_mode", "height")) == "footprint":
			var fp: Vector2 = _footprint if (_footprint.x > 0.05 and _footprint.y > 0.05) else (spec["footprint"] as Vector2)
			screen_per_u = ((fp.x + fp.y) * 0.7071068) / maxf(0.05, right_u_eff - left_u_eff)
			screen_per_v = screen_per_u / ar
		else:
			screen_per_v = screen_h / tip_y
			screen_per_u = screen_per_v * ar

		var sx_left := tip_x_eff * screen_per_u
		var sx_right := (1.0 - tip_x_eff) * screen_per_u
		var len_x := sx_left / 0.7071068
		var len_z := sx_right / 0.7071068

		# Center the drawn structural wall box cleanly at local (0, 0, 0) flush on the floor
		var w_drawn := maxf(0.05, (tip_x_eff - left_u_eff) * screen_per_u / 0.7071068)
		var d_drawn := maxf(0.05, (right_u_eff - tip_x_eff) * screen_per_u / 0.7071068)
		var F := Vector3(w_drawn * 0.5, 0.004, d_drawn * 0.5)
		var L_ext := F + Vector3(-len_x, 0.0, 0.0)
		var R_ext := F + Vector3(0.0, 0.0, -len_z)

		var h_world := (tip_y * screen_per_v) / 0.8660254
		var F_top := F + Vector3(0.0, h_world, 0.0)
		var L_top := L_ext + Vector3(0.0, h_world, 0.0)
		var R_top := R_ext + Vector3(0.0, h_world, 0.0)

		var v_l_bot := tip_y - (0.5 * sx_left) / screen_per_v
		var v_r_bot := tip_y - (0.5 * sx_right) / screen_per_v
		var v_f_top := 0.0
		var v_l_top := v_l_bot - tip_y
		var v_r_top := v_r_bot - tip_y

		var u_left_edge := 1.0 if flip_x else 0.0
		var u_mid := (1.0 - tip_x_eff) if flip_x else tip_x_eff
		var u_right_edge := 0.0 if flip_x else 1.0

		# Soft SW/SE normal split (net-art-rules.md) avoids harsh roof creases while keeping 2-tone warmth
		var n_sw := Vector3(0.42, 0.38, 0.82).normalized()
		var n_se := Vector3(0.82, 0.38, 0.42).normalized()

		var st_v := SurfaceTool.new()
		st_v.begin(Mesh.PRIMITIVE_TRIANGLES)

		# Left Quad (SW face, z = +D/2) — Clockwise (CW) front-facing winding toward camera (+X, +Y, +Z)
		st_v.set_normal(n_sw); st_v.set_uv(Vector2(u_left_edge, v_l_bot)); st_v.add_vertex(L_ext)
		st_v.set_normal(n_sw); st_v.set_uv(Vector2(u_mid, v_f_top)); st_v.add_vertex(F_top)
		st_v.set_normal(n_sw); st_v.set_uv(Vector2(u_mid, tip_y)); st_v.add_vertex(F)

		st_v.set_normal(n_sw); st_v.set_uv(Vector2(u_left_edge, v_l_bot)); st_v.add_vertex(L_ext)
		st_v.set_normal(n_sw); st_v.set_uv(Vector2(u_left_edge, v_l_top)); st_v.add_vertex(L_top)
		st_v.set_normal(n_sw); st_v.set_uv(Vector2(u_mid, v_f_top)); st_v.add_vertex(F_top)

		# Right Quad (SE face, x = +W/2) — Clockwise (CW) front-facing winding toward camera (+X, +Y, +Z)
		st_v.set_normal(n_se); st_v.set_uv(Vector2(u_mid, tip_y)); st_v.add_vertex(F)
		st_v.set_normal(n_se); st_v.set_uv(Vector2(u_right_edge, v_r_top)); st_v.add_vertex(R_top)
		st_v.set_normal(n_se); st_v.set_uv(Vector2(u_right_edge, v_r_bot)); st_v.add_vertex(R_ext)

		st_v.set_normal(n_se); st_v.set_uv(Vector2(u_mid, tip_y)); st_v.add_vertex(F)
		st_v.set_normal(n_se); st_v.set_uv(Vector2(u_mid, v_f_top)); st_v.add_vertex(F_top)
		st_v.set_normal(n_se); st_v.set_uv(Vector2(u_right_edge, v_r_top)); st_v.add_vertex(R_top)

		return st_v.commit()

	var bot_pad := get_texture_bottom_pad(tex)
	var screen_w := screen_h * (tw / th)
	var hw := screen_w * 0.5
	var y_tip_uv := 1.0 - (bot_pad / th)
	var ground_rise := screen_h * ground_rise_ratio
	var s_top := y_tip_uv * screen_h
	var s_bot := (y_tip_uv - 1.0) * screen_h
	var depth_lift := maxf(0.04, (ground_rise - s_bot) * 1.15 + 0.03)

	var cam_right := Vector3(0.7071068, 0.0, -0.7071068)
	var cam_up := Vector3(-0.3535534, 0.8660254, -0.3535534)
	var cam_back := Vector3(0.6123724, 0.5, 0.6123724)
	var offset_back := cam_back * depth_lift

	var bl := -cam_right * hw + cam_up * (s_bot - ground_rise) + offset_back
	var br := cam_right * hw + cam_up * (s_bot - ground_rise) + offset_back
	var tl := -cam_right * hw + cam_up * (s_top - ground_rise) + offset_back
	var tr := cam_right * hw + cam_up * (s_top - ground_rise) + offset_back

	var u0 := 1.0 if flip_x else 0.0
	var u1 := 0.0 if flip_x else 1.0

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	st.set_normal(cam_back); st.set_uv(Vector2(u0, 1.0)); st.add_vertex(bl)
	st.set_normal(cam_back); st.set_uv(Vector2(u1, 0.0)); st.add_vertex(tr)
	st.set_normal(cam_back); st.set_uv(Vector2(u1, 1.0)); st.add_vertex(br)

	st.set_normal(cam_back); st.set_uv(Vector2(u0, 1.0)); st.add_vertex(bl)
	st.set_normal(cam_back); st.set_uv(Vector2(u0, 0.0)); st.add_vertex(tl)
	st.set_normal(cam_back); st.set_uv(Vector2(u1, 0.0)); st.add_vertex(tr)

	return st.commit()

static func get_soft_shadow_material(alpha: float = 0.45) -> StandardMaterial3D:
	if _soft_shadow_tex == null:
		var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		for y in 32:
			for x in 32:
				var dx := (float(x) + 0.5) / 16.0 - 1.0
				var dy := (float(y) + 0.5) / 16.0 - 1.0
				var d := sqrt(dx * dx + dy * dy)
				var a := pow(clampf(1.0 - d, 0.0, 1.0), 1.8)
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, a))
		_soft_shadow_tex = ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.albedo_texture = _soft_shadow_tex
	mat.albedo_color = Color(1.0, 1.0, 1.0, alpha)
	return mat
