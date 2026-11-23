extends PanelContainer
class_name PortInChatCard

signal port_in_requested(sector_idx: int, wave_idx: int, sector_name: String)
signal dismissed

@onready var alert_label: RichTextLabel = $Margin/HBox/VBox/AlertLabel
@onready var desc_label: Label = $Margin/HBox/VBox/DescLabel
@onready var port_in_btn: Button = $Margin/HBox/PortInBtn
@onready var later_btn: Button = get_node_or_null("Margin/HBox/LaterBtn")

var target_sector_idx: int = 0
var target_wave_idx: int = 0
var target_sector_name: String = "Task Sector"

func setup(sec_idx: int, wave_idx: int, sec_name: String, virus_name: String = "Trojan.EXE") -> void:
	target_sector_idx = sec_idx
	target_wave_idx = wave_idx
	target_sector_name = sec_name

	if alert_label:
		alert_label.text = "[color=#ff5566]⚠️ CYBER INTRUSION DETECTED![/color] [color=#ffdd44]%s[/color]" % sec_name.to_upper()
	if desc_label:
		desc_label.text = "Rogue entity %s active. IRIS requests emergency Port In." % virus_name

func _ready() -> void:
	if port_in_btn:
		port_in_btn.pressed.connect(_on_port_in_pressed)
		_style_port_in_btn(port_in_btn)
	if later_btn:
		later_btn.pressed.connect(_on_later_pressed)

func _style_port_in_btn(btn: Button) -> void:
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.3, 0.08, 0.12, 0.95)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = Color(1.8, 0.35, 0.45)
	sb.set_corner_radius_all(6)
	btn.add_theme_stylebox_override("normal", sb)

	var hsb = sb.duplicate()
	hsb.bg_color = Color(0.55, 0.15, 0.22, 0.95)
	hsb.border_color = Color.WHITE
	btn.add_theme_stylebox_override("hover", hsb)
	btn.add_theme_stylebox_override("pressed", hsb)

func _on_port_in_pressed() -> void:
	SoundManager.play_advance()
	port_in_requested.emit(target_sector_idx, target_wave_idx, target_sector_name)

func _on_later_pressed() -> void:
	SoundManager.play_confirm()
	Global.boost_sync(-0.5)
	dismissed.emit()
	queue_free()
