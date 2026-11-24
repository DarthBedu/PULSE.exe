extends Control
class_name PortInOverlay

## Cyber-Transition Sequence Manager (Port In / Port Out)
signal port_in_completed
signal port_out_completed

@onready var backdrop: ColorRect = $Backdrop
@onready var scanline_panel: Control = $Scanlines
@onready var banner_panel: PanelContainer = $CenterContainer/BannerPanel
@onready var title_label: Label = $CenterContainer/BannerPanel/Margin/VBox/TitleLabel
@onready var sector_label: Label = $CenterContainer/BannerPanel/Margin/VBox/SectorLabel
@onready var status_label: Label = $CenterContainer/BannerPanel/Margin/VBox/StatusLabel

var is_animating: bool = false

func _ready() -> void:
	visible = false
	modulate.a = 0.0
	Global.theme_changed.connect(_apply_theme)
	_apply_theme(Global.theme_id)

func _apply_theme(_theme_id: String = "") -> void:
	if not banner_panel:
		return
	var th: Dictionary = Global.get_current_theme()
	var pri: Color = th.get("primary", Color(0.2, 0.85, 1.0))
	var bg: Color = th.get("bg", Color(0.04, 0.08, 0.16))
	var sb := ThemeKit.unwrap(banner_panel.get_theme_stylebox("panel"))
	if sb is StyleBoxFlat:
		var dup := sb.duplicate() as StyleBoxFlat
		dup.bg_color = bg.lerp(Color(0.01, 0.02, 0.05), 0.3)
		dup.border_color = pri
		banner_panel.add_theme_stylebox_override("panel", dup)

func _center_banner_pivot() -> void:
	if not banner_panel:
		return
	var bsz := banner_panel.size if banner_panel.size.x > 0.0 and banner_panel.size.y > 0.0 else banner_panel.get_combined_minimum_size()
	banner_panel.pivot_offset = bsz * 0.5

func play_port_in(sector_name: String = "Task Sector", on_midpoint: Callable = Callable(), on_complete: Callable = Callable()) -> void:
	if is_animating:
		return
	is_animating = true
	_apply_theme(Global.theme_id)
	visible = true
	modulate.a = 1.0

	title_label.text = "⚡ CYBERSPACE LINK INITIATED"
	sector_label.text = "CONNECTING TO: %s" % sector_name.to_upper()
	status_label.text = "TRANSMITTING AVATAR DATA..."
	status_label.modulate = Color(0.85, 0.95, 1.0, 1.0)

	if backdrop:
		backdrop.color = Color(0.02, 0.05, 0.1, 0.0)
	if banner_panel:
		_center_banner_pivot()
		banner_panel.scale = Vector2(0.8, 0.8)
		banner_panel.modulate.a = 0.0

	SoundManager.play_port_in()

	# Phase 1: Cyber blackout & warp scanlines
	var tween = create_tween().set_parallel(true)
	tween.tween_property(backdrop, "color:a", 0.94, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(banner_panel, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(banner_panel, "modulate:a", 1.0, 0.2)

	await tween.finished

	# Midpoint: Swap viewports under dark cyber curtain
	status_label.text = "⚡ PORT IN COMPLETE // BATTLE START!"
	status_label.modulate = Color(1.4, 1.3, 0.4)
	if on_midpoint.is_valid():
		on_midpoint.call()

	# Hold banner for impact
	await get_tree().create_timer(0.35).timeout

	# Phase 2: Cyber shutter wipe out to reveal battle
	if banner_panel:
		_center_banner_pivot()
	var out_tween = create_tween().set_parallel(true)
	out_tween.tween_property(backdrop, "color:a", 0.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	out_tween.tween_property(banner_panel, "scale", Vector2(1.2, 0.1), 0.22).set_trans(Tween.TRANS_QUAD)
	out_tween.tween_property(self, "modulate:a", 0.0, 0.25)

	await out_tween.finished
	visible = false
	is_animating = false
	port_in_completed.emit()
	if on_complete.is_valid():
		on_complete.call()

func play_port_out(on_midpoint: Callable = Callable(), on_complete: Callable = Callable()) -> void:
	if is_animating:
		return
	is_animating = true
	_apply_theme(Global.theme_id)
	visible = true
	modulate.a = 1.0

	title_label.text = "⚡ TENSOR GRID DISCONNECTED"
	sector_label.text = "RETURNING TO PET SHELL"
	status_label.text = "DEMATERIALIZING COMBAT AVATAR..."
	status_label.modulate = Color(0.3, 1.2, 0.8)

	if backdrop:
		backdrop.color = Color(0.02, 0.05, 0.1, 0.0)
	if banner_panel:
		_center_banner_pivot()
		banner_panel.scale = Vector2(0.9, 0.9)
		banner_panel.modulate.a = 0.0

	SoundManager.play_port_out()

	var in_tween = create_tween().set_parallel(true)
	in_tween.tween_property(backdrop, "color:a", 0.92, 0.2).set_trans(Tween.TRANS_QUAD)
	in_tween.tween_property(banner_panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK)
	in_tween.tween_property(banner_panel, "modulate:a", 1.0, 0.18)

	await in_tween.finished

	if on_midpoint.is_valid():
		on_midpoint.call()

	await get_tree().create_timer(0.25).timeout

	var out_tween = create_tween().set_parallel(true)
	out_tween.tween_property(self, "modulate:a", 0.0, 0.2)

	await out_tween.finished
	visible = false
	is_animating = false
	port_out_completed.emit()
	if on_complete.is_valid():
		on_complete.call()
