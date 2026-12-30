extends Label3D
class_name NetQuestMarker

## 3D quest status indicator (! / ? / ...) above a talkable Net NPC.

var _npc_id: String = ""
var _base_y: float = 1.5
var _t: float = 0.0
var _active: bool = false
var _marker_text: String = ""
var _marker_color: Color = Color(1.0, 0.85, 0.2)

func setup(npc_id: String, y_offset: float = 1.55) -> void:
	_npc_id = npc_id
	_base_y = y_offset
	visible = false
	position = Vector3(0.0, _base_y, 0.0)
	if not QuestManager.quest_changed.is_connected(_on_refresh):
		QuestManager.quest_changed.connect(_on_refresh)
	if not QuestManager.quest_completed.is_connected(_on_refresh):
		QuestManager.quest_completed.connect(_on_refresh)
	if not StoryManager.subchapter_cleared.is_connected(_on_sub_refresh):
		StoryManager.subchapter_cleared.connect(_on_sub_refresh)
	if not DialogueManager.dialogue_finished.is_connected(_on_dialogue_refresh):
		DialogueManager.dialogue_finished.connect(_on_dialogue_refresh)
	refresh()

func is_marker_active() -> bool:
	return _active and _marker_text != ""

func get_marker_text() -> String:
	return _marker_text

func get_marker_color() -> Color:
	return _marker_color

func get_marker_world_pos() -> Vector3:
	return global_position + Vector3(0.0, sin(_t * 4.2) * 0.06, 0.0)

func _on_refresh(_qid: String = "") -> void:
	refresh()

func _on_sub_refresh(_ch: int, _sub: int) -> void:
	refresh()

func _on_dialogue_refresh(_id: String = "") -> void:
	call_deferred("refresh")

func refresh() -> void:
	var story_mark: String = NetStoryWayfinder.get_npc_story_marker(_npc_id)
	var marker: String = story_mark
	var col: Color
	if story_mark != "":
		col = Color(1.0, 0.88, 0.30)
	else:
		var st: Dictionary = QuestManager.get_npc_quest_status(_npc_id)
		marker = str(st.get("marker", ""))
		if marker == "" or marker == "..." or marker == "…":
			_active = false
			_marker_text = ""
			visible = false
			return
		match marker:
			"!":
				col = Color(1.0, 0.85, 0.2)
			"?":
				col = Color(0.3, 1.0, 0.55)
			_:
				col = Color(0.7, 0.78, 0.88)
	_active = true
	_marker_text = marker
	_marker_color = col
	visible = false

func _process(delta: float) -> void:
	if _active:
		_t += delta
