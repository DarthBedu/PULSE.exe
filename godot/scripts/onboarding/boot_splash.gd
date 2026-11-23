extends Control
class_name BootSplash

## Cinematic Terminal BIOS Boot Sequence for PULSE
signal boot_completed

@onready var bg: ColorRect = $Background
@onready var terminal_panel: PanelContainer = $TerminalPanel
@onready var terminal_text: Label = get_node_or_null("TerminalPanel/Margin/VBox/TerminalText") if get_node_or_null("TerminalPanel/Margin/VBox/TerminalText") else get_node_or_null("TerminalPanel/VBox/TerminalText")
@onready var cursor_label: Label = get_node_or_null("TerminalPanel/Margin/VBox/Cursor") if get_node_or_null("TerminalPanel/Margin/VBox/Cursor") else get_node_or_null("TerminalPanel/VBox/Cursor")
@onready var skip_btn: Button = $SkipButton

const BIOS_LOGS: Array[String] = [
	">> [BIOS] PULSE NEURAL KERNEL v3.8.4",
	">> CPU: TENSOR QUANTUM ENGINE @ 4.8 GHz ... [ OK ]",
	">> RAM: 1048576 KB ALLOCATED ... [ OK ]",
	">> GRID: 3x6 TENSOR BUS INITIALIZED ... [ OK ]",
	">> OFFLINE PET PROTOCOL: ACTIVE",
	">> OPERATOR PROFILE: [ NOT DETECTED ]",
	">> INITIATING EMERGENCE LINK..."
]

var log_index: int = 0
var is_skipping: bool = false

func _ready() -> void:
	visible = true
	modulate.a = 1.0
	terminal_panel.visible = true
	var em = get_node_or_null("EmergencePanel")
	if em: em.visible = false
	
	if skip_btn:
		skip_btn.pressed.connect(_on_skip_pressed)
	
	_style_ui()
	start_boot()

func start_boot() -> void:
	visible = true
	modulate.a = 1.0
	is_skipping = false
	log_index = 0
	if terminal_text:
		terminal_text.text = ""
	_print_next_log()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or (event is InputEventScreenTouch and event.pressed):
		_finish_boot()
		get_viewport().set_input_as_handled()

func _style_ui() -> void:
	var t_sb = StyleBoxFlat.new()
	t_sb.bg_color = Color(0.01, 0.02, 0.05, 0.95)
	t_sb.border_width_left = 2
	t_sb.border_width_top = 2
	t_sb.border_width_right = 2
	t_sb.border_width_bottom = 2
	t_sb.border_color = Color(0.15, 0.8, 1.0, 0.8)
	t_sb.corner_radius_top_left = 8
	t_sb.corner_radius_top_right = 8
	t_sb.corner_radius_bottom_right = 8
	t_sb.corner_radius_bottom_left = 8
	if terminal_panel:
		terminal_panel.add_theme_stylebox_override("panel", t_sb)

func _print_next_log() -> void:
	if is_skipping or not is_instance_valid(self):
		return
	if log_index < BIOS_LOGS.size():
		var line = BIOS_LOGS[log_index]
		log_index += 1
		if terminal_text:
			terminal_text.text += line + "\n"
		SoundManager.play_chirp(1.2 + log_index * 0.06)
		get_tree().create_timer(0.16).timeout.connect(_print_next_log)
	else:
		get_tree().create_timer(0.25).timeout.connect(_finish_boot)

func _on_skip_pressed() -> void:
	_finish_boot()

func _finish_boot() -> void:
	if is_skipping: return
	is_skipping = true
	SoundManager.play_confirm()
	var tw = create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.25)
	tw.finished.connect(func():
		visible = false
		boot_completed.emit()
	)
