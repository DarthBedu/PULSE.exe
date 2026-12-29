extends CanvasLayer
class_name ImpactFrame

## High-impact anime / fighting-game Impact Frame overlay for Agent Ultimates.
## Triggered on peak kinetic hit: freezes time (micro hit-stop), flashes stark
## inverted/silhouette negative frames with radial shock lines, and shakes the camera.

const SHADER_RES = preload("res://shaders/impact_frame.gdshader")

@onready var _color_rect: ColorRect = get_node_or_null("%ShaderRect")
@onready var _fallback_flash: ColorRect = get_node_or_null("%FallbackFlash")
var _shader_mat: ShaderMaterial = null
var _is_active: bool = false
var _last_trigger_ms: int = 0
var _arena_ref = null

func _init(arena = null) -> void:
	layer = 135
	_arena_ref = arena

func set_arena(arena) -> void:
	_arena_ref = arena

func _ready() -> void:
	if _should_use_shader():
		_ensure_shader_mat()

func _should_use_shader() -> bool:
	if Global and Global.has_method("get_graphics_profile"):
		return bool(Global.get_graphics_profile().get("impact_shader", true))
	return true

func _ensure_shader_mat() -> void:
	if _shader_mat != null:
		return
	_shader_mat = ShaderMaterial.new()
	_shader_mat.shader = SHADER_RES
	if is_instance_valid(_color_rect):
		_color_rect.material = _shader_mat

## Triggers the ultimate impact frame at the given screen UV (0.0 to 1.0).
## center_uv: Normalized screen coordinates of the impact point (for radial rays).
## accent_color: Signature color of the agent's ultimate (Irene gold, Sera crimson, Rook cyan).
## duration: Real unscaled seconds for the impact frame hit-stop (default 0.09s).
func trigger(center_uv: Vector2 = Vector2(0.5, 0.5), accent_color: Color = Color(1.0, 0.72, 0.22), duration: float = 0.09, move_name: String = "") -> void:
	var now_ms: int = Time.get_ticks_msec()
	# Prevent duplicate stacking within 0.12s if multiple enemies hit on the exact same frame
	if _is_active and (now_ms - _last_trigger_ms) < 120:
		return
	_last_trigger_ms = now_ms
	_is_active = true

	var dur_scale: float = BattleTuning.get_f("hit_stop_scale") if BattleTuning else 1.0
	if dur_scale <= 0.0:
		_is_active = false
		return
	var real_dur: float = maxf(0.06, duration * dur_scale)

	# Heavy tactile audio cue
	SoundManager.play_impact_heavy()
	SoundManager.play_reaction_burst()

	# Micro hit-stop: freeze world action to maximize the impact punch
	var restore_scale: float = Engine.time_scale
	Engine.time_scale = 0.02

	# Screen shake on arena
	if _arena_ref and _arena_ref.has_method("add_trauma"):
		_arena_ref.add_trauma(0.85)
	if _arena_ref and _arena_ref.has_method("_vibrate"):
		_arena_ref._vibrate(85, 1.0)

	# Configure shader parameters (or hardware-safe fallback on low-end GPUs)
	var use_shader: bool = _should_use_shader()
	if use_shader:
		_ensure_shader_mat()
	if use_shader and _shader_mat:
		var vp_sz := get_viewport().get_visible_rect().size
		var ar := (vp_sz.x / maxf(1.0, vp_sz.y)) if vp_sz.y > 0.0 else 0.562
		_shader_mat.set_shader_parameter("aspect_ratio", ar)
		_shader_mat.set_shader_parameter("center_uv", center_uv)
		_shader_mat.set_shader_parameter("accent_color", accent_color)
		_shader_mat.set_shader_parameter("intensity", 1.0)
		_shader_mat.set_shader_parameter("inverted_mode", 0.0) # Start with white flash spike
	if _color_rect:
		_color_rect.visible = use_shader and (_shader_mat != null)

	# Fallback flash rect setup (used on low-end/Mali GPUs or if shader material is unavailable)
	if _fallback_flash:
		_fallback_flash.color = Color(1.0, 1.0, 1.0, 0.92)
		_fallback_flash.visible = not (use_shader and (_shader_mat != null))

	# Multi-phase Tween ignoring time_scale
	var tw := create_tween().set_ignore_time_scale(true)
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)

	# Phase 1: Sudden white flash spike (0.0 to 0.022s)
	tw.tween_interval(0.022)

	# Phase 2: Snap to stark inverted silhouette + radial comic shock lines (0.022 to 0.060s)
	tw.tween_callback(func():
		if is_instance_valid(_shader_mat):
			_shader_mat.set_shader_parameter("inverted_mode", 1.0)
		if is_instance_valid(_fallback_flash):
			_fallback_flash.color = Color(accent_color.r * 0.4, accent_color.g * 0.4, accent_color.b * 0.4, 0.45)
	)
	tw.tween_interval(0.038)

	# Phase 3: Fast snap-back recovery to normal game rendering
	var recover_time: float = maxf(0.03, real_dur - 0.060)
	if is_instance_valid(_shader_mat):
		tw.tween_property(_shader_mat, "shader_parameter/intensity", 0.0, recover_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if is_instance_valid(_fallback_flash):
		tw.parallel().tween_property(_fallback_flash, "color:a", 0.0, recover_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Final cleanup and time scale restoration
	tw.chain().tween_callback(func():
		_is_active = false
		if is_instance_valid(_color_rect):
			_color_rect.visible = false
		if is_instance_valid(_fallback_flash):
			_fallback_flash.visible = false
		if is_instance_valid(_arena_ref) and bool(_arena_ref.get("is_battle_active")):
			if bool(_arena_ref.get("is_hit_stop_active")) and restore_scale > 0.05 and restore_scale < 0.99:
				Engine.time_scale = restore_scale
			elif _arena_ref.has_method("base_time_scale"):
				Engine.time_scale = _arena_ref.base_time_scale()
			else:
				Engine.time_scale = 1.0
		else:
			Engine.time_scale = 1.0
	)
