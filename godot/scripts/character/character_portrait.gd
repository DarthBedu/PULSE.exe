extends Control
class_name CharacterPortrait

## Reusable character portrait widget with built-in expression, lip-sync talking,
## automatic blinking, and optional accent frame. Works for both Iris and playable agents.

@export var character_id: String = "iris"
@export var emotion: String = "neutral"
@export var show_frame: bool = true
@export var auto_blink: bool = true
@export var play_chirp: bool = false
@export var talk_step_interval: float = 0.13
@export var frame_corner_radius: int = 8
@export var frame_border_width: int = 2

@onready var _frame: PanelContainer = get_node_or_null("Frame")
@onready var _rect: TextureRect = get_node_or_null("Frame/PortraitRect")

var _frame_sb: StyleBoxFlat = null
var _custom_accent: Variant = null
var _custom_texture: Texture2D = null
var _custom_talk_frames: Array[AtlasTexture] = []
var _custom_talk_idx: int = 0

var _talking: bool = false
var _talk_timer: float = 0.0
var _talk_step: int = 0
var _talk_remaining: float = -1.0
var _flip_h: bool = false

var _blink_wait: float = 3.0
var _blink_left: float = 0.0
var _chirp_counter: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if emotion.strip_edges() != "":
		emotion = emotion.strip_edges().to_lower()
	else:
		emotion = "neutral"
	_ensure_nodes()
	if not Global.character_changed.is_connected(_on_global_character_changed):
		Global.character_changed.connect(_on_global_character_changed)
	_apply_frame_style()
	_refresh_visual()


func _ensure_nodes() -> void:
	if _frame == null:
		_frame = get_node_or_null("Frame")
	if _frame == null:
		_frame = PanelContainer.new()
		_frame.name = "Frame"
		_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(_frame)
	if _rect == null:
		_rect = _frame.get_node_or_null("PortraitRect") as TextureRect
	if _rect == null:
		_rect = TextureRect.new()
		_rect.name = "PortraitRect"
		_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_frame.add_child(_rect)
	_rect.flip_h = _flip_h


func set_flip_h(flipped: bool) -> void:
	_flip_h = flipped
	_ensure_nodes()
	if _rect:
		_rect.flip_h = _flip_h


func _on_global_character_changed(_cid: String) -> void:
	if character_id.strip_edges().to_lower() == "active":
		_apply_frame_style()
		_refresh_visual()



func _process(delta: float) -> void:
	if not visible:
		return
	if _custom_texture != null:
		if _talking and not _custom_talk_frames.is_empty():
			_talk_timer += delta
			if _talk_timer >= talk_step_interval:
				_talk_timer = 0.0
				_custom_talk_idx = (_custom_talk_idx + 1) % _custom_talk_frames.size()
				if _rect:
					_rect.texture = _custom_talk_frames[_custom_talk_idx]
		return

	# 1. Handle talking duration
	if _talking and _talk_remaining > 0.0:
		_talk_remaining -= delta

		if _talk_remaining <= 0.0:
			stop_talking()
			return

	# 2. Handle talking animation
	if _talking:
		_talk_timer += delta

		if _talk_timer >= talk_step_interval:
			_talk_timer = 0.0
			_talk_step = (_talk_step + 1) % 3

			if play_chirp and Global.chirp_enabled:
				_chirp_counter += 1

				if _chirp_counter % 2 == 1:
					_emit_chirp()

		# Don't override the blink frame
		if _blink_left <= 0.0:
			_refresh_visual("talk")

	# 3. Handle automatic blinking independently
	if auto_blink:
		if _blink_left > 0.0:
			_blink_left -= delta

			if _blink_left <= 0.0:
				_blink_left = 0.0

				# Return to the correct animation
				if _talking:
					_refresh_visual("talk")
				else:
					_refresh_visual("idle")
		else:
			_blink_wait -= delta

			if _blink_wait <= 0.0:
				_blink_wait = randf_range(2.6, 4.4)
				_blink_left = 0.14
				_refresh_visual("blink")


func _emit_chirp() -> void:
	if AgentRoster.is_iris(resolve_character_id()):
		SoundManager.play_iris_chirp()
	else:
		SoundManager.play_agent_chirp()


func resolve_character_id() -> String:
	var cid := character_id.strip_edges().to_lower()
	if cid == "active":
		return Global.get_character_id()
	return cid


func set_character(cid: String, new_emotion: String = "") -> void:
	_custom_texture = null
	character_id = cid
	if new_emotion.strip_edges() != "":
		emotion = new_emotion.strip_edges().to_lower()
	_talk_step = 0
	_apply_frame_style()
	_refresh_visual()


func set_emotion(new_emotion: String) -> void:
	_custom_texture = null
	if new_emotion.strip_edges() != "":
		emotion = new_emotion.strip_edges().to_lower()
	_talk_step = 0
	_refresh_visual()


func talk(new_emotion: String = "", duration: float = 0.0) -> void:
	if _custom_texture != null:
		_talking = true
		_talk_timer = 0.0
		_custom_talk_idx = 0
		_talk_remaining = duration if duration > 0.0 else -1.0
		if _rect and not _custom_talk_frames.is_empty():
			_rect.texture = _custom_talk_frames[0]
		return
	if new_emotion.strip_edges() != "":
		emotion = new_emotion.strip_edges().to_lower()
	_talking = true
	_talk_step = 0
	_talk_timer = 0.0
	_chirp_counter = 0
	_blink_left = 0.0
	_talk_remaining = duration if duration > 0.0 else -1.0
	_refresh_visual("talk")
	if play_chirp and Global.chirp_enabled:
		_emit_chirp()


func stop_talking() -> void:
	_talking = false
	_talk_remaining = -1.0
	_talk_timer = 0.0
	if _custom_texture == null:
		_refresh_visual("idle")
	elif _rect:
		_rect.texture = _custom_texture


func is_talking() -> bool:
	return _talking


func blink() -> void:
	if _custom_texture != null:
		return

	_blink_left = 0.14
	_refresh_visual("blink")


func set_iris(new_emotion: String = "neutral", talking: bool = false, duration: float = 0.0) -> void:
	set_character("iris", new_emotion)
	if talking:
		talk(new_emotion, duration)
	else:
		stop_talking()


func set_active_agent(new_emotion: String = "neutral", talking: bool = false, duration: float = 0.0) -> void:
	set_character("active", new_emotion)
	if talking:
		talk(new_emotion, duration)
	else:
		stop_talking()


func set_custom_texture(tex: Texture2D, accent: Color = Color(0.25, 0.85, 1.0), talk_sheet: Texture2D = null, start_talking: bool = false) -> void:
	_talking = false
	_talk_remaining = -1.0
	_custom_texture = tex
	_custom_accent = accent
	_custom_talk_frames.clear()
	_custom_talk_idx = 0
	if talk_sheet != null and talk_sheet.get_height() > 0:
		var fh: int = talk_sheet.get_height()
		var cnt: int = maxi(1, int(talk_sheet.get_width() / fh))
		for i in range(cnt):
			var at := AtlasTexture.new()
			at.atlas = talk_sheet
			at.region = Rect2(i * fh, 0, fh, fh)
			_custom_talk_frames.append(at)
	if start_talking and not _custom_talk_frames.is_empty():
		_talking = true
		_talk_timer = 0.0
	_ensure_nodes()
	_apply_frame_style()
	if _rect:
		_rect.texture = tex


func set_frame_accent(col: Color) -> void:
	_custom_accent = col
	_apply_frame_style()


func reset_frame_accent() -> void:
	_custom_accent = null
	_apply_frame_style()


func set_frame_visible(enabled: bool) -> void:
	show_frame = enabled
	_apply_frame_style()


func _apply_frame_style() -> void:
	_ensure_nodes()
	if _frame == null:
		return
	if not show_frame:
		_frame.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		return
	var col: Color = _custom_accent if _custom_accent is Color else AgentRoster.get_accent_for(resolve_character_id())
	if _frame_sb == null:
		_frame_sb = StyleBoxFlat.new()
		_frame_sb.bg_color = Color(0.02, 0.05, 0.10, 0.95)
		_frame_sb.set_content_margin_all(3)
	_frame_sb.border_color = Color(col.r, col.g, col.b, 0.82)
	_frame_sb.set_border_width_all(frame_border_width)
	_frame_sb.set_corner_radius_all(frame_corner_radius)
	_frame.add_theme_stylebox_override("panel", _frame_sb)


func _refresh_visual(force_pose: String = "") -> void:
	_ensure_nodes()
	if _rect == null:
		return
	if _custom_texture != null:
		_rect.texture = _custom_texture
		return
	var pose := force_pose
	if pose == "":
		pose = "talk" if _talking else ("blink" if _blink_left > 0.0 else "idle")
	_rect.texture = AgentRoster.get_any_portrait_expression(resolve_character_id(), emotion, pose, _talk_step)
