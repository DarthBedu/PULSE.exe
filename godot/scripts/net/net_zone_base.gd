extends Node3D
class_name NetZoneBase

const INTERACTABLE_SCENE: PackedScene = preload("res://scenes/net/net_interactable.tscn")
const FLOOR_SHADER: Shader = preload("res://shaders/net_cyber_floor.gdshader")
const CONDUIT_SHADER: Shader = preload("res://shaders/net_conduit_strip.gdshader")
const RING_FX_SHADER: Shader = preload("res://shaders/net_energy_ring.gdshader")
const HOLO_BEAM_SHADER: Shader = preload("res://shaders/net_holo_beam.gdshader")
const NET20_DEFAULT_FLOOR_TEX: Texture2D = preload("res://assets/sprites/net/tiles/tile_plaza_ivory.png")

const ISO_PITCH_SCALE: float = 1.1547005 # 1.0 / cos(30 deg) for exact 2:1 ortho-iso

static func request_chatter_slot(owner: Node, is_proximity: bool = false) -> bool:
	return NetChatterBus.request_chatter_slot(owner, is_proximity)

static func release_chatter_slot(owner: Node) -> void:
	NetChatterBus.release_chatter_slot(owner)

static func clear_chatter_slot() -> void:
	NetChatterBus.clear_chatter_slot()

static func create_framed_plate(parent: Node3D, accent_color: Color, border_prio: int = 9, fill_prio: int = 10) -> Node3D:
	return NetChatterBus.create_framed_plate(parent, accent_color, border_prio, fill_prio)

static func fit_framed_plate(holder: Node3D, text: String, pixel_size: float, font_size: int, wrap_width_px: float = 0.0) -> void:
	NetChatterBus.fit_framed_plate(holder, text, pixel_size, font_size, wrap_width_px)

static func create_pixel_trim_material(base_col: Color, trim_col: Color, accent_col: Color, accent_strength: float = 0.25, density: float = 40.0, enable_player_fade: bool = false) -> ShaderMaterial:
	return NetMeshBuilder.create_pixel_trim_material(base_col, trim_col, accent_col, accent_strength, density, enable_player_fade)

static func get_texture_bottom_pad(tex: Texture2D) -> float:
	return NetMeshBuilder.get_texture_bottom_pad(tex)

static func create_iso_sprite_material(tex: Texture2D, tint: Color = Color.WHITE, highlight_col: Color = Color(1.0, 0.80, 0.34)) -> ShaderMaterial:
	return NetMeshBuilder.create_iso_sprite_material(tex, tint, highlight_col)

static func create_iso_v_mesh(tex: Texture2D, screen_h: float, ground_rise_ratio: float = 0.185, flip_x: bool = false, footprint: Vector2 = Vector2.ZERO) -> ArrayMesh:
	return NetMeshBuilder.create_iso_v_mesh(tex, screen_h, ground_rise_ratio, flip_x, footprint)

static func get_soft_shadow_material(alpha: float = 0.45) -> StandardMaterial3D:
	return NetMeshBuilder.get_soft_shadow_material(alpha)

var _net_tab: Control = null
var _node_id: String = ""
var _abyss_ribbons: Array[Dictionary] = []
var _animated_fx: Array[Dictionary] = []
var _animated_tickers: Array[Dictionary] = []

func setup_zone(net_tab: Control, node_id: String) -> void:
	_net_tab = net_tab
	_node_id = node_id
	_on_enter_zone()

func get_node_id() -> String:
	return _node_id

func request_battle(config: Dictionary) -> void:
	if _net_tab and _net_tab.has_method("request_zone_battle"):
		_net_tab.request_zone_battle(config)

## Override in subclasses (e.g. Net20HomeZone, OldNetStoryZone).
func _on_enter_zone() -> void:
	pass

## Override in subclasses to handle interactions by interact_id.
func on_interact(_interact_id: String) -> void:
	pass

## Override in story zones to react immediately after returning from a Net-triggered battle.
func on_battle_returned(_battle_id: String, _victory: bool) -> void:
	pass

func set_zone_atmosphere(preset: String) -> void:
	clear_chatter_slot()
	match preset:
		"undercroft":
			NetMeshBuilder.active_env_tint = Color(0.76, 0.80, 0.94, 1.0)
		"quarantine":
			NetMeshBuilder.active_env_tint = Color(1.0, 0.80, 0.72, 1.0)
		"old_net":
			NetMeshBuilder.active_env_tint = Color(0.84, 0.78, 1.0, 1.0)
		_:
			NetMeshBuilder.active_env_tint = Color(0.94, 0.85, 0.88, 1.0)
	if _net_tab and _net_tab.has_method("apply_zone_atmosphere"):
		_net_tab.apply_zone_atmosphere(preset)

## Paints a crisp, flush pixel-art tile surface patch (e.g., Terracotta Market Street,
## Park Grass, Cobalt Transit Avenue) at exact 1:1 world tile scale with optional border trim.
func spawn_surface_patch(
	patch_name: String,
	center_xz: Vector2,
	size_xz: Vector2,
	tile_tex: Texture2D,
	y_base: float = 0.008,
	tint: Color = Color.WHITE,
	border_col: Color = Color(0, 0, 0, 0),
	tile_scale: float = 1.0
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = patch_name
	var plane := PlaneMesh.new()
	plane.size = size_xz
	mi.mesh = plane
	var fmat := ShaderMaterial.new()
	fmat.shader = FLOOR_SHADER
	fmat.set_shader_parameter("floor_tex", tile_tex)
	fmat.set_shader_parameter("use_floor_tex", tile_tex != null)
	fmat.set_shader_parameter("tint_color", tint)
	fmat.set_shader_parameter("accent_color", NetPalette.TEAL_MID)
	fmat.set_shader_parameter("tile_scale", tile_scale)
	fmat.set_shader_parameter("trace_glow_strength", 0.0)
	fmat.set_shader_parameter("foot_glow_strength", 0.16)
	mi.material_override = fmat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(center_xz.x, y_base, center_xz.y)
	add_child(mi)
	var p := get_player_node()
	if p and p.has_method("register_floor_shader_material"):
		p.register_floor_shader_material(fmat)
	if border_col.a > 0.05:
		var bmat := create_pixel_trim_material(border_col, border_col.lightened(0.18), NetPalette.TEAL_MID, 0.0, 40.0)
		var hx := size_xz.x * 0.5
		var hz := size_xz.y * 0.5
		for spec in [
			[Vector3(center_xz.x, y_base, center_xz.y - hz), Vector3(size_xz.x + 0.12, 0.04, 0.12)],
			[Vector3(center_xz.x, y_base, center_xz.y + hz), Vector3(size_xz.x + 0.12, 0.04, 0.12)],
			[Vector3(center_xz.x - hx, y_base, center_xz.y), Vector3(0.12, 0.04, size_xz.y + 0.12)],
			[Vector3(center_xz.x + hx, y_base, center_xz.y), Vector3(0.12, 0.04, size_xz.y + 0.12)]
		]:
			var b := spawn_prop_box(patch_name + "_Edge", spec[0], spec[1], border_col)
			b.material_override = bmat
	return mi

func set_room_theme(floor_color: Color, bounds: Vector2, floor_tex: Texture2D = null, tile_repeat_divisor: float = 1.0, main_deck_size: Vector2 = Vector2.ZERO, accent_color: Color = Color(0.28, 0.98, 1.0, 1.0), sparkle_color: Color = Color(1.0, 0.85, 0.35, 1.0)) -> void:
	if _net_tab and _net_tab.has_method("configure_room"):
		_net_tab.configure_room(floor_color, bounds, floor_tex, tile_repeat_divisor, main_deck_size, accent_color, sparkle_color)

func register_obstacle(pos_xz: Vector2, radius: float) -> void:
	if _net_tab and _net_tab.has_method("add_room_obstacle"):
		_net_tab.add_room_obstacle(pos_xz, radius)

func register_rect_obstacle(rect: Rect2) -> void:
	var p := get_player_node()
	if p and p.has_method("add_rect_obstacle"):
		p.add_rect_obstacle(rect)

func unregister_rect_obstacle(rect: Rect2) -> void:
	var p := get_player_node()
	if p and p.has_method("remove_rect_obstacle"):
		p.remove_rect_obstacle(rect)

func spawn_ground_shadow(parent: Node3D, radius: float, alpha: float = 0.48) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "GroundShadow"
	var quad := QuadMesh.new()
	quad.size = Vector2(radius * 2.1, radius * 2.1)
	mi.mesh = quad
	mi.rotation_degrees.x = -90.0
	mi.material_override = get_soft_shadow_material(alpha)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0.0, 0.026, 0.0)
	parent.add_child(mi)
	return mi

func spawn_floor_glow_pool(pool_name: String, pos: Vector3, color: Color, radius: float = 2.0, intensity: float = 0.34) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = pool_name
	var quad := QuadMesh.new()
	quad.size = Vector2(radius * 2.0, radius * 2.0)
	mi.mesh = quad
	mi.rotation_degrees.x = -90.0
	var mat := ShaderMaterial.new()
	mat.shader = RING_FX_SHADER
	mat.set_shader_parameter("accent_color", color)
	mat.set_shader_parameter("mode", 0)
	mat.set_shader_parameter("intensity", intensity)
	mat.set_shader_parameter("speed", 1.1)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos + Vector3(0.0, 0.012, 0.0)
	add_child(mi)
	return mi

func set_player_spawn(pos: Vector3) -> void:
	if _net_tab and _net_tab.has_method("set_player_spawn"):
		_net_tab.set_player_spawn(pos)

## Spawns a 2:1 isometric building/kiosk using a V-folded 3D corner mesh so its
## diamond base sits flush on the floor, depth-sorts cleanly on all 4 sides, and
## catches real 3D lighting with zero perspective distortion.
func spawn_iso_building(
	id: String,
	title: String,
	action_text: String,
	pos: Vector3,
	color: Color,
	tex: Texture2D,
	target_height: float = 3.0,
	footprint_half: Vector2 = Vector2(1.0, 1.0),
	trigger_radius: float = 2.05,
	flip_x: bool = false
) -> NetInteractable:
	var item := INTERACTABLE_SCENE.instantiate() as NetInteractable
	item.name = id
	item.position = pos
	add_child(item)
	item.setup(id, title, action_text, color, tex, target_height, true, trigger_radius, flip_x, footprint_half * 2.0)
	item.interacted.connect(on_interact)
	var imat := item.get_iso_material()
	if imat != null:
		imat.set_shader_parameter("enable_player_fade", true)
		var p_fade := get_player_node()
		if p_fade and p_fade.has_method("register_floor_shader_material"):
			p_fade.register_floor_shader_material(imat)
	if footprint_half.x > 0.35 and footprint_half.y > 0.35:
		var sh := spawn_ground_shadow(item, maxf(footprint_half.x, footprint_half.y) * 1.04, 0.34)
		sh.scale = Vector3(footprint_half.x / maxf(footprint_half.x, footprint_half.y), footprint_half.y / maxf(footprint_half.x, footprint_half.y), 1.0)
		sh.position = Vector3(0.0, 0.013, 0.0)
	if footprint_half.x > 0.05 and footprint_half.y > 0.05:
		register_rect_obstacle(Rect2(pos.x - footprint_half.x, pos.z - footprint_half.y, footprint_half.x * 2.0, footprint_half.y * 2.0))
	return item

func spawn_interactable(id: String, title: String, action_text: String, pos: Vector3, color: Color, tex: Texture2D = null, target_height: float = 1.3, collider_radius: float = 0.0, shadow_radius: float = 0.0, billboard_sprite: bool = false, trigger_radius: float = 1.4) -> NetInteractable:
	var item := INTERACTABLE_SCENE.instantiate() as NetInteractable
	item.name = id
	item.position = pos
	add_child(item)
	item.setup(id, title, action_text, color, tex, target_height, false, maxf(trigger_radius, collider_radius + 0.95))
	var sp := item.get_node_or_null("Sprite3D") as Sprite3D
	if sp and not billboard_sprite:
		sp.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		sp.rotation_degrees = Vector3(0.0, 45.0, 0.0)
	item.interacted.connect(on_interact)
	if collider_radius > 0.0:
		register_obstacle(Vector2(pos.x, pos.z), collider_radius)
	if shadow_radius > 0.0:
		spawn_ground_shadow(item, shadow_radius)
	return item

func spawn_sprite_prop(prop_name: String, pos: Vector3, tex: Texture2D, target_height: float, collider_radius: float = 0.0, shadow_radius: float = 0.0, use_iso_v_mesh: bool = false) -> Node3D:
	if use_iso_v_mesh and tex != null:
		var root := Node3D.new()
		root.name = prop_name
		root.position = pos
		add_child(root)
		var mi := MeshInstance3D.new()
		mi.name = "IsoPropMesh"
		mi.mesh = create_iso_v_mesh(tex, target_height)
		var pmat := create_iso_sprite_material(tex)
		if target_height >= 1.15:
			pmat.set_shader_parameter("enable_player_fade", true)
			var p_prop := get_player_node()
			if p_prop and p_prop.has_method("register_floor_shader_material"):
				p_prop.register_floor_shader_material(pmat)
		mi.material_override = pmat
		root.add_child(mi)
		if collider_radius > 0.0:
			register_obstacle(Vector2(pos.x, pos.z), collider_radius)
		if shadow_radius > 0.0:
			spawn_ground_shadow(root, shadow_radius, 0.42)
		return root

	var sp := Sprite3D.new()
	sp.name = prop_name
	sp.texture = tex
	sp.centered = true
	sp.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sp.rotation_degrees = Vector3(0.0, 45.0, 0.0)
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.shaded = true
	sp.double_sided = true
	var h := maxf(1.0, float(tex.get_height())) if tex else 64.0
	var bot_pad := get_texture_bottom_pad(tex)
	var px := target_height / h
	sp.pixel_size = px
	sp.scale = Vector3(1.0, ISO_PITCH_SCALE, 1.0)
	var y_center := (target_height * 0.5 - bot_pad * px) * ISO_PITCH_SCALE
	sp.position = Vector3(pos.x, pos.y + y_center, pos.z)
	add_child(sp)
	if collider_radius > 0.0:
		register_obstacle(Vector2(pos.x, pos.z), collider_radius)
	if shadow_radius > 0.0:
		var sh := spawn_ground_shadow(self, shadow_radius, 0.42)
		sh.position = Vector3(pos.x, pos.y + 0.026, pos.z)
	return sp

func spawn_street_lamp(pos: Vector3, lamp_tex: Texture2D, light_col: Color = NetPalette.GOLD_LIGHT, add_omni: bool = false) -> Node3D:
	var lamp_root := Node3D.new()
	lamp_root.name = "CyberLamp"
	lamp_root.position = pos
	add_child(lamp_root)

	var target_h: float = 1.96
	var tw: float = maxf(1.0, float(lamp_tex.get_width())) if lamp_tex else 64.0
	var th: float = maxf(1.0, float(lamp_tex.get_height())) if lamp_tex else 64.0
	var bot_pad: float = get_texture_bottom_pad(lamp_tex)
	var px: float = target_h / th
	var qw: float = tw * px
	var qh: float = target_h * ISO_PITCH_SCALE
	var y_center: float = (target_h * 0.5 - bot_pad * px) * ISO_PITCH_SCALE

	var mi := MeshInstance3D.new()
	mi.name = "LampMesh"
	var quad := QuadMesh.new()
	quad.size = Vector2(qw, qh)
	mi.mesh = quad
	mi.rotation_degrees = Vector3(0.0, 45.0, 0.0)
	mi.position = Vector3(0.0, y_center, 0.0)
	var lmat := create_iso_sprite_material(lamp_tex, Color(0.96, 0.94, 0.92, 1.0), light_col)
	lmat.set_shader_parameter("enable_player_fade", true)
	mi.material_override = lmat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp_root.add_child(mi)

	var p := get_player_node()
	if p and p.has_method("register_floor_shader_material"):
		p.register_floor_shader_material(lmat)

	register_obstacle(Vector2(pos.x, pos.z), 0.18)
	var sh := spawn_ground_shadow(lamp_root, 0.28, 0.42)
	sh.position = Vector3(0.0, 0.026, 0.0)
	spawn_floor_glow_pool("LampGlow", pos, light_col, 1.45, 0.24 if add_omni else 0.13)
	if add_omni:
		spawn_point_light("LampOmni", pos + Vector3(0.0, 1.75, 0.0), light_col, 0.95, 4.8, 1.65)
	return lamp_root

func spawn_point_light(light_name: String, pos: Vector3, color: Color, energy: float = 1.4, light_range: float = 4.8, attenuation: float = 1.55) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = light_name
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = light_range
	light.omni_attenuation = attenuation
	light.shadow_enabled = false
	add_child(light)
	return light

func spawn_walkway_strip(strip_name: String, from_xz: Vector2, to_xz: Vector2, width: float, color: Color) -> MeshInstance3D:
	var delta := to_xz - from_xz
	var length := delta.length()
	if length < 0.05:
		return null
	var mi := MeshInstance3D.new()
	mi.name = strip_name
	var plane := PlaneMesh.new()
	plane.size = Vector2(width, length)
	mi.mesh = plane
	var mat := ShaderMaterial.new()
	mat.shader = CONDUIT_SHADER
	mat.set_shader_parameter("accent_color", color)
	mat.set_shader_parameter("length_units", length)
	mat.set_shader_parameter("scroll_speed", 1.1)
	mat.set_shader_parameter("opacity", 0.72)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mid := (from_xz + to_xz) * 0.5
	mi.position = Vector3(mid.x, 0.018, mid.y)
	mi.rotation.y = atan2(delta.x, delta.y)
	add_child(mi)
	return mi

func _spawn_curb_rail_segment(seg_name: String, center_x: float, z0: float, z1: float, curb_col: Color, rail_col: Color, y_base: float = 0.0) -> void:
	var seg_len := z1 - z0
	if seg_len <= 0.15:
		return
	var cz := (z0 + z1) * 0.5
	var c := spawn_prop_box("Curb_" + seg_name, Vector3(center_x, y_base, cz), Vector3(0.24, 0.16, seg_len), curb_col)
	c.material_override = create_pixel_trim_material(curb_col, curb_col * 1.45, rail_col, 0.22, 40.0)
	var rail := spawn_prop_box("Rail_" + seg_name, Vector3(center_x, y_base + 0.16, cz), Vector3(0.08, 0.045, seg_len), curb_col.darkened(0.24))
	if rail.material_override is StandardMaterial3D:
		var rmat := rail.material_override as StandardMaterial3D
		rmat.emission_enabled = false
		rmat.roughness = 0.84
		rmat.metallic = 0.14

## Flush illuminated cyber floor bezel (never collides with building's drawn isometric base).
func spawn_landmark_plinth(plinth_name: String, pos: Vector3, size_xz: Vector2, accent_color: Color) -> Node3D:
	var root := Node3D.new()
	root.name = plinth_name
	root.position = Vector3(pos.x, pos.y, pos.z)
	add_child(root)

	var trim_mat := StandardMaterial3D.new()
	trim_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	trim_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	trim_mat.albedo_color = Color(accent_color.r, accent_color.g, accent_color.b, 0.72)

	var hx := size_xz.x * 0.5
	var hz := size_xz.y * 0.5
	for spec in [
		[Vector3(0.0, 0.015, -hz), Vector3(size_xz.x + 0.06, 0.016, 0.055)],
		[Vector3(0.0, 0.015, hz), Vector3(size_xz.x + 0.06, 0.016, 0.055)],
		[Vector3(-hx, 0.015, 0.0), Vector3(0.055, 0.016, size_xz.y + 0.06)],
		[Vector3(hx, 0.015, 0.0), Vector3(0.055, 0.016, size_xz.y + 0.06)]
	]:
		var t := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = spec[1]
		t.mesh = tm
		t.material_override = trim_mat
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		t.position = spec[0]
		root.add_child(t)
	return root

func spawn_entrance_arch(arch_name: String, pos: Vector3, width: float, height: float, accent_color: Color, secondary_color: Color = Color(1.0, 0.82, 0.3)) -> Node3D:
	var root := Node3D.new()
	root.name = arch_name
	root.position = pos
	add_child(root)

	var hw := width * 0.5
	var pillar_col := Color(0.11, 0.17, 0.27)
	var trim_col := Color(0.08, 0.13, 0.22)
	for sx in [-hw, hw]:
		var p := spawn_prop_box(arch_name + "_Pillar", pos + Vector3(sx, 0.0, 0.0), Vector3(0.28, height, 0.28), pillar_col)
		if p.material_override is StandardMaterial3D:
			(p.material_override as StandardMaterial3D).emission_enabled = false
		var inlay := spawn_prop_box(arch_name + "_Inlay", pos + Vector3(sx, 0.15, 0.15), Vector3(0.08, height - 0.3, 0.04), accent_color)
		if inlay.material_override is StandardMaterial3D:
			(inlay.material_override as StandardMaterial3D).emission_energy_multiplier = 1.6

	var lintel := spawn_prop_box(arch_name + "_Lintel", pos + Vector3(0.0, height, 0.0), Vector3(width + 0.5, 0.24, 0.34), trim_col)
	if lintel.material_override is StandardMaterial3D:
		(lintel.material_override as StandardMaterial3D).emission_enabled = false
	var bar := spawn_prop_box(arch_name + "_GoldBar", pos + Vector3(0.0, height + 0.24, 0.0), Vector3(width + 0.3, 0.06, 0.22), secondary_color)
	if bar.material_override is StandardMaterial3D:
		(bar.material_override as StandardMaterial3D).emission_energy_multiplier = 1.6
	return root

func spawn_plaza_border(bounds: Vector2, accent_color: Color, east_gap_z: Vector2 = Vector2.ZERO, west_gap_z: Vector2 = Vector2.ZERO, bright_style: bool = true) -> void:
	var tiles_x := maxf(2.0, roundf(bounds.x * 2.0 + 1.0))
	var tiles_z := maxf(2.0, roundf(bounds.y * 2.0 + 1.0))
	var slab_col := NetPalette.COBALT_DARK if bright_style else Color(0.06, 0.08, 0.14)
	var slab := spawn_prop_box("IslandBaseSlab", Vector3(0.0, -0.71, 0.0), Vector3(tiles_x + 0.35, 0.7, tiles_z + 0.35), slab_col)
	slab.material_override = create_pixel_trim_material(slab_col, slab_col.lightened(0.22), accent_color, 0.12 if bright_style else 0.28, 32.0)

	var hx := tiles_x * 0.5 + 0.14
	var hz := tiles_z * 0.5 + 0.14
	var curb_col := NetPalette.IVORY_MID if bright_style else Color(0.11, 0.14, 0.22)
	var rail_col := accent_color

	var curb_mat := create_pixel_trim_material(curb_col, curb_col.lightened(0.14), rail_col, 0.08 if bright_style else 0.22, 40.0)
	var cn := spawn_prop_box("CurbNorth", Vector3(0.0, 0.0, -hz), Vector3(tiles_x + 0.5, 0.16, 0.24), curb_col)
	var cs := spawn_prop_box("CurbSouth", Vector3(0.0, 0.0, hz), Vector3(tiles_x + 0.5, 0.16, 0.24), curb_col)
	cn.material_override = curb_mat
	cs.material_override = curb_mat
	var rn := spawn_prop_box("RailNorth", Vector3(0.0, 0.16, -hz), Vector3(tiles_x + 0.5, 0.05, 0.08), curb_col.darkened(0.24))
	var rs := spawn_prop_box("RailSouth", Vector3(0.0, 0.16, hz), Vector3(tiles_x + 0.5, 0.05, 0.08), curb_col.darkened(0.24))
	for r in [rn, rs]:
		if r.material_override is StandardMaterial3D:
			var rmat := r.material_override as StandardMaterial3D
			rmat.emission_enabled = false
			rmat.roughness = 0.84
			rmat.metallic = 0.14

	var z_min := -hz - 0.25
	var z_max := hz + 0.25
	if west_gap_z != Vector2.ZERO:
		_spawn_curb_rail_segment("WestN", -hx, z_min, west_gap_z.x, curb_col, rail_col)
		_spawn_curb_rail_segment("WestS", -hx, west_gap_z.y, z_max, curb_col, rail_col)
	else:
		_spawn_curb_rail_segment("West", -hx, z_min, z_max, curb_col, rail_col)

	if east_gap_z != Vector2.ZERO:
		_spawn_curb_rail_segment("EastN", hx, z_min, east_gap_z.x, curb_col, rail_col)
		_spawn_curb_rail_segment("EastS", hx, east_gap_z.y, z_max, curb_col, rail_col)
	else:
		_spawn_curb_rail_segment("East", hx, z_min, z_max, curb_col, rail_col)

	for corner in [Vector3(-hx, 0.0, -hz), Vector3(hx, 0.0, -hz), Vector3(-hx, 0.0, hz), Vector3(hx, 0.0, hz)]:
		var cb := spawn_prop_box("CornerBollardBase", corner, Vector3(0.32, 0.24, 0.32), curb_col)
		if cb.material_override is StandardMaterial3D:
			(cb.material_override as StandardMaterial3D).emission_enabled = false
		var cap := spawn_prop_box("CornerBollardCap", corner + Vector3(0.0, 0.24, 0.0), Vector3(0.22, 0.08, 0.22), rail_col)
		if cap.material_override is StandardMaterial3D:
			(cap.material_override as StandardMaterial3D).emission_energy_multiplier = 2.0

func get_player_node() -> Node3D:
	if _net_tab and _net_tab.get("agent_sprite") is Node3D:
		return _net_tab.get("agent_sprite") as Node3D
	return null

func spawn_speed_lane(lane_name: String, from_xz: Vector2, to_xz: Vector2, width: float, color: Color, boost_mult: float = 1.5) -> MeshInstance3D:
	var mi := spawn_walkway_strip(lane_name, from_xz, to_xz, width, color)
	if mi and mi.material_override is ShaderMaterial:
		var smat := mi.material_override as ShaderMaterial
		smat.set_shader_parameter("scroll_speed", 2.6)
		smat.set_shader_parameter("opacity", 0.92)
	var p := get_player_node()
	if p and p.has_method("add_speed_zone"):
		var min_x := minf(from_xz.x, to_xz.x) - width * 0.5
		var max_x := maxf(from_xz.x, to_xz.x) + width * 0.5
		var min_z := minf(from_xz.y, to_xz.y) - width * 0.5
		var max_z := maxf(from_xz.y, to_xz.y) + width * 0.5
		p.add_speed_zone(Rect2(min_x, min_z, max_x - min_x, max_z - min_z), boost_mult)
	return mi

func spawn_local_warp_pad(warp_id: String, title: String, action_text: String, pos: Vector3, target_pos: Vector3, color: Color) -> NetInteractable:
	var item := spawn_interactable("warp:" + warp_id, title, action_text, pos, color, null, 1.1, 0.0, 0.0)
	item.set_meta("warp_target", target_pos)
	var ped := item.get_node_or_null("Pedestal") as MeshInstance3D
	if ped:
		ped.visible = false

	var ripple := MeshInstance3D.new()
	ripple.name = "WarpRipple"
	var quad := QuadMesh.new()
	quad.size = Vector2(1.6, 1.6)
	ripple.mesh = quad
	ripple.rotation_degrees.x = -90.0
	var rmat := ShaderMaterial.new()
	rmat.shader = RING_FX_SHADER
	rmat.set_shader_parameter("accent_color", color)
	rmat.set_shader_parameter("mode", 1)
	rmat.set_shader_parameter("intensity", 0.72)
	rmat.set_shader_parameter("speed", 1.8)
	ripple.material_override = rmat
	ripple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ripple.position = Vector3(0.0, 0.022, 0.0)
	item.add_child(ripple)

	var ring := MeshInstance3D.new()
	ring.name = "WarpRing"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.44
	torus.outer_radius = 0.54
	ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color.r, color.g, color.b, 0.85)
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = Vector3(0.0, 0.14, 0.0)
	item.add_child(ring)
	_animated_fx.append({"node": ring, "rot_speed": Vector3(0.0, 1.8, 0.0)})
	return item

func spawn_holo_ticker(ticker_name: String, pos: Vector3, headlines: Array[String], color: Color) -> Node3D:
	var root := Node3D.new()
	root.name = ticker_name
	root.position = pos
	add_child(root)

	var frame := Node3D.new()
	frame.rotation_degrees.y = 45.0
	root.add_child(frame)

	var max_chars := 18
	for hl in headlines:
		max_chars = maxi(max_chars, str(hl).length())
	var frame_w := clampf(float(max_chars) * 0.095 + 0.55, 2.4, 4.4)

	var back := MeshInstance3D.new()
	var bmesh := BoxMesh.new()
	bmesh.size = Vector3(frame_w, 0.36, 0.04)
	back.mesh = bmesh
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.albedo_color = Color(0.03, 0.08, 0.16, 0.90)
	back.material_override = bmat
	back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	frame.add_child(back)

	var trim_mat := StandardMaterial3D.new()
	trim_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	trim_mat.albedo_color = color
	for ty in [-0.18, 0.18]:
		var bar := MeshInstance3D.new()
		var smesh := BoxMesh.new()
		smesh.size = Vector3(frame_w + 0.04, 0.03, 0.05)
		bar.mesh = smesh
		bar.material_override = trim_mat
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bar.position.y = ty
		frame.add_child(bar)

	var lbl := Label3D.new()
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.render_priority = 4
	lbl.font_size = 28
	lbl.outline_size = 7
	lbl.pixel_size = 0.0044
	lbl.modulate = color.lerp(Color.WHITE, 0.65)
	lbl.text = headlines[0] if not headlines.is_empty() else ""
	lbl.position = Vector3(0.08, 0.0, 0.08)
	root.add_child(lbl)

	if headlines.size() > 1:
		_animated_tickers.append({
			"label": lbl,
			"headlines": headlines,
			"idx": 0,
			"timer": 3.8
		})
	return root

func spawn_status_sign(sign_name: String, pos: Vector3, text: String, color: Color) -> Label3D:
	var lbl := Label3D.new()
	lbl.name = sign_name
	lbl.text = text
	lbl.modulate = color
	lbl.position = pos
	lbl.visible = false
	lbl.set_meta("is_status_sign", true)
	add_child(lbl)
	var tw := lbl.create_tween().set_loops()
	tw.tween_property(lbl, "position:y", pos.y + 0.08, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(lbl, "position:y", pos.y - 0.04, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return lbl

func spawn_collect_burst(pos: Vector3, color: Color, popup_text: String = "") -> void:
	var p := get_player_node()
	if p and p.has_method("pulse_camera"):
		p.pulse_camera(0.42)

	var parts := CPUParticles3D.new()
	parts.position = pos + Vector3(0.0, 0.35, 0.0)
	parts.one_shot = true
	parts.amount = 14
	parts.lifetime = 0.65
	parts.explosiveness = 0.92
	parts.direction = Vector3(0.0, 1.0, 0.0)
	parts.spread = 65.0
	parts.gravity = Vector3(0.0, -4.5, 0.0)
	parts.initial_velocity_min = 1.6
	parts.initial_velocity_max = 3.2
	var quad := QuadMesh.new()
	quad.size = Vector2(0.11, 0.11)
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pmat.albedo_color = color
	quad.material = pmat
	parts.mesh = quad
	add_child(parts)
	parts.emitting = true
	var p_tw := parts.create_tween()
	p_tw.tween_interval(0.85)
	p_tw.tween_callback(parts.queue_free)

	var wave := MeshInstance3D.new()
	var wquad := QuadMesh.new()
	wquad.size = Vector2(1.6, 1.6)
	wave.mesh = wquad
	wave.rotation_degrees.x = -90.0
	var wmat := ShaderMaterial.new()
	wmat.shader = RING_FX_SHADER
	wmat.set_shader_parameter("accent_color", color)
	wmat.set_shader_parameter("mode", 1)
	wmat.set_shader_parameter("intensity", 0.9)
	wave.material_override = wmat
	wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wave.position = pos + Vector3(0.0, 0.04, 0.0)
	wave.scale = Vector3.ONE * 0.25
	add_child(wave)
	var w_tw := wave.create_tween().set_parallel(true)
	w_tw.tween_property(wave, "scale", Vector3.ONE * 2.2, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	w_tw.tween_property(wmat, "shader_parameter/intensity", 0.0, 0.42)
	w_tw.chain().tween_callback(wave.queue_free)

	if popup_text != "":
		var pop := Label3D.new()
		pop.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		pop.no_depth_test = true
		pop.font_size = 30
		pop.outline_size = 7
		pop.modulate = color.lerp(Color.WHITE, 0.45)
		pop.text = popup_text
		pop.position = pos + Vector3(0.0, 1.05, 0.0)
		add_child(pop)
		var l_tw := pop.create_tween().set_parallel(true)
		l_tw.tween_property(pop, "position:y", pos.y + 2.1, 1.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		l_tw.tween_property(pop, "modulate:a", 0.0, 1.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		l_tw.chain().tween_callback(pop.queue_free)

func spawn_npc(
	npc_name: String,
	tex: Texture2D,
	target_height: float,
	waypoints: Array[Vector3],
	chatter_lines: Array[String],
	accent_color: Color,
	move_speed: float = 1.35,
	is_hover_drone: bool = false,
	walk_tex: Texture2D = null,
	tint: Color = Color.WHITE,
	idle_style: String = "stand"
) -> NetNpcWanderer:
	var npc := NetNpcWanderer.new()
	add_child(npc)
	npc.setup(npc_name, tex, target_height, waypoints, chatter_lines, accent_color, move_speed, is_hover_drone, get_player_node(), walk_tex, tint, idle_style)
	return npc

func spawn_quest_npc(
	npc_id: String,
	display_name: String,
	tex: Texture2D,
	target_height: float,
	waypoints: Array[Vector3],
	chatter_lines: Array[String],
	accent_color: Color,
	move_speed: float = 1.35,
	walk_tex: Texture2D = null,
	tint: Color = Color.WHITE
) -> NetNpcWanderer:
	var npc := spawn_npc("Npc_" + npc_id, tex, target_height, waypoints, chatter_lines, accent_color, move_speed, false, walk_tex, tint)
	var marker := NetQuestMarker.new()
	marker.name = "QuestMarker"
	npc.add_child(marker)
	marker.setup(npc_id, target_height + 0.42)

	var trigger := INTERACTABLE_SCENE.instantiate() as NetInteractable
	trigger.name = "npc_" + npc_id
	npc.add_child(trigger)
	trigger.setup("npc:" + npc_id, display_name, "TALK", accent_color, null, target_height)
	var ped := trigger.get_node_or_null("Pedestal") as MeshInstance3D
	if ped:
		ped.visible = false
	var lbl := trigger.get_node_or_null("Label3D") as Label3D
	if lbl:
		lbl.visible = false
	trigger.interacted.connect(on_interact)
	return npc

func spawn_floor_portal(
	portal_id: String,
	title: String,
	action_text: String,
	pos: Vector3,
	target_node_id: String,
	target_spawn: Vector3,
	color: Color,
	_kind: String = "lift"
) -> NetInteractable:
	var item := spawn_interactable("portal:" + portal_id, title, action_text, pos, color, null, 1.2, 0.0, 0.0)
	item.set_meta("target_node_id", target_node_id)
	item.set_meta("target_spawn", target_spawn)
	var ped := item.get_node_or_null("Pedestal") as MeshInstance3D
	if ped:
		ped.visible = false
	var pad := MeshInstance3D.new()
	pad.name = "PortalPad"
	var pbox := BoxMesh.new()
	pbox.size = Vector3(1.32, 0.045, 1.32)
	pad.mesh = pbox
	pad.material_override = create_pixel_trim_material(NetPalette.SLATE_DARK, NetPalette.SLATE_LIGHT, color, 0.18, 36.0)
	pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pad.position = Vector3(0.0, 0.022, 0.0)
	item.add_child(pad)

	var stud_mat := StandardMaterial3D.new()
	stud_mat.albedo_color = color.darkened(0.22)
	stud_mat.emission_enabled = true
	stud_mat.emission = color
	stud_mat.emission_energy_multiplier = 0.42
	for sc in [Vector2(-0.54, -0.54), Vector2(0.54, -0.54), Vector2(-0.54, 0.54), Vector2(0.54, 0.54)]:
		var stud := MeshInstance3D.new()
		var sbox := BoxMesh.new()
		sbox.size = Vector3(0.11, 0.06, 0.11)
		stud.mesh = sbox
		stud.material_override = stud_mat
		stud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stud.position = Vector3(sc.x, 0.03, sc.y)
		item.add_child(stud)

	var pool := MeshInstance3D.new()
	pool.name = "PortalGlowPool"
	var pquad := QuadMesh.new()
	pquad.size = Vector2(1.75, 1.75)
	pool.mesh = pquad
	pool.rotation_degrees.x = -90.0
	var pmat := ShaderMaterial.new()
	pmat.shader = RING_FX_SHADER
	pmat.set_shader_parameter("accent_color", color)
	pmat.set_shader_parameter("mode", 0)
	pmat.set_shader_parameter("intensity", 0.22)
	pmat.set_shader_parameter("speed", 1.0)
	pool.material_override = pmat
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool.position = Vector3(0.0, 0.048, 0.0)
	item.add_child(pool)
	return item

func spawn_quest_collectibles(pos_map: Dictionary = {}) -> void:
	var items := QuestManager.get_active_collectibles(_node_id)
	for entry in items:
		var tgt := str(entry.get("obj_target", ""))
		if not pos_map.has(tgt):
			continue
		var spots = pos_map[tgt]
		if not (spots is Array):
			continue
		var rem := int(entry.get("remaining", 1))
		for i in range(mini(rem, (spots as Array).size())):
			var s: Dictionary = spots[i]
			var qid := str(entry.get("quest_id", ""))
			var iid := "qitem:%s_%s_%d" % [qid, tgt, i]
			if get_node_or_null(iid) != null:
				continue
			var tex_v: Texture2D = s.get("tex", null)
			var fx_kind: String = str(s.get("fx_kind", ""))
			var col_v: Color = s.get("color", Color(1.0, 0.85, 0.25))
			var item := spawn_interactable(
				iid,
				str(s.get("title", "QUEST ITEM")),
				str(s.get("action", "INSPECT")),
				s.get("pos", Vector3.ZERO),
				col_v,
				tex_v,
				float(s.get("height", 0.78)),
				0.0,
				0.36 if tex_v != null else 0.0
			)
			if tex_v == null and fx_kind != "":
				var ped := item.get_node_or_null("Pedestal") as MeshInstance3D
				if ped:
					ped.visible = false
				if fx_kind == "spark":
					var sparks := CPUParticles3D.new()
					sparks.position = Vector3(0.0, 0.68, 0.0)
					sparks.amount = 10
					sparks.lifetime = 0.55
					sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
					sparks.emission_sphere_radius = 0.16
					sparks.direction = Vector3(0.0, 1.0, 0.0)
					sparks.spread = 80.0
					sparks.gravity = Vector3(0.0, -3.5, 0.0)
					sparks.initial_velocity_min = 0.8
					sparks.initial_velocity_max = 1.8
					var qm := QuadMesh.new()
					qm.size = Vector2(0.09, 0.09)
					var sm := StandardMaterial3D.new()
					sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
					sm.albedo_color = col_v
					qm.material = sm
					sparks.mesh = qm
					item.add_child(sparks)
				elif fx_kind == "vantage":
					var vquad := MeshInstance3D.new()
					var qm2 := QuadMesh.new()
					qm2.size = Vector2(1.18, 1.18)
					vquad.mesh = qm2
					vquad.rotation_degrees.x = -90.0
					vquad.position = Vector3(0.0, 0.032, 0.0)
					var vmat := ShaderMaterial.new()
					vmat.shader = RING_FX_SHADER
					vmat.set_shader_parameter("accent_color", col_v)
					vmat.set_shader_parameter("mode", 1)
					vmat.set_shader_parameter("intensity", 0.55)
					vmat.set_shader_parameter("speed", 1.2)
					vquad.material_override = vmat
					vquad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					item.add_child(vquad)
			item.set_meta("quest_id", qid)
			item.set_meta("obj_type", str(entry.get("obj_type", "collect")))
			item.set_meta("obj_target", tgt)
			if s.has("spot_key"):
				item.set_meta("spot_key", str(s["spot_key"]))
			if s.has("battle_config"):
				item.set_meta("battle_config", s["battle_config"])

func spawn_raised_terrace(terrace_name: String, center: Vector3, size_xz: Vector2, height: float, color: Color) -> MeshInstance3D:
	var mi := spawn_prop_box(terrace_name, center, Vector3(size_xz.x, height, size_xz.y), color)
	register_obstacle(Vector2(center.x, center.z), minf(size_xz.x, size_xz.y) * 0.48)
	return mi

func spawn_walkable_platform(
	plat_name: String,
	center_xz: Vector2,
	size_xz: Vector2,
	y_top: float,
	color: Color,
	floor_label: String,
	accent_color: Color = Color(0.15, 0.69, 0.72),
	open_side: String = "",
	gap_z: Vector2 = Vector2.ZERO,
	custom_floor_tex: Texture2D = null,
	curb_col: Color = Color("#5E5768")
) -> MeshInstance3D:
	var slab_h := 0.38
	var slab_base := curb_col.darkened(0.35)
	var mi := spawn_prop_box(plat_name, Vector3(center_xz.x, y_top - slab_h, center_xz.y), Vector3(size_xz.x, slab_h, size_xz.y), slab_base)
	mi.material_override = create_pixel_trim_material(slab_base, curb_col, accent_color, 0.10, 36.0)

	var top_plane := MeshInstance3D.new()
	top_plane.name = plat_name + "_Floor"
	var plane := PlaneMesh.new()
	plane.size = size_xz
	top_plane.mesh = plane
	var fmat := ShaderMaterial.new()
	fmat.shader = FLOOR_SHADER
	fmat.set_shader_parameter("floor_tex", custom_floor_tex if custom_floor_tex != null else NET20_DEFAULT_FLOOR_TEX)
	fmat.set_shader_parameter("use_floor_tex", true)
	fmat.set_shader_parameter("tint_color", color)
	fmat.set_shader_parameter("accent_color", accent_color)
	fmat.set_shader_parameter("tile_scale", 1.0)
	fmat.set_shader_parameter("trace_glow_strength", 0.0)
	fmat.set_shader_parameter("foot_glow_strength", 0.20)
	top_plane.material_override = fmat
	top_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_plane.position = Vector3(center_xz.x, y_top + 0.004, center_xz.y)
	add_child(top_plane)

	var p := get_player_node()
	if p and p.has_method("register_floor_shader_material"):
		p.register_floor_shader_material(fmat)

	var hx := size_xz.x * 0.5
	var hz := size_xz.y * 0.5
	var cmat := create_pixel_trim_material(curb_col, curb_col.lightened(0.15), accent_color, 0.08, 40.0)
	for sz_pair in [[center_xz.y - hz, "N"], [center_xz.y + hz, "S"]]:
		var cb := spawn_prop_box(plat_name + "_Curb" + sz_pair[1], Vector3(center_xz.x, y_top, float(sz_pair[0])), Vector3(size_xz.x + 0.12, 0.14, 0.18), curb_col)
		cb.material_override = cmat
		var rl := spawn_prop_box(plat_name + "_Trim" + sz_pair[1], Vector3(center_xz.x, y_top + 0.14, float(sz_pair[0])), Vector3(size_xz.x + 0.12, 0.04, 0.07), curb_col.darkened(0.24))
		if rl.material_override is StandardMaterial3D:
			var rmat := rl.material_override as StandardMaterial3D
			rmat.emission_enabled = false
			rmat.roughness = 0.84
			rmat.metallic = 0.14

	var z0 := center_xz.y - hz
	var z1 := center_xz.y + hz
	if open_side == "west" and gap_z != Vector2.ZERO:
		_spawn_curb_rail_segment(plat_name + "_WN", center_xz.x - hx, z0, gap_z.x, curb_col, accent_color, y_top)
		_spawn_curb_rail_segment(plat_name + "_WS", center_xz.x - hx, gap_z.y, z1, curb_col, accent_color, y_top)
	else:
		_spawn_curb_rail_segment(plat_name + "_W", center_xz.x - hx, z0, z1, curb_col, accent_color, y_top)

	if open_side == "east" and gap_z != Vector2.ZERO:
		_spawn_curb_rail_segment(plat_name + "_EN", center_xz.x + hx, z0, gap_z.x, curb_col, accent_color, y_top)
		_spawn_curb_rail_segment(plat_name + "_ES", center_xz.x + hx, gap_z.y, z1, curb_col, accent_color, y_top)
	else:
		_spawn_curb_rail_segment(plat_name + "_E", center_xz.x + hx, z0, z1, curb_col, accent_color, y_top)

	if p and p.has_method("add_height_region"):
		var rect := Rect2(center_xz.x - size_xz.x * 0.5, center_xz.y - size_xz.y * 0.5, size_xz.x, size_xz.y)
		p.add_height_region(rect, y_top, y_top, "flat", floor_label)
	return mi

func spawn_walkable_stairs(stairs_name: String, rect: Rect2, y_start: float, y_end: float, axis: String, steps: int, color: Color, step_col: Color = Color("#4A4454"), include_side_curbs: bool = true) -> void:
	var n := maxi(2, steps)
	var rise_per_step := absf(y_end - y_start) / float(n)
	var riser_h := maxf(0.22, rise_per_step + 0.14)
	var smat := create_pixel_trim_material(step_col, step_col.lightened(0.16), color, 0.04, 40.0)
	for i in range(n):
		var t := (float(i) + 0.5) / float(n)
		var sy := lerpf(y_start, y_end, t)
		var sx := rect.position.x + rect.size.x * 0.5
		var sz := rect.position.y + rect.size.y * 0.5
		var sw := rect.size.x
		var sd := rect.size.y
		if axis == "x":
			sw = rect.size.x / float(n) + 0.04
			sx = rect.position.x + (rect.size.x / float(n)) * (float(i) + 0.5)
		else:
			sd = rect.size.y / float(n) + 0.04
			sz = rect.position.y + (rect.size.y / float(n)) * (float(i) + 0.5)
		var riser := spawn_prop_box("%s_Step%d" % [stairs_name, i], Vector3(sx, sy - riser_h, sz), Vector3(sw, riser_h, sd), step_col)
		riser.material_override = smat
		var nw := 0.05 if axis == "x" else sw
		var nd := sd if axis == "x" else 0.05
		var nosing := spawn_prop_box("%s_Nose%d" % [stairs_name, i], Vector3(sx, sy, sz), Vector3(nw, 0.025, nd), step_col.lightened(0.18))
		if nosing.material_override is StandardMaterial3D:
			var nmat := nosing.material_override as StandardMaterial3D
			nmat.emission_enabled = false
			nmat.roughness = 0.86
		# Low flush side curb stringers only where stairs don't sit sunken inside a flat deck
		if include_side_curbs:
			if axis == "x":
				for side_z in [rect.position.y - 0.06, rect.end.y + 0.06]:
					var curb := spawn_prop_box("%s_Curb%d" % [stairs_name, i], Vector3(sx, sy - riser_h, side_z), Vector3(sw, riser_h + 0.03, 0.12), step_col.darkened(0.18))
					curb.material_override = smat
			else:
				for side_x in [rect.position.x - 0.06, rect.end.x + 0.06]:
					var curb := spawn_prop_box("%s_Curb%d" % [stairs_name, i], Vector3(side_x, sy - riser_h, sz), Vector3(0.12, riser_h + 0.03, sd), step_col.darkened(0.18))
					curb.material_override = smat
	var p := get_player_node()
	if p and p.has_method("add_height_region"):
		p.add_height_region(rect, y_start, y_end, axis, "")

func spawn_mystery_data(id: String, title: String, pos: Vector3, tex: Texture2D, color: Color) -> NetInteractable:
	var item := spawn_interactable(id, title, "COLLECT DATA", pos, color, tex, 0.52, 0.0, 0.28)
	var sp := item.get_node_or_null("Sprite3D") as Sprite3D
	if sp:
		var base_y := sp.position.y
		var tw := item.create_tween().set_loops()
		tw.tween_property(sp, "position:y", base_y + 0.14, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(sp, "position:y", base_y - 0.04, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return item

func _process(delta: float) -> void:
	if Global.battery_saver:
		return
	for r in _abyss_ribbons:
		var node: MeshInstance3D = r["node"]
		if not is_instance_valid(node):
			continue
		var spd: float = r["speed"]
		if bool(r["along_x"]):
			node.position.x += spd * delta
			if node.position.x > 16.0:
				node.position.x = -16.0
		else:
			node.position.z += spd * delta
			if node.position.z > 16.0:
				node.position.z = -16.0
	for fx in _animated_fx:
		var n: Node3D = fx.get("node")
		if not is_instance_valid(n):
			continue
		var rot_spd: Vector3 = fx.get("rot_speed", Vector3.ZERO)
		n.rotation += rot_spd * delta
	for tk in _animated_tickers:
		var lbl: Label3D = tk.get("label")
		if not is_instance_valid(lbl):
			continue
		var hl: Array = tk.get("headlines", [])
		if hl.size() <= 1:
			continue
		var t: float = float(tk.get("timer", 3.8)) - delta
		if t <= 0.0:
			var idx := (int(tk.get("idx", 0)) + 1) % hl.size()
			tk["idx"] = idx
			tk["timer"] = 3.8
			lbl.text = str(hl[idx])
		else:
			tk["timer"] = t

func spawn_core_fountain_fx(pos: Vector3, color: Color) -> void:
	var ripple := MeshInstance3D.new()
	ripple.name = "CoreRipple"
	var quad := QuadMesh.new()
	quad.size = Vector2(3.6, 3.6)
	ripple.mesh = quad
	ripple.rotation_degrees.x = -90.0
	var rmat := ShaderMaterial.new()
	rmat.shader = RING_FX_SHADER
	rmat.set_shader_parameter("accent_color", color)
	rmat.set_shader_parameter("mode", 1)
	rmat.set_shader_parameter("intensity", 0.65)
	rmat.set_shader_parameter("speed", 1.2)
	ripple.material_override = rmat
	ripple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ripple.position = pos + Vector3(0.0, 0.022, 0.0)
	add_child(ripple)

	for i in 2:
		var ring := MeshInstance3D.new()
		ring.name = "CoreOrbitRing_%d" % i
		var torus := TorusMesh.new()
		torus.inner_radius = 0.74 + float(i) * 0.24
		torus.outer_radius = 0.78 + float(i) * 0.24
		ring.mesh = torus
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		mat.albedo_color = Color(color.r, color.g, color.b, 0.42)
		ring.material_override = mat
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.position = pos + Vector3(0.0, 1.15 + float(i) * 0.18, 0.0)
		ring.rotation_degrees = Vector3(16.0 if i == 0 else -18.0, 0.0, 12.0 if i == 0 else -14.0)
		add_child(ring)
		_animated_fx.append({
			"node": ring,
			"rot_speed": Vector3(0.0, 1.35 if i == 0 else -1.05, 0.0)
		})

func spawn_gate_portal_fx(pos: Vector3, color: Color, locked: bool = false) -> MeshInstance3D:
	var veil := MeshInstance3D.new()
	veil.name = "GateEnergyVeil"
	var quad := QuadMesh.new()
	quad.size = Vector2(1.02, 1.65)
	veil.mesh = quad
	veil.rotation_degrees.y = 0.0
	var mat := ShaderMaterial.new()
	mat.shader = RING_FX_SHADER
	mat.set_shader_parameter("accent_color", color)
	mat.set_shader_parameter("mode", 2)
	mat.set_shader_parameter("intensity", 0.65)
	mat.set_shader_parameter("speed", 2.6 if locked else 1.2)
	veil.material_override = mat
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	veil.position = pos + Vector3(0.0, 1.05, 0.05)
	add_child(veil)
	return veil

func spawn_cyberspace_abyss(accent_color: Color = Color(0.15, 0.82, 1.0), style_preset: String = "net_2_0") -> void:
	NetAbyssBuilder.build_cyberspace_abyss(self, _node_id, accent_color, style_preset, _abyss_ribbons, _animated_fx)

func spawn_ambient_motes(mote_name: String, pos: Vector3, color: Color, amount: int = 12, radius: float = 0.75) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = mote_name
	p.position = pos
	p.amount = amount
	p.lifetime = 2.6
	p.preprocess = 1.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 18.0
	p.gravity = Vector3(0.0, 0.35, 0.0)
	p.initial_velocity_min = 0.25
	p.initial_velocity_max = 0.65
	var quad := QuadMesh.new()
	quad.size = Vector2(0.05, 0.05)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color.r, color.g, color.b, 0.62)
	quad.material = mat
	p.mesh = quad
	add_child(p)
	return p

func spawn_prop_box(prop_name: String, pos: Vector3, box_size: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = prop_name
	var mesh := BoxMesh.new()
	mesh.size = box_size
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color * 0.35
	mi.material_override = mat
	mi.position = pos + Vector3(0.0, box_size.y * 0.5, 0.0)
	add_child(mi)
	return mi
