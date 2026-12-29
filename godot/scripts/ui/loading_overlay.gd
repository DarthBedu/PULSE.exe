class_name LoadingOverlay
extends CanvasLayer
## Full-screen "working..." screen so slow changes (like a theme switch or boot/update) do not look like lag or black screen.
## Types out random program-like lines while a progress bar fills.
## Use: LoadingOverlay.run(self, "APPLYING THEME", func(): Global.set_theme(id))
## Or manual:
##   var ov = LoadingOverlay.show_screen(host, "CHECKING FOR UPDATES...")
##   ov.set_status("Downloading update...")
##   ov.set_progress(0.5)
##   ov.close()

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

const SCENE_PATH := "res://scenes/ui/loading_overlay.tscn"

static var _active: LoadingOverlay = null

@onready var _root: Control = %Root
@onready var _log: RichTextLabel = %Log
@onready var _bar: ColorRect = %Bar
@onready var _bar_bg: ColorRect = %BarBg
@onready var _title: Label = %Title
@onready var _status_lbl: Label = %StatusLabel
var _t: float = 0.0
var _next_line: float = 0.0
var _progress: float = 0.0
var _target: float = 0.12
var _lines_used: Array[String] = []
var _alive: bool = true
var _manual_mode: bool = false

## Shows the overlay, runs `work` after it has painted, keeps it up for at least `min_secs`.
static func run(host: Node, title: String, work: Callable, min_secs: float = 1.1) -> void:
	if _active != null and is_instance_valid(_active):
		work.call()
		return
	var ov := show_screen(host, title)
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
	ov.close()

## Spawns a persistent LoadingOverlay managed manually by caller.
static func show_screen(host: Node, title: String = "INITIALIZING SYSTEM...") -> LoadingOverlay:
	if _active != null and is_instance_valid(_active):
		_active.set_title(title)
		return _active
	var scene := load(SCENE_PATH) as PackedScene
	var ov := scene.instantiate() as LoadingOverlay
	_active = ov
	host.get_tree().root.add_child(ov)
	ov.set_title(title)
	return ov

func _ready() -> void:
	if _log:
		_log.text = ""
	if _bar and _bar_bg:
		_bar.size.x = _bar_bg.size.x * _progress
	if _root:
		_root.modulate.a = 1.0

static func get_active() -> LoadingOverlay:
	if _active != null and is_instance_valid(_active):
		return _active
	return null

func set_title(t: String) -> void:
	if _title:
		_title.text = t

func set_status(s: String) -> void:
	if _status_lbl:
		_status_lbl.text = s
		_status_lbl.visible = (s != "")

func set_progress(pct: float) -> void:
	_manual_mode = true
	_target = clampf(pct, 0.0, 1.0)
	_progress = _target
	if _bar and _bar_bg:
		_bar.size.x = _bar_bg.size.x * _progress

func add_log_line(line: String) -> void:
	_lines_used.append(line)
	if _lines_used.size() > 14:
		_lines_used.pop_front()
	if _log:
		_log.text = "\n".join(_lines_used)

func close() -> void:
	_close()

func _process(delta: float) -> void:
	if not _alive or _log == null:
		return
	_t += delta
	if not _manual_mode:
		_progress = move_toward(_progress, _target, delta * 0.9)
	if _bar and _bar_bg:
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
	var root := _root if _root else get_child(0)
	if not root:
		if _active == self:
			_active = null
		queue_free()
		return
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(root, "modulate:a", 0.0, 0.2)
	tw.tween_callback(func():
		if _active == self:
			_active = null
		queue_free())
