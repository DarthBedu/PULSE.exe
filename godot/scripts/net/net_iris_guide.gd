extends Node3D
class_name NetIrisGuide

## Live in-world IRIS guide for Net 2.0 Home Base.
## Walks ahead of the player during the first-time Net 2.0 plaza tour,
## then stays near the Core Fountain as a friendly companion.

signal tour_step_changed(step_idx: int, total_steps: int, objective_text: String)
signal tour_stop_dialogue_state(active: bool, focus_world_pos: Vector3)
signal tour_completed

const IRIS_HEIGHT: float = 1.08

var _sprite: Sprite3D = null
var _shadow: MeshInstance3D = null
var _bubble_root: Node3D = null
var _bubble_plate: Node3D = null
var _bubble: Label3D = null
var _emote_lbl: Label3D = null
var _beacon_ring: MeshInstance3D = null

var _player_node: Node3D = null
var _tour_active: bool = false
var _waiting_for_start: bool = false
var _stops: Array[Dictionary] = []
var _stop_idx: int = 0
var _arrived_at_stop: bool = false
var _dialogue_busy: bool = false
var _move_speed: float = 2.6
var _half_height: float = IRIS_HEIGHT * 0.5
var _base_y: float = IRIS_HEIGHT * 0.5

var _time: float = 0.0
var _walk_t: float = 0.0
var _idle_t: float = 0.0
var _idle_fps: float = 4.5
var _idle_tex: Texture2D = null
var _walk_tex: Texture2D = null
var _idle_frames: int = 1
var _walk_frames: int = 1
var _walk_fps: float = 8.0
var _active_chatter: String = ""
var _nav_path: Array[Vector2] = []
var _nav_idx: int = 0
var _stuck_timer: float = 0.0
var _last_pos_xz: Vector2 = Vector2.ZERO
var _replan_count: int = 0

func setup(player_node: Node3D, tour_active: bool, wait_for_welcome: bool = false) -> void:
	name = "NetIrisGuide"
	_player_node = player_node
	_tour_active = tour_active
	_waiting_for_start = tour_active and wait_for_welcome

	_idle_tex = (load("res://assets/sprites/net/ow_chars/ow_iris.png") as Texture2D) if ResourceLoader.exists("res://assets/sprites/net/ow_chars/ow_iris.png") else null
	if _idle_tex == null:
		_idle_tex = load(AgentRoster.IRIS_MODEL_PATH) as Texture2D
	if _idle_tex == null:
		_idle_tex = CharacterManager.get_model_texture("iris")
	_walk_tex = (load("res://assets/sprites/net/ow_chars/ow_iris_walk.png") as Texture2D) if ResourceLoader.exists("res://assets/sprites/net/ow_chars/ow_iris_walk.png") else null
	if _walk_tex == null:
		_walk_tex = CharacterManager.get_walk_texture("iris")
	if _idle_tex:
		_idle_frames = maxi(1, int(round(float(_idle_tex.get_width()) / maxf(1.0, float(_idle_tex.get_height())))))
	if _walk_tex:
		_walk_frames = maxi(1, int(round(float(_walk_tex.get_width()) / maxf(1.0, float(_walk_tex.get_height())))))

	_sprite = Sprite3D.new()
	_sprite.name = "Sprite3D"
	_sprite.texture = _idle_tex
	_sprite.hframes = _idle_frames
	_sprite.frame = 0
	_sprite.centered = true
	_sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_sprite.rotation_degrees = Vector3(0.0, 45.0, 0.0)
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_sprite.shaded = true
	_sprite.double_sided = true
	var h := maxf(1.0, float(_idle_tex.get_height())) if _idle_tex else 128.0
	var bot_pad := NetZoneBase.get_texture_bottom_pad(_idle_tex)
	var px := IRIS_HEIGHT / h
	_sprite.pixel_size = px
	_sprite.scale = Vector3(1.0, NetZoneBase.ISO_PITCH_SCALE, 1.0)
	_base_y = (IRIS_HEIGHT * 0.5 - bot_pad * px) * NetZoneBase.ISO_PITCH_SCALE
	_sprite.position = Vector3(0.0, _base_y, 0.0)
	add_child(_sprite)

	_shadow = MeshInstance3D.new()
	_shadow.name = "GroundShadow"
	var quad := QuadMesh.new()
	quad.size = Vector2(0.80, 0.80)
	_shadow.mesh = quad
	_shadow.rotation_degrees.x = -90.0
	_shadow.material_override = NetZoneBase.get_soft_shadow_material(0.46)
	_shadow.position = Vector3(0.0, 0.026, 0.0)
	add_child(_shadow)

	_bubble_root = Node3D.new()
	_bubble_root.name = "BubbleRoot"
	_bubble_root.position = Vector3(0.0, _base_y + _half_height + 0.42, 0.0)
	_bubble_root.visible = false
	add_child(_bubble_root)

	_bubble_plate = NetZoneBase.create_framed_plate(_bubble_root, NetPalette.TEAL_LIGHT, 9, 10)

	_bubble = Label3D.new()
	_bubble.name = "BubbleLabel"
	_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble.no_depth_test = true
	_bubble.render_priority = 12
	_bubble.font_size = 28
	_bubble.outline_size = 5
	_bubble.outline_modulate = NetPalette.OUTLINE
	_bubble.pixel_size = 0.0056
	_bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble.width = 270.0
	_bubble.modulate = NetPalette.BUBBLE_TEXT
	_bubble_root.add_child(_bubble)

	_emote_lbl = Label3D.new()
	_emote_lbl.name = "EmoteLabel"
	_emote_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_emote_lbl.no_depth_test = true
	_emote_lbl.font_size = 34
	_emote_lbl.outline_size = 7
	_emote_lbl.modulate = Color(1.0, 0.9, 0.35)
	_emote_lbl.position = Vector3(0.0, _base_y + _half_height + 0.56, 0.0)
	_emote_lbl.visible = false
	add_child(_emote_lbl)

	_beacon_ring = MeshInstance3D.new()
	_beacon_ring.name = "BeaconRing"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.52
	torus.outer_radius = 0.64
	_beacon_ring.mesh = torus
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.albedo_color = Color(0.25, 0.95, 1.0, 0.65)
	_beacon_ring.material_override = rmat
	_beacon_ring.position = Vector3(0.0, 0.025, 0.0)
	_beacon_ring.visible = false
	add_child(_beacon_ring)

	_stops = [
		{
			"pos": Vector3(1.8, -0.35, 4.8),
			"focus_pos": Vector3(0.0, 0.55, 3.0),
			"call_out": "✦ Over here! The Net 2.0 Crystal Fountain!",
			"objective": "TOUR 1/4: Follow IRIS to the Net 2.0 Crystal Fountain",
			"emote": "✦",
			"dialogue_id": "net_tour_core"
		},
		{
			"pos": Vector3(-5.2, 0.50, -3.2),
			"focus_pos": Vector3(-8.0, 1.5, -3.5),
			"call_out": "✦ Welcome to Market Street — Kairo's Prompt Mart!",
			"objective": "TOUR 2/4: Follow IRIS to Kairo's Prompt Mart on Market Street",
			"emote": "✦",
			"dialogue_id": "net_tour_kairo"
		},
		{
			"pos": Vector3(7.0, 0.0, -3.4),
			"focus_pos": Vector3(7.5, 1.0, -6.0),
			"call_out": "! Check out the Guild Task Hall & Chip Arcade!",
			"objective": "TOUR 3/4: Follow IRIS to the Guild Task Hall",
			"emote": "!",
			"dialogue_id": "net_tour_handler"
		},
		{
			"pos": Vector3(1.4, 0.55, -7.2),
			"focus_pos": Vector3(0.0, 1.65, -8.5),
			"call_out": "? Something's humming at the Old Net Gate...",
			"objective": "TOUR 4/4: Follow IRIS to the Old Net Quarantine Gate",
			"emote": "?",
			"dialogue_id": "net_tour_gate"
		}
	]

	if _tour_active:
		position = Vector3(1.2, 0.0, 7.0)
		_stop_idx = 0
		_arrived_at_stop = false
		if not _waiting_for_start:
			call_deferred("start_tour_walk")
	else:
		position = Vector3(1.8, -0.35, 4.8)

func _plan_path_to(target_pos: Vector3) -> void:
	_nav_path.clear()
	_nav_idx = 0
	var cur_xz := Vector2(position.x, position.z)
	var tgt_xz := Vector2(target_pos.x, target_pos.z)
	if _player_node and is_instance_valid(_player_node) and _player_node.has_method("find_nav_path"):
		var raw_path: Variant = _player_node.call("find_nav_path", cur_xz, tgt_xz)
		if raw_path is Array:
			for p in (raw_path as Array):
				if p is Vector2:
					_nav_path.append(p as Vector2)
	if _nav_path.is_empty():
		_nav_path.append(cur_xz)
		_nav_path.append(tgt_xz)
	_nav_idx = 1 if _nav_path.size() > 1 else 0
	_last_pos_xz = cur_xz

func start_tour_walk() -> void:
	if not is_instance_valid(self) or not _tour_active:
		return
	_waiting_for_start = false
	_arrived_at_stop = false
	_stuck_timer = 0.0
	_replan_count = 0
	if _stop_idx < _stops.size():
		var stop: Dictionary = _stops[_stop_idx]
		_plan_path_to(stop["pos"] as Vector3)
		tour_step_changed.emit(_stop_idx + 1, _stops.size(), str(stop.get("objective", "")))
		_show_emote(str(stop.get("emote", "✦")))

func is_tour_active() -> bool:
	return _tour_active

func _show_emote(symbol: String) -> void:
	if _emote_lbl == null or not is_instance_valid(_emote_lbl):
		return
	_emote_lbl.text = symbol
	_emote_lbl.visible = true
	_emote_lbl.scale = Vector3.ONE * 0.4
	var tw := create_tween()
	tw.tween_property(_emote_lbl, "scale", Vector3.ONE * 1.2, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_emote_lbl, "scale", Vector3.ONE, 0.12)
	tw.tween_interval(1.1)
	tw.tween_callback(func():
		if is_instance_valid(_emote_lbl):
			_emote_lbl.visible = false
	)

func _play_hop() -> void:
	if _sprite == null or not is_instance_valid(_sprite):
		return
	var tw := create_tween()
	tw.tween_property(_sprite, "position:y", _base_y + 0.24, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_sprite, "position:y", _base_y, 0.16).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

func _get_screen_right_xz() -> Vector2:
	var cam := get_viewport().get_camera_3d()
	if cam:
		var r := Vector2(cam.global_basis.x.x, cam.global_basis.x.z)
		if r.length_squared() > 0.0001:
			return r.normalized()
	return Vector2(0.7071, -0.7071)

func get_active_chatter() -> String:
	return _active_chatter

func get_accent_color() -> Color:
	return NetPalette.TEAL_LIGHT

func get_bubble_anchor_y() -> float:
	if _sprite:
		return _sprite.position.y + _half_height + 0.34
	return _half_height * 2.0 + 0.30

func _animate_idle(delta: float) -> void:
	if _sprite == null:
		return
	if _idle_frames > 1 and _sprite.texture == _idle_tex:
		_idle_t += delta * _idle_fps
		_sprite.frame = int(_idle_t) % _idle_frames
	var breathe := 1.0 + sin(_time * 2.6) * 0.018
	_sprite.scale = Vector3(1.0 - (breathe - 1.0) * 0.4, NetZoneBase.ISO_PITCH_SCALE * breathe, 1.0)
	_sprite.position.y = _base_y * breathe

func _process(delta: float) -> void:
	_time += delta
	var sr := _get_screen_right_xz()

	if _tour_active and _stop_idx < _stops.size():
		if _waiting_for_start or _dialogue_busy or DialogueManager.is_playing():
			if _beacon_ring:
				_beacon_ring.visible = false
			_animate_idle(delta)
			return
		var stop: Dictionary = _stops[_stop_idx]
		var target: Vector3 = stop["pos"]
		if not _arrived_at_stop:
			if _beacon_ring:
				_beacon_ring.visible = false
			var cur_xz := Vector2(position.x, position.z)
			var target_xz := Vector2(target.x, target.z)
			var dist := cur_xz.distance_to(target_xz)
			var at_nav_end: bool = (not _nav_path.is_empty()) and (_nav_idx >= _nav_path.size() - 1) and (cur_xz.distance_to(_nav_path[_nav_path.size() - 1]) < 0.16)
			if dist < 0.22 or at_nav_end or (_replan_count >= 3 and dist < 1.65):
				_arrived_at_stop = true
				_nav_path.clear()
				_stuck_timer = 0.0
				_replan_count = 0
				if _sprite and _idle_tex:
					_sprite.texture = _idle_tex
					_sprite.hframes = _idle_frames
					_sprite.frame = 0
				_active_chatter = str(stop["call_out"])
				if _bubble_root:
					_bubble_root.visible = false
				if _beacon_ring:
					_beacon_ring.visible = true
				_play_hop()
				SoundManager.play_select()
			else:
				if _nav_path.is_empty():
					_plan_path_to(target)
				while _nav_idx < _nav_path.size() - 1 and cur_xz.distance_to(_nav_path[_nav_idx]) < 0.24:
					_nav_idx += 1
				var steer_pt: Vector2 = _nav_path[_nav_idx] if _nav_idx < _nav_path.size() else target_xz
				var to_t := steer_pt - cur_xz
				var seg_dist := to_t.length()
				if seg_dist < 0.01:
					to_t = target_xz - cur_xz
					seg_dist = maxf(0.01, to_t.length())
				var step := (to_t / seg_dist) * _move_speed * delta
				var next_xz := cur_xz + step
				if _player_node and is_instance_valid(_player_node) and _player_node.has_method("resolve_world_point"):
					next_xz = _player_node.resolve_world_point(next_xz, 0.28)
				position.x = next_xz.x
				position.z = next_xz.y
				if _player_node and is_instance_valid(_player_node) and _player_node.has_method("sample_ground_y"):
					position.y = float(_player_node.call("sample_ground_y", position.x, position.z))
				var moved := Vector2(position.x, position.z).distance_to(_last_pos_xz)
				if moved < 0.04:
					_stuck_timer += delta
					if _stuck_timer >= 0.75:
						_replan_count += 1
						_stuck_timer = 0.0
						_plan_path_to(target)
				else:
					_stuck_timer = 0.0
					_last_pos_xz = Vector2(position.x, position.z)
				if _sprite:
					_sprite.scale = Vector3(1.0, NetZoneBase.ISO_PITCH_SCALE, 1.0)
					if _walk_tex and _walk_frames > 1:
						if _sprite.texture != _walk_tex:
							_sprite.texture = _walk_tex
							_sprite.hframes = _walk_frames
						_walk_t += delta * _walk_fps
						_sprite.frame = int(_walk_t) % _walk_frames
						_sprite.position.y = _base_y + absf(sin(_walk_t * PI * 0.5)) * 0.015
					else:
						_walk_t += delta
						_sprite.position.y = _base_y + absf(sin(_walk_t * 10.0)) * 0.06
					var sx := Vector2(step.x, step.y).dot(sr)
					if absf(sx) > 0.0005:
						_sprite.flip_h = sx < 0.0
		else:
			if _beacon_ring:
				_beacon_ring.visible = true
				var s := 1.0 + sin(_time * 4.5) * 0.10
				_beacon_ring.scale = Vector3(s, 1.0, s)
			_animate_idle(delta)
			if _player_node and is_instance_valid(_player_node):
				var dx := _player_node.position.x - position.x
				var dz := _player_node.position.z - position.z
				if _sprite:
					var psx := Vector2(dx, dz).dot(sr)
					if absf(psx) > 0.04:
						_sprite.flip_h = psx < 0.0
				if not _dialogue_busy and (dx * dx + dz * dz) < 2.1 * 2.1:
					_dialogue_busy = true
					_active_chatter = ""
					if _bubble_root:
						_bubble_root.visible = false
					if _beacon_ring:
						_beacon_ring.visible = false
					_play_hop()
					if _player_node and _player_node.has_method("face_toward_world_pos"):
						_player_node.call("face_toward_world_pos", global_position)
					var focus_pos: Vector3 = stop.get("focus_pos", position)
					tour_stop_dialogue_state.emit(true, focus_pos)
					var did := str(stop.get("dialogue_id", "net_tour_core"))
					DialogueManager.play(did, _advance_tour)
	else:
		if _beacon_ring:
			_beacon_ring.visible = false
		_animate_idle(delta)

	if _bubble_root:
		_bubble_root.visible = false

func _advance_tour() -> void:
	if not is_instance_valid(self):
		return
	_dialogue_busy = false
	tour_stop_dialogue_state.emit(false, Vector3.ZERO)
	_stop_idx += 1
	_arrived_at_stop = false
	if _stop_idx >= _stops.size():
		_tour_active = false
		if _beacon_ring:
			_beacon_ring.visible = false
		Global.p2["net_iris_tour_done"] = true
		StoryManager.mark_subchapter_cleared(2, 1)
		SaveManager.save_game()
		SoundManager.play_confirm()
		tour_completed.emit()
	else:
		_stuck_timer = 0.0
		_replan_count = 0
		var next_stop: Dictionary = _stops[_stop_idx]
		_plan_path_to(next_stop["pos"] as Vector3)
		tour_step_changed.emit(_stop_idx + 1, _stops.size(), str(next_stop.get("objective", "")))
		_show_emote(str(next_stop.get("emote", "✦")))
