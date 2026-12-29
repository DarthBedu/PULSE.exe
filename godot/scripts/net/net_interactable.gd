extends Area3D
class_name NetInteractable

signal interacted(interact_id: String)

const ISO_PITCH_SCALE: float = 1.1547005 # 1.0 / cos(30 deg) for exact 2:1 ortho-iso
const ISO_SPRITE_SHADER: Shader = preload("res://shaders/net_iso_sprite.gdshader")

@export var interact_id: String = ""
@export var display_name: String = "NPC"
@export var action_label: String = "INTERACT"

@onready var _pedestal: MeshInstance3D = $Pedestal
@onready var _sprite: Sprite3D = $Sprite3D
@onready var _label: Label3D = $Label3D
@onready var _ring: MeshInstance3D = $Ring
@onready var _col_shape: CollisionShape3D = $CollisionShape3D

var _base_color: Color = Color(0.2, 0.9, 1.0)
var _target_height_units: float = 1.3
var _trigger_radius: float = 1.35
var _use_iso_v_mesh: bool = false
var _flip_x: bool = false
var _footprint: Vector2 = Vector2.ZERO
var _iso_mesh_inst: MeshInstance3D = null
var _iso_mat: ShaderMaterial = null
var _label_plate: Node3D = null
var _pulse_t: float = 0.0
var _highlighted: bool = false

func setup(
	id: String,
	title: String,
	action_text: String,
	color: Color,
	tex: Texture2D = null,
	target_height: float = 1.3,
	use_iso_v_mesh: bool = false,
	trigger_radius: float = 1.35,
	flip_x: bool = false,
	footprint: Vector2 = Vector2.ZERO
) -> void:
	interact_id = id
	display_name = title
	action_label = action_text
	_base_color = color
	_target_height_units = target_height
	_use_iso_v_mesh = use_iso_v_mesh
	_trigger_radius = trigger_radius
	_flip_x = flip_x
	_footprint = footprint
	if is_node_ready():
		_apply_visuals(tex)

func _ready() -> void:
	add_to_group("net_interactable")
	monitoring = true
	monitorable = true
	_apply_visuals(null)
	set_highlighted(false)

func _apply_visuals(tex: Texture2D) -> void:
	if _col_shape:
		var sph := SphereShape3D.new()
		sph.radius = _trigger_radius
		_col_shape.shape = sph
		_col_shape.position = Vector3(0.0, 0.55, 0.0)

	if _label:
		_label.text = display_name
		_label.visible = false
		if _label_plate and is_instance_valid(_label_plate):
			_label_plate.queue_free()
			_label_plate = null

	if _pedestal:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(_base_color.r, _base_color.g, _base_color.b, 0.9)
		mat.emission_enabled = true
		mat.emission = _base_color
		mat.emission_energy_multiplier = 0.65
		_pedestal.material_override = mat

	if _ring:
		var rquad := QuadMesh.new()
		rquad.size = Vector2(2.2, 2.2)
		_ring.mesh = rquad
		_ring.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		var rmat := ShaderMaterial.new()
		rmat.shader = NetZoneBase.RING_FX_SHADER
		rmat.set_shader_parameter("accent_color", _base_color)
		rmat.set_shader_parameter("mode", 1)
		rmat.set_shader_parameter("intensity", 0.88)
		rmat.set_shader_parameter("speed", 1.8)
		_ring.material_override = rmat
		_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_ring.position.y = 0.038
		var ring_scale := clampf(_trigger_radius * 0.65, 0.75, 1.75)
		_ring.scale = Vector3(ring_scale, ring_scale, 1.0)

	if _iso_mesh_inst and is_instance_valid(_iso_mesh_inst):
		_iso_mesh_inst.queue_free()
		_iso_mesh_inst = null
		_iso_mat = null

	if tex and _use_iso_v_mesh:
		if _sprite:
			_sprite.visible = false
		if _pedestal:
			_pedestal.visible = false
		_iso_mesh_inst = MeshInstance3D.new()
		_iso_mesh_inst.name = "IsoBuildingMesh"
		_iso_mesh_inst.mesh = NetZoneBase.create_iso_v_mesh(tex, _target_height_units, 0.185, _flip_x, _footprint)
		_iso_mat = NetZoneBase.create_iso_sprite_material(tex, Color.WHITE, _base_color)
		_iso_mesh_inst.material_override = _iso_mat
		add_child(_iso_mesh_inst)
		if _label:
			_label.position.y = _target_height_units * 0.92 + 0.32
	elif _sprite:
		if tex:
			var is_emissive_pickup := interact_id.begins_with("md_") or interact_id.begins_with("gold_md_") or interact_id.begins_with("qitem:") or interact_id.begins_with("roam_virus")
			_sprite.texture = tex
			_sprite.shaded = not is_emissive_pickup
			_sprite.double_sided = true
			_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			_sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
			_sprite.rotation_degrees = Vector3(0.0, 45.0, 0.0)
			var h := maxf(1.0, float(tex.get_height()))
			var bot_pad := NetZoneBase.get_texture_bottom_pad(tex)
			var px := _target_height_units / h
			_sprite.pixel_size = px
			_sprite.scale = Vector3(1.0, ISO_PITCH_SCALE, 1.0)
			_sprite.position.y = (_target_height_units * 0.5 - bot_pad * px) * ISO_PITCH_SCALE
			_sprite.visible = true
			if _pedestal:
				_pedestal.visible = false
			if _label:
				_label.position.y = _target_height_units * ISO_PITCH_SCALE + 0.25
		else:
			_sprite.visible = false
			if _pedestal:
				_pedestal.visible = true
			if _label:
				_label.position.y = 1.35

func set_tint(tint: Color) -> void:
	if _iso_mat:
		_iso_mat.set_shader_parameter("modulate_color", tint)
	if _sprite:
		_sprite.modulate = tint

func get_visual_node() -> Node3D:
	if _iso_mesh_inst and is_instance_valid(_iso_mesh_inst):
		return _iso_mesh_inst
	return _sprite

func get_iso_material() -> ShaderMaterial:
	return _iso_mat

func is_highlighted() -> bool:
	return _highlighted

func get_accent_color() -> Color:
	return _base_color

func get_nameplate_y() -> float:
	if _use_iso_v_mesh and _iso_mesh_inst and _iso_mesh_inst.mesh != null:
		var aabb := _iso_mesh_inst.mesh.get_aabb()
		return aabb.position.y + aabb.size.y * 0.88 + 0.18
	if _use_iso_v_mesh:
		return _target_height_units * 0.90 + 0.28
	return _target_height_units * ISO_PITCH_SCALE + 0.22

func set_highlighted(active: bool) -> void:
	_highlighted = active
	if _ring:
		_ring.visible = active
		var base_s := clampf(_trigger_radius * 0.65, 0.75, 1.75)
		if not active:
			_ring.scale = Vector3(base_s, base_s, 1.0)
	if _iso_mat:
		_iso_mat.set_shader_parameter("highlight_amount", 1.0 if active else 0.0)
	if _label:
		_label.visible = false

func _process(delta: float) -> void:
	if _highlighted and _ring and _ring.visible:
		_pulse_t += delta
		var base_s := clampf(_trigger_radius * 0.65, 0.75, 1.75)
		var s := base_s * (1.0 + sin(_pulse_t * 4.5) * 0.05)
		_ring.scale = Vector3(s, s, 1.0)

func trigger_interact() -> void:
	interacted.emit(interact_id)
