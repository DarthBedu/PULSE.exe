class_name LoadingOverlay
extends CanvasLayer
## Full-screen "working..." screen so slow changes (like a theme switch) do not look like lag.
## Types out random program-like lines while a progress bar fills.
## Use: LoadingOverlay.run(self, "APPLYING THEME", func(): Global.set_theme(id))

const LINES: Array[String] = [
	"> mounting pulse core...",
	"> compiling tensor shaders [ok]",
	"> warming synapse cache",
	"> resolving palette nodes",
	"> rebinding 214 panels",
	"> flushing stylebox pool",
	"> syncing agent profile",
	"> calibrating parry window",
	"> decrypting memory scraps",
	"> allocating glow buffers",
	"> patching ui kernel v2.4",
	"> reticle link: stable",
	"> handshake with arena... done",
	"> optimizing pixel grid",
	"> checksum 0x%X ok",
	"> indexing chip loadouts",
	"> defragmenting snack inventory",
	"> tuning idle sway",
	"> verifying operator id",
	"> spinning up motes",
]

static var _active: LoadingOverlay = null

var _log: RichTextLabel
var _bar: ColorRect
var _bar_bg: ColorRect
var _title: Label
var _t: float = 0.0
var _next_line: float = 0.0
var _progress: float = 0.0
var _target: float = 0.12
var _lines_used: Array[String] = []
var _alive: bool = true

## Shows the overlay, runs `work` after it has painted, keeps it up for at least `min_secs`.
static func run(host: Node, title: String, work: Callable, min_secs: float = 1.1) -> void:
	if _active != null and is_instance_valid(_active):
		work.call()
		return
	var ov := LoadingOverlay.new()
	ov.layer = 120
	_active = ov
	host.get_tree().root.add_child(ov)
	ov._build(title)
	await host.get_tree().process_frame
	await host.get_tree().process_frame
	await host.get_tree().process_frame
	ov._target = 0.55
	work.call()
	ov._target = 0.9
	var t0 := Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - t0) / 1000.0 < min_secs:
		await host.get_tree().process_frame
	ov._target = 1.0
	await host.get_tree().create_timer(0.25).timeout
	ov._close()

func _build(title: String) -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP   # block taps while loading
	add_child(root)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.03, 0.07, 0.94)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 48
	box.offset_right = -48
	box.offset_top = 300
	box.offset_bottom = -300
	box.add_theme_constant_override("separation", 22)
	root.add_child(box)
	_title = Label.new()
	_title.text = title
	_title.add_theme_font_size_override("font_size", 34)
	_title.add_theme_color_override("font_color", Color(0.0, 0.94, 1.0))
	box.add_child(_title)
	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.scroll_active = false
	_log.fit_content = false
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log.add_theme_font_size_override("normal_font_size", 26)
	_log.add_theme_color_override("default_color", Color(0.55, 1.0, 0.85))
	box.add_child(_log)
	_bar_bg = ColorRect.new()
	_bar_bg.color = Color(1, 1, 1, 0.10)
	_bar_bg.custom_minimum_size = Vector2(0, 14)
	box.add_child(_bar_bg)
	_bar = ColorRect.new()
	_bar.color = Color(0.0, 0.94, 1.0)
	_bar.size = Vector2(0, 14)
	_bar_bg.add_child(_bar)
	root.modulate.a = 1.0   # fully visible at once: the slow work freezes the next frames

func _process(delta: float) -> void:
	if not _alive or _log == null:
		return
	_t += delta
	_progress = move_toward(_progress, _target, delta * 0.9)
	_bar.size.x = _bar_bg.size.x * _progress
	if _t >= _next_line:
		_next_line = _t + randf_range(0.08, 0.24)
		var line: String = LINES[randi() % LINES.size()]
		if "%X" in line:
			line = line % randi()
		_lines_used.append(line)
		if _lines_used.size() > 14:
			_lines_used.pop_front()
		var cursor := "[color=#00f0ff]_[/color]" if int(_t * 4.0) % 2 == 0 else " "
		_log.text = "\n".join(_lines_used) + "\n" + cursor

func _close() -> void:
	_alive = false
	var root := get_child(0)
	var tw := create_tween()
	tw.tween_property(root, "modulate:a", 0.0, 0.18)
	tw.tween_callback(func():
		if _active == self:
			_active = null
		queue_free())
