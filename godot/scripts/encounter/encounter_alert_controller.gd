extends Control
class_name EncounterAlertController

signal port_in_requested(sector_idx: int, wave_idx: int)
signal jack_in_requested(sector_idx: int, wave_idx: int) # legacy alias
signal dismissed

@onready var panel_container: PanelContainer = %PanelContainer
@onready var sector_label: Label = %SectorLabel
@onready var desc_label: Label = %DescLabel
@onready var later_btn: Button = %LaterBtn
@onready var jack_in_btn: Button = %JackInBtn

var target_sector_idx: int = 0
var target_wave_idx: int = 0
var _is_closing: bool = false
var alert_pulse_tween: Tween = null
var _close_tween: Tween = null

func _ready() -> void:
	visible = false
	if panel_container:
		panel_container.set_meta("tk_skip", true)
		panel_container.set_meta("modal_opaque", true)
	SheetKit.dock_bottom(self)   # bottom sheet: PORT IN and LATER are under the thumb
	if later_btn:
		later_btn.pressed.connect(_on_later_pressed)
	if jack_in_btn:
		jack_in_btn.pressed.connect(_on_jack_in_pressed)

func trigger_alert(sector_idx: int = 0, wave_idx: int = 0, sector_name: String = "Task Sector") -> void:
	if not Global.encounters_enabled:
		return
	_is_closing = false

	target_sector_idx = sector_idx
	target_wave_idx = wave_idx

	if sector_label:
		sector_label.text = "LOCATION: %s (WAVE %d)" % [sector_name.to_upper(), wave_idx + 1]
	if desc_label:
		var ag_name := Global.shown_agent_name()
		desc_label.text = "Rogue viruses have infiltrated the sector nodes! %s requests an emergency Port In to purge the intrusion." % ag_name

	visible = true
	modulate.a = 0.0
	SoundManager.play_hit()

	if _close_tween and _close_tween.is_valid():
		_close_tween.kill()
	_close_tween = null
	if alert_pulse_tween and alert_pulse_tween.is_valid():
		alert_pulse_tween.kill()
	alert_pulse_tween = null
	if panel_container:
		panel_container.modulate = Color.WHITE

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
	if alert_pulse_tween and alert_pulse_tween.is_valid():
		alert_pulse_tween.kill()
	alert_pulse_tween = null
	if _close_tween and _close_tween.is_valid():
		_close_tween.kill()
	_close_tween = create_tween()
	_close_tween.tween_property(self, "modulate:a", 0.0, 0.15)
	await _close_tween.finished
	if _is_closing:
		visible = false

func force_hide() -> void:
	_is_closing = false
	if alert_pulse_tween and alert_pulse_tween.is_valid():
		alert_pulse_tween.kill()
	alert_pulse_tween = null
	if _close_tween and _close_tween.is_valid():
		_close_tween.kill()
	_close_tween = null
	visible = false
	modulate.a = 1.0
	if panel_container:
		panel_container.modulate = Color.WHITE
		panel_container.scale = Vector2.ONE

func _on_later_pressed() -> void:
	if _is_closing:
		return
	_is_closing = true
	SoundManager.play_confirm()
	Global.boost_sync(-0.5) # small sync penalty for ignoring breach
	close()
	dismissed.emit()

func _on_jack_in_pressed() -> void:
	if _is_closing:
		return
	_is_closing = true
	SoundManager.play_advance()
	close()
	port_in_requested.emit(target_sector_idx, target_wave_idx)
	jack_in_requested.emit(target_sector_idx, target_wave_idx)
