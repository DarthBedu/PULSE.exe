extends Node3D
class_name NetLaserPulse

## Timed pulsing firewall beam hazard for Net dungeon corridors.
## Cycles SAFE -> WARN -> ACTIVE. Dashing passes cleanly through an active beam;
## walking into it applies knockback toward the player's approach side.

enum Phase { SAFE, WARN, ACTIVE }

var _beam_width: float = 3.2
var _axis_along_x: bool = true
var _active_sec: float = 1.8
var _safe_sec: float = 1.5
var _warn_sec: float = 0.55
var _accent_color: Color = Color("#C9324E")

var _phase: int = Phase.SAFE
var _timer: float = 0.0
var _hit_cd: float = 0.0
var _dash_toast_cd: float = 0.0
var _veil: MeshInstance3D = null
var _veil_mat: ShaderMaterial = null
var _strip_mat: StandardMaterial3D = null
var _lens_mats: Array[StandardMaterial3D] = []
var _player: Node3D = null

func setup(
	beam_width: float,
	axis_along_x: bool,
	accent_color: Color = Color("#C9324E"),
	active_sec: float = 1.8,
	safe_sec: float = 1.5,
	warn_sec: float = 0.55,
	start_phase: int = Phase.ACTIVE
) -> void:
	_beam_width = maxf(1.2, beam_width)
	_axis_along_x = axis_along_x
	_accent_color = accent_color
	_active_sec = active_sec
	_safe_sec = safe_sec
	_warn_sec = warn_sec
	_phase = start_phase
	_timer = active_sec if start_phase == Phase.ACTIVE else (safe_sec if start_phase == Phase.SAFE else warn_sec)

	var post_mat := NetMeshBuilder.create_pixel_trim_material(Color("#2B1A22"), Color("#54353E"), accent_color, 0.16, 36.0, true)
	var half_w: float = _beam_width * 0.5
	_lens_mats.clear()

	for side in [-1.0, 1.0]:
		var px: float = (side * half_w) if axis_along_x else 0.0
		var pz: float = 0.0 if axis_along_x else (side * half_w)
		var post := MeshInstance3D.new()
		var pbox := BoxMesh.new()
		pbox.size = Vector3(0.24, 1.28, 0.24)
		post.mesh = pbox
		post.material_override = post_mat
		post.position = Vector3(px, 0.64, pz)
		add_child(post)

		var lens := MeshInstance3D.new()
		var lbox := BoxMesh.new()
		lbox.size = Vector3(0.16, 0.14, 0.16)
		lens.mesh = lbox
		var lmat := StandardMaterial3D.new()
		lmat.albedo_color = accent_color
		lmat.emission_enabled = true
		lmat.emission = accent_color
		lmat.emission_energy_multiplier = 0.85
		lens.material_override = lmat
		lens.position = Vector3(px, 0.86, pz)
		add_child(lens)
		_lens_mats.append(lmat)

	var strip := MeshInstance3D.new()
	strip.name = "WarningStrip"
	var sbox := BoxMesh.new()
	sbox.size = Vector3(_beam_width, 0.025, 0.26) if axis_along_x else Vector3(0.26, 0.025, _beam_width)
	strip.mesh = sbox
	_strip_mat = StandardMaterial3D.new()
	_strip_mat.albedo_color = Color(0.26, 0.14, 0.16, 0.88)
	_strip_mat.emission_enabled = true
	_strip_mat.emission = accent_color
	_strip_mat.emission_energy_multiplier = 0.18
	strip.material_override = _strip_mat
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	strip.position = Vector3(0.0, 0.015, 0.0)
	add_child(strip)

	_veil = MeshInstance3D.new()
	_veil.name = "PulseBeam"
	var q := QuadMesh.new()
	q.size = Vector2(_beam_width, 1.05)
	_veil.mesh = q
	if not axis_along_x:
		_veil.rotation_degrees.y = 90.0
	_veil_mat = ShaderMaterial.new()
	_veil_mat.shader = NetZoneBase.RING_FX_SHADER
	_veil_mat.set_shader_parameter("accent_color", accent_color)
	_veil_mat.set_shader_parameter("mode", 2)
	_veil_mat.set_shader_parameter("intensity", 0.72)
	_veil_mat.set_shader_parameter("speed", 2.8)
	_veil.material_override = _veil_mat
	_veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_veil.position = Vector3(0.0, 0.62, 0.0)
	add_child(_veil)

	_apply_phase_visuals()

func get_phase() -> int:
	return _phase

func _apply_phase_visuals() -> void:
	match _phase:
		Phase.SAFE:
			if _veil:
				_veil.visible = false
			if _strip_mat:
				_strip_mat.emission = NetPalette.TEAL_MID
				_strip_mat.emission_energy_multiplier = 0.12
			for lm in _lens_mats:
				lm.emission = NetPalette.TEAL_MID
				lm.emission_energy_multiplier = 0.25
		Phase.WARN:
			if _veil:
				_veil.visible = true
			if _veil_mat:
				_veil_mat.set_shader_parameter("accent_color", NetPalette.GOLD_MID)
				_veil_mat.set_shader_parameter("intensity", 0.26)
			if _strip_mat:
				_strip_mat.emission = NetPalette.GOLD_MID
				_strip_mat.emission_energy_multiplier = 0.55
			for lm in _lens_mats:
				lm.emission = NetPalette.GOLD_MID
				lm.emission_energy_multiplier = 0.75
		Phase.ACTIVE:
			if _veil:
				_veil.visible = true
			if _veil_mat:
				_veil_mat.set_shader_parameter("accent_color", _accent_color)
				_veil_mat.set_shader_parameter("intensity", 0.78)
			if _strip_mat:
				_strip_mat.emission = _accent_color
				_strip_mat.emission_energy_multiplier = 0.68
			for lm in _lens_mats:
				lm.emission = _accent_color
				lm.emission_energy_multiplier = 1.15

func _get_player() -> Node3D:
	if _player != null and is_instance_valid(_player):
		return _player
	var par := get_parent()
	if par != null and par.has_method("get_player_node"):
		var pv = par.call("get_player_node")
		if pv is Node3D:
			_player = pv as Node3D
	return _player

func _process(delta: float) -> void:
	if _hit_cd > 0.0:
		_hit_cd = maxf(0.0, _hit_cd - delta)
	if _dash_toast_cd > 0.0:
		_dash_toast_cd = maxf(0.0, _dash_toast_cd - delta)

	_timer -= delta
	if _timer <= 0.0:
		match _phase:
			Phase.SAFE:
				_phase = Phase.WARN
				_timer = _warn_sec
			Phase.WARN:
				_phase = Phase.ACTIVE
				_timer = _active_sec
			Phase.ACTIVE:
				_phase = Phase.SAFE
				_timer = _safe_sec
		_apply_phase_visuals()

	if _phase == Phase.WARN and _veil_mat:
		var blink: float = 0.14 if fmod(_timer, 0.18) < 0.09 else 0.34
		_veil_mat.set_shader_parameter("intensity", blink)

	if _phase != Phase.ACTIVE or DialogueManager.is_playing():
		return

	var p: Node3D = _get_player()
	if p == null or not is_instance_valid(p):
		return
	if absf(p.position.y - position.y) > 0.75:
		return
	var dx: float = p.position.x - position.x
	var dz: float = p.position.z - position.z
	var local_along: float = dx if _axis_along_x else dz
	var local_perp: float = dz if _axis_along_x else dx
	if absf(local_along) < _beam_width * 0.5 and absf(local_perp) < 0.42:
		var dashing: bool = p.has_method("is_dashing") and bool(p.call("is_dashing"))
		if dashing:
			if _dash_toast_cd <= 0.0:
				_dash_toast_cd = 1.0
				SoundManager.play_select()
				UIManager.show_toast("✦ Clean Dash!")
		elif _hit_cd <= 0.0:
			_hit_cd = 0.55
			var sign_p: float = 1.0 if local_perp >= 0.0 else -1.0
			var push_dir: Vector2 = Vector2(0.0, sign_p) if _axis_along_x else Vector2(sign_p, 0.0)
			if p.has_method("apply_hazard_knockback"):
				p.call("apply_hazard_knockback", push_dir, 0.92)
			UIManager.show_toast("⚡ Firewall pulse active — Dash or wait for the gap!")
