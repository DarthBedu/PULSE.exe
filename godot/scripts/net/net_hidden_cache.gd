extends Node3D
class_name NetHiddenCache

## Camouflaged Hidden Signal Cache uncovered by Pulse Scan.
## Emits a faint floor shimmer until scanned, then materializes a collectible NetInteractable.

const ECHO_TEX: Texture2D = preload("res://assets/sprites/net/mystery_data_echo.png")

var _cache_id: String = ""
var _zone: NetZoneBase = null
var _accent: Color = NetPalette.TEAL_LIGHT
var _revealed: bool = false
var _shimmer_ring: MeshInstance3D = null
var _shimmer_mat: ShaderMaterial = null
var _motes: CPUParticles3D = null
var _interactable: NetInteractable = null

func setup(cache_id: String, zone: NetZoneBase, pos: Vector3, accent: Color = NetPalette.TEAL_LIGHT) -> void:
	_cache_id = cache_id
	_zone = zone
	_accent = accent
	name = "HiddenCache_" + cache_id
	position = pos
	add_to_group("net_hidden_cache")

	_shimmer_ring = MeshInstance3D.new()
	_shimmer_ring.name = "ShimmerRing"
	var quad := QuadMesh.new()
	quad.size = Vector2(0.85, 0.85)
	_shimmer_ring.mesh = quad
	_shimmer_ring.rotation_degrees.x = -90.0
	_shimmer_mat = ShaderMaterial.new()
	_shimmer_mat.shader = NetZoneBase.RING_FX_SHADER
	_shimmer_mat.set_shader_parameter("accent_color", _accent)
	_shimmer_mat.set_shader_parameter("mode", 1)
	_shimmer_mat.set_shader_parameter("intensity", 0.14)
	_shimmer_mat.set_shader_parameter("speed", 1.1)
	_shimmer_ring.material_override = _shimmer_mat
	_shimmer_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shimmer_ring.position = Vector3(0.0, 0.025, 0.0)
	add_child(_shimmer_ring)

	_motes = CPUParticles3D.new()
	_motes.name = "ConcealedMotes"
	_motes.amount = 5
	_motes.lifetime = 1.6
	_motes.preprocess = 0.6
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_motes.emission_sphere_radius = 0.28
	_motes.direction = Vector3(0.0, 1.0, 0.0)
	_motes.spread = 20.0
	_motes.gravity = Vector3.ZERO
	_motes.initial_velocity_min = 0.10
	_motes.initial_velocity_max = 0.22
	var pm := QuadMesh.new()
	pm.size = Vector2(0.055, 0.055)
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	pmat.albedo_color = Color(_accent.r, _accent.g, _accent.b, 0.55)
	pm.material = pmat
	_motes.mesh = pm
	_motes.position = Vector3(0.0, 0.18, 0.0)
	add_child(_motes)

func is_revealed() -> bool:
	return _revealed

func get_cache_id() -> String:
	return _cache_id

func reveal_by_scan() -> bool:
	if _revealed or _zone == null or not is_instance_valid(_zone):
		return false
	_revealed = true
	if _shimmer_mat:
		_shimmer_mat.set_shader_parameter("accent_color", NetPalette.GOLD_LIGHT)
		_shimmer_mat.set_shader_parameter("intensity", 0.78)
		_shimmer_mat.set_shader_parameter("speed", 2.6)

	_interactable = NetZoneBase.INTERACTABLE_SCENE.instantiate() as NetInteractable
	_interactable.name = "hcache_" + _cache_id
	_interactable.position = position
	_zone.add_child(_interactable)
	_interactable.setup("hcache:" + _cache_id, "SIGNAL CACHE", "EXTRACT DATA", NetPalette.GOLD_LIGHT, ECHO_TEX, 0.62, false, 1.45)
	_interactable.interacted.connect(func(iid: String):
		if is_instance_valid(_zone):
			_zone.on_interact(iid)
	)
	_interactable.scale = Vector3(0.15, 0.15, 0.15)
	var tw := _interactable.create_tween()
	tw.tween_property(_interactable, "scale", Vector3.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	SoundManager.play_prompt_ready()
	return true

func mark_collected() -> void:
	if _interactable and is_instance_valid(_interactable):
		_interactable.queue_free()
	_interactable = null
	queue_free()
