extends Panel
class_name BattleTuningPanel

## Debug TUNING panel for Tensor Grid: pace, player, enemy and per-enemy-type settings, camera info,
## hit log, and a screen recorder with slow-motion replay. Built in code so it needs no scene file.
## Values live in BattleTuning. Changes apply at once (enemy HP and per-type values apply on the next spawn: use RESTART).

signal closed
signal restart_requested
signal camera_editor_requested

var arena: Node = null
var recorder: BattleRecorder = null

var _tabs: TabContainer
var _toast: Label
var _sliders: Dictionary = {}          # key -> HSlider
var _value_labels: Dictionary = {}     # key -> Label
var _pierce_check: CheckButton
var _type_opt: OptionButton
var _type_box: VBoxContainer
var _cam_label: Label
var _log_text: RichTextLabel
var _rec_check: CheckButton
var _rec_info: Label
var _was_paused: bool = false

# replay
var _replay: Panel
var _replay_img: TextureRect
var _replay_slider: HSlider
var _replay_label: Label
var _replay_events: Label
var _replay_playing: bool = false
var _replay_speed: float = 1.0
var _replay_pos_ms: float = 0.0
var _replay_idx: int = -1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.04, 0.09, 0.97)
	sb.border_color = Color(0.2, 0.8, 1.0, 0.9)
	sb.set_border_width_all(2)
	add_theme_stylebox_override("panel", sb)
	_build()

func _build() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	margin.add_child(root)

	var head := HBoxContainer.new()
	root.add_child(head)
	var title := Label.new()
	title.text = "TUNING"
	title.add_theme_font_size_override("font_size", 22)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(_btn("RESTART", func(): restart_requested.emit(), 96))
	head.add_child(_btn("CLOSE", func(): close(), 80))

	_toast = Label.new()
	_toast.text = "Changes apply at once. Enemy HP and per-type values apply on RESTART."
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast.add_theme_font_size_override("font_size", 12)
	_toast.modulate = Color(0.7, 0.9, 1.0)
	root.add_child(_toast)

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_tabs)
	_build_pace_tab()
	_build_enemy_tab()
	_build_types_tab()
	_build_camera_tab()
	_build_log_tab()

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 6)
	root.add_child(foot)
	foot.add_child(_btn("COPY SETTINGS", _on_copy_settings, 0, true))
	foot.add_child(_btn("PASTE", _on_paste_settings, 80))
	foot.add_child(_btn("RESET ALL", _on_reset_all, 96))

	_build_replay()

func _btn(text: String, cb: Callable, min_w: int = 0, expand: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, 44)
	if expand:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(cb)
	return b

func _scroll_tab(tab_name: String) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name = tab_name
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tabs.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 4)
	sc.add_child(v)
	return v

func _header(parent: Control, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 14)
	l.modulate = Color(1.0, 0.85, 0.3)
	parent.add_child(l)

func _add_setting(parent: Control, key: String) -> void:
	var d: Array = BattleTuning.DEFS[key]
	var lab := Label.new()
	lab.text = str(d[4])
	lab.add_theme_font_size_override("font_size", 12)
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(lab)
	var row := HBoxContainer.new()
	parent.add_child(row)
	var s := HSlider.new()
	s.min_value = float(d[1])
	s.max_value = float(d[2])
	s.step = float(d[3])
	s.value = BattleTuning.get_f(key)
	s.custom_minimum_size = Vector2(0, 34)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(s)
	var v := Label.new()
	v.custom_minimum_size = Vector2(54, 0)
	v.text = _fmt(s.value, float(d[3]))
	row.add_child(v)
	_sliders[key] = s
	_value_labels[key] = v
	s.value_changed.connect(func(val: float):
		var out = int(round(val)) if key == "enemy_cap" else val
		BattleTuning.set_value(key, out)
		v.text = _fmt(val, float(d[3]))
		_apply_live()
	)

func _fmt(v: float, step: float) -> String:
	if step >= 1.0:
		return "%d" % int(round(v))
	if step >= 0.1:
		return "%.1f" % v
	return "%.2f" % v

func _build_pace_tab() -> void:
	var v := _scroll_tab("PACE")
	_header(v, "PACE")
	for k in BattleTuning.DEFS.keys():
		if BattleTuning.DEFS[k][5] == "PACE":
			_add_setting(v, k)
	_header(v, "PLAYER")
	for k in BattleTuning.DEFS.keys():
		if BattleTuning.DEFS[k][5] == "PLAYER":
			_add_setting(v, k)
	_pierce_check = CheckButton.new()
	_pierce_check.text = "Charged shot hits every enemy in the lane"
	_pierce_check.button_pressed = BattleTuning.get_b("charged_pierce")
	_pierce_check.toggled.connect(func(on: bool): BattleTuning.set_value("charged_pierce", on))
	v.add_child(_pierce_check)

func _build_enemy_tab() -> void:
	var v := _scroll_tab("ENEMY")
	_header(v, "ALL ENEMIES")
	for k in BattleTuning.DEFS.keys():
		if BattleTuning.DEFS[k][5] == "ENEMY":
			_add_setting(v, k)

func _build_types_tab() -> void:
	var v := _scroll_tab("TYPES")
	_header(v, "ONE ENEMY TYPE (exact values, applied on RESTART)")
	_type_opt = OptionButton.new()
	_type_opt.custom_minimum_size = Vector2(0, 44)
	var ids: Array = VirusDatabase.TYPES.keys()
	ids.sort()
	for id in ids:
		_type_opt.add_item(str(id))
	_type_opt.item_selected.connect(func(_i: int): _rebuild_type_fields())
	v.add_child(_type_opt)
	_type_box = VBoxContainer.new()
	_type_box.add_theme_constant_override("separation", 4)
	v.add_child(_type_box)
	_rebuild_type_fields()

func _type_base_value(vdata: Dictionary, field: String) -> float:
	match field:
		"hp": return float(vdata.get("hp", 40))
		"dmg": return float(vdata.get("dmg", 10))
		"fire_interval": return float(vdata.get("fire", 2.6))
		"move_interval": return float(vdata.get("move", 2.0))
		"telegraph_dur": return float(vdata.get("tele_sec", vdata.get("telegraph", 1.3)))
		_: return float(vdata.get(field, 0.0))

func _rebuild_type_fields() -> void:
	for c in _type_box.get_children():
		c.queue_free()
	if _type_opt.item_count == 0:
		return
	var id: String = _type_opt.get_item_text(_type_opt.selected)
	var vdata: Dictionary = VirusDatabase.get_virus(id)
	var o: Dictionary = BattleTuning.enemy_overrides.get(id, {})
	var info := Label.new()
	info.text = "%s  | tele: %s  weak: %s  resist: %s" % [str(vdata.get("name", id)), str(vdata.get("tele_type", "STRIKE")), str(vdata.get("weak", "-")), str(vdata.get("resist", "-"))]
	info.add_theme_font_size_override("font_size", 12)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_type_box.add_child(info)
	for field in BattleTuning.ENEMY_FIELDS.keys():
		var f: Array = BattleTuning.ENEMY_FIELDS[field]
		var base := _type_base_value(vdata, field)
		var cur: float = float(o.get(field, base))
		var lab := Label.new()
		lab.text = "%s   (default %s)" % [str(f[3]), _fmt(base, float(f[2]))]
		lab.add_theme_font_size_override("font_size", 12)
		_type_box.add_child(lab)
		var row := HBoxContainer.new()
		_type_box.add_child(row)
		var s := HSlider.new()
		s.min_value = float(f[0])
		s.max_value = float(f[1])
		s.step = float(f[2])
		s.value = cur
		s.custom_minimum_size = Vector2(0, 34)
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(s)
		var vl := Label.new()
		vl.custom_minimum_size = Vector2(54, 0)
		vl.text = _fmt(cur, float(f[2]))
		vl.modulate = Color(1.0, 0.85, 0.3) if o.has(field) else Color.WHITE
		row.add_child(vl)
		var rb := Button.new()
		rb.text = "x"
		rb.custom_minimum_size = Vector2(40, 34)
		row.add_child(rb)
		s.value_changed.connect(func(val: float):
			BattleTuning.set_enemy_field(id, field, val)
			vl.text = _fmt(val, float(f[2]))
			vl.modulate = Color(1.0, 0.85, 0.3)
		)
		rb.pressed.connect(func():
			BattleTuning.clear_enemy_field(id, field)
			_rebuild_type_fields()
		)

func _build_camera_tab() -> void:
	var v := _scroll_tab("CAMERA")
	_header(v, "CAMERA")
	_cam_label = Label.new()
	_cam_label.add_theme_font_size_override("font_size", 12)
	_cam_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_cam_label)
	v.add_child(_btn("OPEN CAMERA EDITOR", func(): camera_editor_requested.emit(), 0, true))
	v.add_child(_btn("COPY CAMERA", func():
		DisplayServer.clipboard_set(JSON.stringify(_camera_dict(), "  "))
		_say("Camera copied."), 0, true))
	var hint := Label.new()
	hint.text = "COPY SETTINGS (bottom) also includes the camera, the grid size and the enemies in this fight."
	hint.add_theme_font_size_override("font_size", 12)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(hint)

func _build_log_tab() -> void:
	var v := _scroll_tab("LOG")
	_header(v, "HIT LOG")
	var r1 := HBoxContainer.new()
	v.add_child(r1)
	r1.add_child(_btn("COPY LOG", func():
		DisplayServer.clipboard_set(BattleTuning.events_to_text())
		_say("Hit log copied (%d lines)." % BattleTuning.events.size()), 0, true))
	r1.add_child(_btn("REFRESH", func(): _refresh_log(), 90))
	r1.add_child(_btn("CLEAR", func():
		BattleTuning.clear_events()
		_refresh_log(), 80))
	_log_text = RichTextLabel.new()
	_log_text.fit_content = true
	_log_text.scroll_active = false
	_log_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log_text.add_theme_font_size_override("normal_font_size", 11)
	v.add_child(_log_text)
	_header(v, "SCREEN RECORDER (last 60 seconds)")
	_rec_check = CheckButton.new()
	_rec_check.text = "Record the fight"
	_rec_check.toggled.connect(func(on: bool):
		if recorder:
			recorder.set_enabled(on)
		_update_rec_info())
	v.add_child(_rec_check)
	_rec_info = Label.new()
	_rec_info.add_theme_font_size_override("font_size", 12)
	v.add_child(_rec_info)
	var r2 := HBoxContainer.new()
	v.add_child(r2)
	r2.add_child(_btn("PLAY REPLAY", _open_replay, 0, true))
	r2.add_child(_btn("CLEAR VIDEO", func():
		if recorder:
			recorder.clear()
		_update_rec_info(), 110))

func _say(text: String) -> void:
	_toast.text = text

# --- open / close ---------------------------------------------------------------------------------

func open() -> void:
	visible = true
	if arena and is_instance_valid(arena):
		_was_paused = bool(arena.is_paused)
		arena.set_paused(true)
	for k in _sliders.keys():
		var s: HSlider = _sliders[k]
		s.set_value_no_signal(BattleTuning.get_f(k))
		_value_labels[k].text = _fmt(s.value, s.step)
	_pierce_check.set_pressed_no_signal(BattleTuning.get_b("charged_pierce"))
	_rebuild_type_fields()
	_refresh_camera()
	_refresh_log()
	if recorder:
		_rec_check.set_pressed_no_signal(recorder.enabled)
	_update_rec_info()

func close() -> void:
	_replay.visible = false
	_replay_playing = false
	visible = false
	if arena and is_instance_valid(arena) and not _was_paused:
		arena.set_paused(false)
	closed.emit()

func _apply_live() -> void:
	if arena and is_instance_valid(arena) and arena.has_method("apply_tuning"):
		arena.apply_tuning()

# --- settings text ----------------------------------------------------------------------------------

func _camera_dict() -> Dictionary:
	var out := {}
	if arena and is_instance_valid(arena) and arena.has_method("get_camera_state"):
		var st: Dictionary = arena.get_camera_state()
		var p: Vector3 = st.get("pos", Vector3.ZERO)
		var r: Vector3 = st.get("rot", Vector3.ZERO)
		out = {"pos": [snappedf(p.x, 0.001), snappedf(p.y, 0.001), snappedf(p.z, 0.001)],
			"rot": [snappedf(r.x, 0.01), snappedf(r.y, 0.01), snappedf(r.z, 0.01)],
			"fov": snappedf(float(st.get("fov", 62.0)), 0.1), "manual": bool(st.get("manual", false))}
	return out

func _level_dict() -> Dictionary:
	var out := {}
	if arena and is_instance_valid(arena):
		out["lanes"] = arena.lanes
		out["rows"] = arena.rows
		var list: Array = []
		for e in arena.enemies:
			list.append([str(e["id"]), int(e["row"]), int(e["col"]), int(e["max_hp"])])
		out["enemies_in_fight"] = list
		var cfg: Dictionary = arena.current_config
		for k in ["sector_id", "sector", "level", "wave", "name"]:
			if cfg.has(k):
				out["config_" + k] = str(cfg[k])
	return out

func _on_copy_settings() -> void:
	var extra := {"camera": _camera_dict(), "level": _level_dict()}
	DisplayServer.clipboard_set(BattleTuning.to_text(extra))
	_say("Settings copied. Paste them into a note to keep them.")

func _on_paste_settings() -> void:
	var extra := {}
	var err := BattleTuning.from_text(DisplayServer.clipboard_get(), extra)
	if err != "":
		_say(err)
		return
	var cam = extra.get("camera", {})
	if typeof(cam) == TYPE_DICTIONARY and cam.has("pos") and cam.has("rot") and arena and is_instance_valid(arena):
		var p: Array = cam["pos"]
		var r: Array = cam["rot"]
		if p.size() == 3 and r.size() == 3:
			arena.set_manual_camera(Vector3(p[0], p[1], p[2]), Vector3(r[0], r[1], r[2]), float(cam.get("fov", 62.0)))
	open()
	_apply_live()
	_say("Settings pasted. Press RESTART to apply enemy values.")

func _on_reset_all() -> void:
	BattleTuning.reset_values()
	BattleTuning.save()
	open()
	_apply_live()
	_say("All tuning values are back to the defaults.")

func _refresh_camera() -> void:
	var c := _camera_dict()
	if c.is_empty():
		_cam_label.text = "No camera info."
		return
	_cam_label.text = "pos %s\nrot %s\nfov %s   manual: %s" % [str(c["pos"]), str(c["rot"]), str(c["fov"]), str(c["manual"])]

func _refresh_log() -> void:
	var lines := BattleTuning.events_to_text().split("\n")
	var start := maxi(0, lines.size() - 60)
	_log_text.text = "\n".join(lines.slice(start))

func _update_rec_info() -> void:
	if recorder == null:
		_rec_info.text = "No recorder."
		return
	_rec_info.text = "%d frames, %.1f sec, about %d KB. %s" % [recorder.frames.size(), recorder.duration_sec(), recorder.approx_memory_kb(), "RECORDING" if recorder.enabled else "stopped"]

# --- replay -----------------------------------------------------------------------------------------

func _build_replay() -> void:
	_replay = Panel.new()
	_replay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_replay.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.0, 0.0, 0.0, 1.0)
	_replay.add_theme_stylebox_override("panel", sb)
	add_child(_replay)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 6)
	_replay.add_child(v)
	_replay_img = TextureRect.new()
	_replay_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_replay_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_replay_img.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_replay_img)
	_replay_events = Label.new()
	_replay_events.add_theme_font_size_override("font_size", 12)
	_replay_events.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_replay_events.custom_minimum_size = Vector2(0, 56)
	v.add_child(_replay_events)
	_replay_slider = HSlider.new()
	_replay_slider.custom_minimum_size = Vector2(0, 36)
	_replay_slider.step = 1.0
	_replay_slider.value_changed.connect(func(val: float):
		if _replay_slider.has_meta("dragging_internal"):
			return
		_seek(val))
	v.add_child(_replay_slider)
	_replay_label = Label.new()
	_replay_label.add_theme_font_size_override("font_size", 12)
	v.add_child(_replay_label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	v.add_child(row)
	row.add_child(_btn("PLAY / PAUSE", func(): _replay_playing = not _replay_playing, 0, true))
	row.add_child(_btn("-0.5s", func(): _seek_ms(-500.0), 64))
	row.add_child(_btn("+0.5s", func(): _seek_ms(500.0), 64))
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 6)
	v.add_child(row2)
	for sp in [0.1, 0.25, 0.5, 1.0]:
		row2.add_child(_btn("%sx" % str(sp), func(): _replay_speed = sp, 0, true))
	row2.add_child(_btn("CLOSE", func():
		_replay.visible = false
		_replay_playing = false, 80))

func _open_replay() -> void:
	if recorder == null or recorder.frames.size() < 2:
		_say("Nothing recorded yet. Turn on 'Record the fight', play a fight, then come back.")
		return
	_replay.visible = true
	_replay_slider.min_value = 0
	_replay_slider.max_value = recorder.frames.size() - 1
	_replay_pos_ms = 0.0
	_replay_idx = -1
	_replay_playing = true
	_replay_speed = 0.5
	_show_frame(0)

func _seek(idx_f: float) -> void:
	var i := clampi(int(idx_f), 0, recorder.frames.size() - 1)
	_replay_pos_ms = float(int(recorder.frames[i]["t"]) - int(recorder.frames[0]["t"]))
	_show_frame(i)

func _seek_ms(d: float) -> void:
	if recorder == null or recorder.frames.is_empty():
		return
	var total: float = float(int(recorder.frames[recorder.frames.size() - 1]["t"]) - int(recorder.frames[0]["t"]))
	_replay_pos_ms = clampf(_replay_pos_ms + d, 0.0, total)
	_show_frame(_frame_at(_replay_pos_ms))

func _frame_at(pos_ms: float) -> int:
	var t0: int = int(recorder.frames[0]["t"])
	var i := maxi(_replay_idx, 0)
	if i >= recorder.frames.size() or float(int(recorder.frames[i]["t"]) - t0) > pos_ms:
		i = 0
	while i + 1 < recorder.frames.size() and float(int(recorder.frames[i + 1]["t"]) - t0) <= pos_ms:
		i += 1
	return i

func _show_frame(i: int) -> void:
	if recorder == null or i < 0 or i >= recorder.frames.size():
		return
	_replay_idx = i
	var img := recorder.frame_image(i)
	if img:
		_replay_img.texture = ImageTexture.create_from_image(img)
	_replay_slider.set_meta("dragging_internal", true)
	_replay_slider.set_value_no_signal(i)
	_replay_slider.remove_meta("dragging_internal")
	var t_abs: int = int(recorder.frames[i]["t"])
	_replay_label.text = "frame %d / %d   %.1f s   speed %sx" % [i + 1, recorder.frames.size(), _replay_pos_ms / 1000.0, str(_replay_speed)]
	var near: PackedStringArray = []
	for ev in BattleTuning.events:
		var dt: int = int(ev["t"]) - t_abs
		if dt > -700 and dt <= 300:
			near.append("%s %s" % [str(ev["kind"]), str(ev["text"])])
	_replay_events.text = "\n".join(near.slice(maxi(0, near.size() - 3)))

func _process(delta: float) -> void:
	if not visible:
		return
	if _replay.visible and _replay_playing and recorder and recorder.frames.size() > 1:
		var real_delta: float = delta / maxf(Engine.time_scale, 0.05)
		_replay_pos_ms += real_delta * 1000.0 * _replay_speed
		var total: float = float(int(recorder.frames[recorder.frames.size() - 1]["t"]) - int(recorder.frames[0]["t"]))
		if _replay_pos_ms >= total:
			_replay_pos_ms = total
			_replay_playing = false
		var i := _frame_at(_replay_pos_ms)
		if i != _replay_idx:
			_show_frame(i)
	elif _tabs.current_tab == 4 and recorder:
		_update_rec_info()
