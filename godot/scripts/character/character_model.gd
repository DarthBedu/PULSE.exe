extends Control
class_name CharacterModel

## Reusable full-body character model widget with idle breathing, happy hop,
## and celebration strip playback. Works for Iris and all playable agents.

@export var character_id: String = "iris"
@export var idle_breathing: bool = true
@export var celebrate_fps: float = 7.0

@onready var _rect: TextureRect = get_node_or_null("ModelRect")

var _breath_t: float = 0.0
var _hop_offset_y: float = 0.0
var _hop_tween: Tween = null

var _celebrating: bool = false
var _celebrate_loop: bool = false
var _celebrate_frames: Array[Texture2D] = []
var _celebrate_idx: int = 0
var _celebrate_timer: float = 0.0

const IRIS_IDLE_SEQ: Array[int] = [0, 1, 2, 1, 0, 4]
var _iris_frames: Array[Texture2D] = []
var _pose_frame: int = -1
var _pose_timer: float = 0.0
var _idle_seq_idx: int = 0
var _idle_anim_timer: float = 0.0
var _blink_timer: float = 2.8
var _blink_hold: float = 0.0
var _pose_pop_tween: Tween = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ensure_nodes()
	if not Global.character_changed.is_connected(_on_global_character_changed):
		Global.character_changed.connect(_on_global_character_changed)
	show_idle()


func _ensure_nodes() -> void:
	if _rect == null:
		_rect = get_node_or_null("ModelRect") as TextureRect
	if _rect == null:
		_rect = TextureRect.new()
		_rect.name = "ModelRect"
		_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_rect)


func _on_global_character_changed(_cid: String) -> void:
	if character_id.strip_edges().to_lower() == "active":
		show_idle()


func _process(delta: float) -> void:
	if not visible:
		return
	if _celebrating and not _celebrate_frames.is_empty():
		_celebrate_timer += delta
		var step_t := 1.0 / maxf(1.0, celebrate_fps)
		if _celebrate_timer >= step_t:
			_celebrate_timer = 0.0
			_celebrate_idx += 1
			if _celebrate_idx >= _celebrate_frames.size():
				if _celebrate_loop:
					_celebrate_idx = 0
				else:
					show_idle()
					return
			if _rect:
				_rect.texture = _celebrate_frames[_celebrate_idx]
	elif AgentRoster.is_iris(resolve_character_id()) and _iris_frames.size() >= 5 and _rect:
		if _pose_frame >= 0:
			if _pose_timer > 0.0:
				_pose_timer -= delta
				if _pose_timer <= 0.0:
					clear_pose()
		else:
			if _blink_hold > 0.0:
				_blink_hold -= delta
				if _blink_hold <= 0.0:
					_rect.texture = _iris_frames[IRIS_IDLE_SEQ[_idle_seq_idx]]
			else:
				_blink_timer -= delta
				if _blink_timer <= 0.0:
					_blink_timer = randf_range(2.6, 4.8)
					_blink_hold = 0.13
					_rect.texture = _iris_frames[3]
				else:
					_idle_anim_timer += delta
					if _idle_anim_timer >= 0.32:
						_idle_anim_timer = 0.0
						_idle_seq_idx = (_idle_seq_idx + 1) % IRIS_IDLE_SEQ.size()
						_rect.texture = _iris_frames[IRIS_IDLE_SEQ[_idle_seq_idx]]

	var breath_y := 0.0
	if idle_breathing:
		_breath_t += delta * 2.2
		breath_y = sin(_breath_t) * 2.5
	if _rect:
		_rect.position.y = breath_y + _hop_offset_y


func resolve_character_id() -> String:
	var cid := character_id.strip_edges().to_lower()
	if cid == "active":
		return Global.get_character_id()
	return cid


func set_character(cid: String) -> void:
	character_id = cid
	show_idle()


func show_idle() -> void:
	_celebrating = false
	_celebrate_loop = false
	_celebrate_frames.clear()
	_celebrate_idx = 0
	_celebrate_timer = 0.0
	_pose_frame = -1
	_pose_timer = 0.0
	_ensure_nodes()
	var cid := resolve_character_id()
	if AgentRoster.is_iris(cid):
		_iris_frames = AgentRoster.get_iris_model_frames()
	else:
		_iris_frames.clear()
	if _rect:
		_rect.texture = AgentRoster.get_any_model(cid)


func set_pose_frame(frame_idx: int, duration: float = 0.0, pop: bool = true) -> void:
	_ensure_nodes()
	var cid := resolve_character_id()
	if AgentRoster.is_iris(cid) and _iris_frames.is_empty():
		_iris_frames = AgentRoster.get_iris_model_frames()
	if _iris_frames.is_empty():
		return
	_celebrating = false
	_pose_frame = clampi(frame_idx, 0, _iris_frames.size() - 1)
	_pose_timer = duration
	if _rect:
		_rect.texture = _iris_frames[_pose_frame]
		if pop:
			if _pose_pop_tween and _pose_pop_tween.is_valid():
				_pose_pop_tween.kill()
			_rect.pivot_offset = Vector2(_rect.size.x * 0.5, _rect.size.y)
			_rect.scale = Vector2(1.06, 0.95)
			_pose_pop_tween = create_tween()
			_pose_pop_tween.tween_property(_rect, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func clear_pose() -> void:
	_pose_frame = -1
	_pose_timer = 0.0
	if _rect and not _iris_frames.is_empty():
		_rect.texture = _iris_frames[IRIS_IDLE_SEQ[_idle_seq_idx]]


func play_celebrate(loop: bool = false) -> void:
	_ensure_nodes()
	var cid := resolve_character_id()
	if AgentRoster.is_iris(cid):
		var iris_frames := AgentRoster.get_iris_model_frames()
		if iris_frames.size() > 1:
			_celebrate_frames = iris_frames
			_celebrating = true
			_celebrate_loop = loop
			_celebrate_idx = 0
			_celebrate_timer = 0.0
			if _rect:
				_rect.texture = _celebrate_frames[0]
			return
		show_idle()
		hop(14.0)
		return
	var frames := AgentRoster.get_celebrate_textures(cid)
	if frames.is_empty():
		show_idle()
		hop(14.0)
		return
	_celebrate_frames = frames
	_celebrating = true
	_celebrate_loop = loop
	_celebrate_idx = 0
	_celebrate_timer = 0.0
	if _rect:
		_rect.texture = _celebrate_frames[0]


func hop(height: float = 14.0) -> void:
	_ensure_nodes()
	if _hop_tween and _hop_tween.is_valid():
		_hop_tween.kill()
	_hop_offset_y = 0.0
	_hop_tween = create_tween()
	_hop_tween.tween_property(self, "_hop_offset_y", -absf(height), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hop_tween.tween_property(self, "_hop_offset_y", 0.0, 0.18).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func set_breathing(enabled: bool) -> void:
	idle_breathing = enabled
	if not enabled and _rect:
		_rect.position.y = _hop_offset_y
