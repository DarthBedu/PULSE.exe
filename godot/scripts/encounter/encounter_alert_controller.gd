extends Control
class_name EncounterAlertController

signal port_in_requested(sector_idx: int, wave_idx: int)
signal jack_in_requested(sector_idx: int, wave_idx: int) # legacy alias
signal dismissed

@onready var panel_container: PanelContainer = $CenterContainer/PanelContainer
@onready var sector_label: Label = $CenterContainer/PanelContainer/Margin/VBox/SectorLabel
@onready var desc_label: Label = $CenterContainer/PanelContainer/Margin/VBox/DescLabel
@onready var later_btn: Button = $CenterContainer/PanelContainer/Margin/VBox/ButtonsHBox/LaterBtn
@onready var jack_in_btn: Button = $CenterContainer/PanelContainer/Margin/VBox/ButtonsHBox/JackInBtn

var target_sector_idx: int = 0
var target_wave_idx: int = 0
var alert_pulse_tween: Tween = null

func _ready() -> void:
	visible = false
	SheetKit.dock_bottom(self)   # bottom sheet: PORT IN and LATER are under the thumb
	if later_btn:
		later_btn.pressed.connect(_on_later_pressed)
		_style_secondary_btn(later_btn)
	if jack_in_btn:
		jack_in_btn.pressed.connect(_on_jack_in_pressed)
		_style_jack_in_btn(jack_in_btn)

func trigger_alert(sector_idx: int = 0, wave_idx: int = 0, sector_name: String = "Task Sector") -> void:
	if not Global.encounters_enabled:
		return

	target_sector_idx = sector_idx
	target_wave_idx = wave_idx

	if sector_label:
		sector_label.text = "LOCATION: %s (WAVE %d)" % [sector_name.to_upper(), wave_idx + 1]
	if desc_label:
		var ag_name := Global.agent_name if Global.agent_name != "" else Global.persona_name
		desc_label.text = "Rogue viruses have infiltrated the sector nodes! %s requests an emergency Port In to purge the intrusion." % ag_name

	visible = true
	modulate.a = 0.0
	SoundManager.play_hit()

	if alert_pulse_tween:
		alert_pulse_tween.kill()

	var tween = create_tween().set_parallel(true)
	tween.tween_property(self, "modulate:a", 1.0, 0.2)
	if panel_container:
		var psz := panel_container.size if panel_container.size.x > 0.0 and panel_container.size.y > 0.0 else panel_container.get_combined_minimum_size()
		panel_container.pivot_offset = psz * 0.5
		panel_container.scale = Vector2(0.85, 0.85)
		tween.tween_property(panel_container, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# Flashing alarm pulse
	if panel_container:
		alert_pulse_tween = create_tween().set_loops()
		alert_pulse_tween.tween_property(panel_container, "modulate", Color(1.3, 0.8, 0.8), 0.5)
		alert_pulse_tween.tween_property(panel_container, "modulate", Color.WHITE, 0.5)

func close() -> void:
	if alert_pulse_tween:
		alert_pulse_tween.kill()
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.15)
	await tween.finished
	visible = false

func _style_jack_in_btn(btn: Button) -> void:
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.35, 0.08, 0.1, 0.95)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(1.8, 0.3, 0.4)
	sb.set_corner_radius_all(6)
	btn.add_theme_stylebox_override("normal", sb)

	var hsb = StyleBoxFlat.new()
	hsb.bg_color = Color(0.6, 0.15, 0.18, 0.95)
	hsb.border_width_left = 2
	hsb.border_width_top = 2
	hsb.border_width_right = 2
	hsb.border_width_bottom = 2
	hsb.border_color = Color.WHITE
	hsb.set_corner_radius_all(6)
	btn.add_theme_stylebox_override("hover", hsb)
	btn.add_theme_stylebox_override("pressed", hsb)

func _style_secondary_btn(btn: Button) -> void:
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.06, 0.08, 0.9)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = Color(0.5, 0.4, 0.45)
	sb.set_corner_radius_all(6)
	btn.add_theme_stylebox_override("normal", sb)

func _on_later_pressed() -> void:
	SoundManager.play_confirm()
	Global.boost_sync(-0.5) # small sync penalty for ignoring breach
	close()
	dismissed.emit()

func _on_jack_in_pressed() -> void:
	SoundManager.play_advance()
	close()
	port_in_requested.emit(target_sector_idx, target_wave_idx)
	jack_in_requested.emit(target_sector_idx, target_wave_idx)
