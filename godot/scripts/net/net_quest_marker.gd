extends Label3D
class_name NetQuestMarker

## 3D quest status indicator (! / ? / ...) above a talkable Net NPC.

var _npc_id: String = ""
var _base_y: float = 1.5
var _t: float = 0.0
var _plate: Node3D = null

func setup(npc_id: String, y_offset: float = 1.55) -> void:
	_npc_id = npc_id
	_base_y = y_offset
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true
	render_priority = 12
	font_size = 30
	outline_size = 5
	outline_modulate = NetPalette.OUTLINE
	position = Vector3(0.0, _base_y, 0.0)
	if _plate == null:
		_plate = NetChatterBus.create_framed_plate(self, Color(1.0, 0.85, 0.2), 9, 10)
		var b_mi := _plate.get_node_or_null("Border") as MeshInstance3D
		var f_mi := _plate.get_node_or_null("Fill") as MeshInstance3D
		if b_mi and b_mi.mesh is QuadMesh:
			(b_mi.mesh as QuadMesh).size = Vector2(0.26, 0.26)
		if f_mi and f_mi.mesh is QuadMesh:
			(f_mi.mesh as QuadMesh).size = Vector2(0.22, 0.22)
	if not QuestManager.quest_changed.is_connected(_on_refresh):
		QuestManager.quest_changed.connect(_on_refresh)
	if not QuestManager.quest_completed.is_connected(_on_refresh):
		QuestManager.quest_completed.connect(_on_refresh)
	if not StoryManager.subchapter_cleared.is_connected(_on_sub_refresh):
		StoryManager.subchapter_cleared.connect(_on_sub_refresh)
	if not DialogueManager.dialogue_finished.is_connected(_on_dialogue_refresh):
		DialogueManager.dialogue_finished.connect(_on_dialogue_refresh)
	refresh()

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
			visible = false
			return
		match marker:
			"!":
				col = Color(1.0, 0.85, 0.2)
			"?":
				col = Color(0.3, 1.0, 0.55)
			_:
				col = Color(0.7, 0.78, 0.88)
	visible = true
	text = marker
	modulate = col
	if _plate:
		var b_mi := _plate.get_node_or_null("Border") as MeshInstance3D
		if b_mi and b_mi.material_override is StandardMaterial3D:
			(b_mi.material_override as StandardMaterial3D).albedo_color = Color(col.r, col.g, col.b, 0.92)

func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	position.y = _base_y + sin(_t * 4.2) * 0.07
	var parent_speaking := false
	var par := get_parent()
	if par != null and par.has_method("get_active_chatter"):
		parent_speaking = str(par.call("get_active_chatter")) != ""
	var cam := get_viewport().get_camera_3d()
	if cam != null and not cam.is_position_behind(global_position):
		var vp_h: float = maxf(1.0, float(get_viewport().size.y))
		var sy: float = cam.unproject_position(global_position).y
		var under_topbar: bool = (sy / vp_h) < 0.092
		var hide_marker: bool = under_topbar or parent_speaking
		modulate.a = 0.0 if hide_marker else 1.0
		if _plate:
			_plate.visible = not hide_marker
