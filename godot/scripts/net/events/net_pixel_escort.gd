extends Node3D
class_name NetPixelEscort

## One-time companion follower for Nori's "Pixel Ran Away" quest.
## Spawned only while Pixel is rescued (progress[0] >= 1) and quest is active/ready.

const PIXEL_PET_TEX: Texture2D = preload("res://assets/sprites/net/pixel_pet.png")
const PIXEL_HEIGHT: float = 0.72

var _player_node: Node3D = null
var _sprite: Sprite3D = null
var _base_y: float = 0.42
var _t: float = 0.0

func setup(player_node: Node3D) -> void:
	name = "NetPixelEscort"
	_player_node = player_node
	if _player_node and is_instance_valid(_player_node):
		position = _player_node.position + Vector3(0.9, 0.0, 0.9)

	_sprite = Sprite3D.new()
	_sprite.name = "Sprite3D"
	_sprite.texture = PIXEL_PET_TEX
	_sprite.centered = true
	_sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_sprite.rotation_degrees = Vector3(0.0, 45.0, 0.0)
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_sprite.shaded = true
	_sprite.double_sided = true
	var h := maxf(1.0, float(PIXEL_PET_TEX.get_height()))
	var px := PIXEL_HEIGHT / h
	_sprite.pixel_size = px
	_sprite.scale = Vector3(1.0, NetZoneBase.ISO_PITCH_SCALE, 1.0)
	_base_y = 0.14 + (PIXEL_HEIGHT * 0.5) * NetZoneBase.ISO_PITCH_SCALE
	_sprite.position = Vector3(0.0, _base_y, 0.0)
	add_child(_sprite)

	var glow := OmniLight3D.new()
	glow.light_color = Color(0.32, 0.96, 1.0)
	glow.light_energy = 0.75
	glow.omni_range = 2.4
	glow.position = Vector3(0.0, _base_y, 0.0)
	add_child(glow)

	var shadow := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.55, 0.55)
	shadow.mesh = quad
	shadow.rotation_degrees.x = -90.0
	shadow.material_override = NetZoneBase.get_soft_shadow_material(0.42)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.position = Vector3(0.0, 0.026, 0.0)
	add_child(shadow)

	var lbl_root := Node3D.new()
	lbl_root.name = "PixelTagRoot"
	lbl_root.position = Vector3(0.0, _base_y + 0.62, 0.0)
	add_child(lbl_root)
	var plate := NetChatterBus.create_framed_plate(lbl_root, NetPalette.TEAL_LIGHT, 9, 10)
	NetChatterBus.fit_framed_plate(plate, "PIXEL ✦", 0.0058, 32)
	var lbl := Label3D.new()
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.render_priority = 12
	lbl.font_size = 32
	lbl.outline_size = 6
	lbl.outline_modulate = NetPalette.OUTLINE
	lbl.pixel_size = 0.0058
	lbl.text = "PIXEL ✦"
	lbl.modulate = Color(0.5, 0.98, 1.0)
	lbl_root.add_child(lbl)

	if not QuestManager.quest_completed.is_connected(_on_quest_completed):
		QuestManager.quest_completed.connect(_on_quest_completed)

func _on_quest_completed(qid: String) -> void:
	if qid == "pixel_ran_away" and is_instance_valid(self):
		queue_free()

func _process(delta: float) -> void:
	_t += delta
	if _sprite:
		_sprite.position.y = _base_y + absf(sin(_t * 5.2)) * 0.14
	if _player_node == null or not is_instance_valid(_player_node):
		return
	var to_p := Vector2(_player_node.position.x - position.x, _player_node.position.z - position.z)
	var dist := to_p.length()
	if dist > 1.15:
		var dir := to_p / dist
		var spd := 3.8 * delta
		var next_xz := Vector2(position.x + dir.x * spd, position.z + dir.y * spd)
		if _player_node.has_method("resolve_world_point"):
			next_xz = _player_node.resolve_world_point(next_xz, 0.24)
		position.x = next_xz.x
		position.z = next_xz.y
		if _sprite:
			var cam := get_viewport().get_camera_3d()
			if cam:
				var sr := Vector2(cam.global_basis.x.x, cam.global_basis.x.z).normalized()
				var sx := dir.dot(sr)
				if absf(sx) > 0.1:
					_sprite.flip_h = sx < 0.0
	if _player_node.has_method("sample_ground_y"):
		var gy: float = _player_node.sample_ground_y(position.x, position.z)
		position.y = lerpf(position.y, gy, clampf(delta * 10.0, 0.0, 1.0))
