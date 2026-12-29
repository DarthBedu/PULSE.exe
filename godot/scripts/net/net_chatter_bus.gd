extends RefCounted
class_name NetChatterBus

## Global single-active chatter coordinator & framed 3D speech-plate builder
## so world NPC speech bubbles never overlap each other.

static var _active_chatter_owner: Node = null

static func request_chatter_slot(owner: Node, is_proximity: bool = false) -> bool:
	if _active_chatter_owner != null and not is_instance_valid(_active_chatter_owner):
		_active_chatter_owner = null
	if _active_chatter_owner == owner:
		return true
	if _active_chatter_owner != null:
		if not is_proximity:
			return false
		if _active_chatter_owner.has_method("hide_chatter"):
			_active_chatter_owner.hide_chatter()
	_active_chatter_owner = owner
	return true

static func release_chatter_slot(owner: Node) -> void:
	if _active_chatter_owner == owner:
		_active_chatter_owner = null

static func clear_chatter_slot() -> void:
	_active_chatter_owner = null

## Creates a crisp dark-charcoal framed backing plate behind a billboarded Label3D.
## Strictly ordered render_priority (9 border -> 10 fill -> 12 label) prevents text occlusion.
static func create_framed_plate(parent: Node3D, accent_color: Color, border_prio: int = 9, fill_prio: int = 10) -> Node3D:
	var holder := Node3D.new()
	holder.name = "FramedPlate"
	parent.add_child(holder)

	var border_mi := MeshInstance3D.new()
	border_mi.name = "Border"
	var bq := QuadMesh.new()
	bq.size = Vector2(1.2, 0.34)
	border_mi.mesh = bq
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bmat.no_depth_test = true
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	bmat.render_priority = border_prio
	bmat.albedo_color = Color(accent_color.r, accent_color.g, accent_color.b, 0.92)
	border_mi.material_override = bmat
	border_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(border_mi)

	var fill_mi := MeshInstance3D.new()
	fill_mi.name = "Fill"
	var fq := QuadMesh.new()
	fq.size = Vector2(1.14, 0.28)
	fill_mi.mesh = fq
	var fmat := StandardMaterial3D.new()
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fmat.no_depth_test = true
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	fmat.render_priority = fill_prio
	fmat.albedo_color = NetPalette.BUBBLE_BG
	fill_mi.material_override = fmat
	fill_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(fill_mi)
	return holder

static func fit_framed_plate(holder: Node3D, text: String, pixel_size: float, font_size: int, wrap_width_px: float = 0.0) -> void:
	if holder == null or not is_instance_valid(holder):
		return
	var char_px := float(font_size) * 0.56
	var line_h_px := float(font_size) * 1.24
	var raw_lines := text.split("\n")
	var max_line_px := 0.0
	var total_lines := 0
	for rl in raw_lines:
		var lpx := float(rl.length()) * char_px
		if wrap_width_px > 20.0 and lpx > wrap_width_px:
			var wrapped := ceili(lpx / wrap_width_px)
			total_lines += wrapped
			max_line_px = maxf(max_line_px, wrap_width_px)
		else:
			total_lines += 1
			max_line_px = maxf(max_line_px, lpx)
	total_lines = maxi(1, total_lines)
	var w := clampf(max_line_px * pixel_size + 0.24, 0.58, 3.2)
	var h := clampf(float(total_lines) * line_h_px * pixel_size + 0.14, 0.26, 1.45)
	var fill_mi := holder.get_node_or_null("Fill") as MeshInstance3D
	var border_mi := holder.get_node_or_null("Border") as MeshInstance3D
	if fill_mi and fill_mi.mesh is QuadMesh:
		(fill_mi.mesh as QuadMesh).size = Vector2(w, h)
	if border_mi and border_mi.mesh is QuadMesh:
		(border_mi.mesh as QuadMesh).size = Vector2(w + 0.055, h + 0.055)
