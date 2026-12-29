extends Control
class_name CharacterCreation

## Predefined Agent Selector (scenes/character/character_creation.tscn).
## Host: var c = preload(path).instantiate(); add_child(c); c.open_creator(onboarding, start_look)
## Listen to appearance_confirmed(look_dict) and save look_dict["character_id"] in the host.
## Every character comes from AgentRoster (unified portrait.png + model.png + battle.png).
signal appearance_confirmed(look_dict: Dictionary)
signal canceled

const ROSTER_BTN_SCENE: PackedScene = preload("res://scenes/ui/components/modal_roster_button.tscn")

# UI References
@onready var tech_womb: Control = %TechWomb
@onready var binary_particles: CPUParticles2D = %BinaryParticles
@onready var spotlight: ColorRect = %Spotlight
@onready var stasis_beam: ColorRect = %StasisBeam
@onready var stasis_floor: ColorRect = %StasisFloor
@onready var floor_rings: ColorRect = %FloorRings
@onready var stage_sprite: Sprite2D = %StageSprite

@onready var _stage_3d_container: SubViewportContainer = %Stage3DContainer
@onready var _stage_3d_viewport: SubViewport = %Stage3DViewport
@onready var _stage_3d: Node3D = %Intro3DStage

@onready var header_title: Label = %HeaderTitle
@onready var _subtitle_lbl: Label = %SubtitleLabel
@onready var close_btn: Button = %CloseBtn

# Selector Card
@onready var custom_card: PanelContainer = %CustomizationCard
@onready var options_container: VBoxContainer = %OptionsContainer
@onready var _specialty_demo: AgentSpecialtyDemo = %SpecialtyDemo
@onready var _portrait_preview: CharacterPortrait = %PortraitPreview
@onready var _name_lbl: Label = %NameLabel
@onready var _class_badge: Label = %ClassBadge
@onready var _bio_lbl: Label = %BioLabel
@onready var _spec_primary_lbl: Label = %SpecPrimaryLabel
@onready var _spec_passive_lbl: Label = %SpecPassiveLabel
@onready var _roster_grid: GridContainer = %RosterGrid
@onready var confirm_btn: Button = %ConfirmLookBtn

const CARD_HEIGHT: float = 296.0
const STAGE_SCALE: float = 3.0
const STAGE_MIN_SCALE: float = 1.5
const STAGE_TOP: float = 88.0
const FLOOR_GAP: float = 16.0

var selected_id: String = AgentRoster.DEFAULT_ID
var is_onboarding_mode: bool = false
var _confirming: bool = false
var breath_tween: Tween
var _card_h: float = 0.0
var _switch_tween: Tween = null
var _fade_tween: Tween = null
var _open_gen: int = 0
var _roster_buttons: Dictionary = {}
var _bounds_cache: Dictionary = {}

const ONBOARDING_BIOS: Dictionary = {
	"irene": "Fast burst gunner — rapid shots and explosive high-crit combos.",
	"sera": "Tactical strategist — marks targets and speeds up chip recharge.",
	"rook": "Heavy frontline guard — takes less damage with wide shield sweeps.",
}

const SPECIALTY_INFO: Dictionary = {
	"irene": {
		"class_tag": "CLASS: GUNNER",
		"special": "Specialty: Quickshot 4-Burst & Gunblazed 8-Burst",
		"passive": "Trait: 25% faster step post-shot · Dodge fires Snap-Shot · 12% Crit"
	},
	"sera": {
		"class_tag": "CLASS: STRATEGIST",
		"special": "Specialty: Tactical Mark (+20%) & Checkmate! All-Board",
		"passive": "Trait: 6-card hand preview · Perfect Parry sets Chess Trap"
	},
	"rook": {
		"class_tag": "CLASS: GUARD",
		"special": "Specialty: Anchor Shot & Bulwark Sweep (Knockback)",
		"passive": "Trait: No Ice slip guarding · Perfect Parry shockwaves front row"
	},
}


func _ready() -> void:
	visible = false
	_connect_controls()
	resized.connect(_on_resized)
	custom_card.minimum_size_changed.connect(_on_card_min_changed)
	selected_id = Global.get_character_id()

	_populate_roster_buttons()
	if _stage_3d_viewport:
		_stage_3d_viewport.scaling_3d_scale = float(Global.get_graphics_profile().get("render_scale", 1.0))
		_stage_3d_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_update_preview()
	_layout_card()
	_position_elements()


func _on_resized() -> void:
	_layout_card()
	_position_elements()


func _on_card_min_changed() -> void:
	var h: float = maxf(CARD_HEIGHT, custom_card.get_combined_minimum_size().y)
	if absf(h - _card_h) > 1.0:
		_layout_card()
		_position_elements()


func _layout_card() -> void:
	if custom_card == null:
		return
	var safe: Vector4 = SheetKit.safe_insets(self)
	var bottom: float = safe.w + 8.0
	custom_card.anchor_left = 0.0
	custom_card.anchor_right = 1.0
	custom_card.anchor_top = 1.0
	custom_card.anchor_bottom = 1.0
	custom_card.custom_minimum_size = Vector2(0, CARD_HEIGHT)
	var h: float = maxf(CARD_HEIGHT, custom_card.get_combined_minimum_size().y)
	custom_card.offset_left = 8.0 + safe.x
	custom_card.offset_right = -(8.0 + safe.z)
	custom_card.offset_bottom = -bottom
	custom_card.offset_top = -bottom - h
	_card_h = h
	custom_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	if confirm_btn:
		confirm_btn.custom_minimum_size.y = 56.0
	if header_title:
		header_title.offset_top = safe.y + 18.0
		header_title.offset_bottom = safe.y + 48.0
		header_title.offset_left = 16.0 + safe.x
		header_title.offset_right = -(64.0 + safe.z)
	if close_btn:
		close_btn.offset_top = safe.y + 10.0
		close_btn.offset_bottom = safe.y + 62.0
		close_btn.offset_right = -(8.0 + safe.z)
		close_btn.offset_left = -(60.0 + safe.z)
	if _subtitle_lbl:
		_subtitle_lbl.offset_top = safe.y + 46.0
		_subtitle_lbl.offset_bottom = safe.y + 84.0
		_subtitle_lbl.offset_left = 18.0 + safe.x
		_subtitle_lbl.offset_right = -(18.0 + safe.z)


func _card_top() -> float:
	var vp_h: float = size.y if size.y > 0.0 else get_viewport_rect().size.y
	if custom_card == null:
		return vp_h - 8.0 - CARD_HEIGHT
	return custom_card.position.y


func _measure_sprite_bounds(tex: Texture2D) -> Vector2:
	if tex == null:
		return Vector2(100.0, 52.0)
	var key := str(tex.resource_path)
	if key != "" and _bounds_cache.has(key):
		return _bounds_cache[key]
	var img := tex.get_image()
	if img == null or img.is_empty():
		return Vector2(100.0, 52.0)
	var used := img.get_used_rect()
	if used.size.y <= 0:
		return Vector2(100.0, 52.0)
	var res := Vector2(float(used.size.y), float(used.position.y + used.size.y) - float(tex.get_height()) * 0.5)
	if key != "":
		_bounds_cache[key] = res
	return res


func _position_elements() -> void:
	var vp_size: Vector2 = size if size.x > 0.0 else get_viewport_rect().size
	var cx: float = vp_size.x * 0.5
	var tex: Texture2D = stage_sprite.texture if stage_sprite else null
	var b := _measure_sprite_bounds(tex)
	var vis_h: float = maxf(48.0, b.x)
	var feet_off: float = b.y
	var feet_y: float = _card_top() - FLOOR_GAP
	var stage_top: float = SheetKit.safe_insets(self).y + STAGE_TOP
	var room: float = maxf(1.0, feet_y - stage_top)
	var s: float = clampf(room / vis_h, STAGE_MIN_SCALE, STAGE_SCALE)
	s = maxf(STAGE_MIN_SCALE, floorf(s * 4.0) / 4.0)
	var sprite_h: float = vis_h * s
	var cy: float = feet_y - feet_off * s

	if breath_tween:
		breath_tween.kill()
	if stage_sprite:
		stage_sprite.position = Vector2(cx, cy)
		stage_sprite.scale = Vector2(s, s)
	if spotlight:
		var sp_size := Vector2(300, sprite_h + 48.0)
		spotlight.size = sp_size
		spotlight.position = Vector2(cx - 150, feet_y - sp_size.y)
	if stasis_beam:
		var sb_size := Vector2(160, maxf(20.0, sprite_h + 24.0))
		stasis_beam.size = sb_size
		stasis_beam.position = Vector2(cx - 80, feet_y - sb_size.y)
	if stasis_floor:
		stasis_floor.position = Vector2(cx - 110, feet_y - 4)
	if floor_rings:
		floor_rings.position = Vector2(cx - 130, feet_y)
	if binary_particles:
		binary_particles.position = Vector2(cx, feet_y)

	if _stage_3d_container:
		_stage_3d_container.position = Vector2.ZERO
		_stage_3d_container.size = Vector2(vp_size.x, maxf(220.0, _card_top() + 36.0))
	if visible:
		_start_breathing()


func open_creator(onboarding_mode: bool = false, start_look: Dictionary = {}) -> void:
	_open_gen += 1
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
		_fade_tween = null
	is_onboarding_mode = onboarding_mode
	_confirming = false
	if confirm_btn:
		confirm_btn.disabled = false
	visible = true
	modulate.a = 0.0

	if close_btn:
		close_btn.visible = not is_onboarding_mode

	if not start_look.is_empty():
		selected_id = AgentRoster.infer_id_from_legacy_look(start_look)
	else:
		selected_id = Global.get_character_id()

	if header_title:
		header_title.text = "CHOOSE YOUR AGENT" if is_onboarding_mode else "SWITCH AGENT"
	if _subtitle_lbl:
		_subtitle_lbl.text = "Every Agent has a unique Class & Combat Specialty — tap each to watch them in action." if is_onboarding_mode else "Compare each Agent's Class, Combat Specialty, and Passive."
	if confirm_btn:
		confirm_btn.text = "SELECT AGENT & CONTINUE >>" if is_onboarding_mode else "SAVE AGENT >>"

	_populate_roster_buttons()
	if _stage_3d_viewport:
		_stage_3d_viewport.scaling_3d_scale = float(Global.get_graphics_profile().get("render_scale", 1.0))
		_stage_3d_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_update_preview()
	_layout_card()
	_position_elements()

	SoundManager.play_confirm()
	_fade_tween = create_tween()
	_fade_tween.tween_property(self, "modulate:a", 1.0, 0.22)


func close_creator() -> void:
	var gen := _open_gen
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
		_fade_tween = null
	_fade_tween = create_tween()
	_fade_tween.tween_property(self, "modulate:a", 0.0, 0.18)
	_fade_tween.finished.connect(func():
		if gen != _open_gen:
			return
		visible = false
		if breath_tween:
			breath_tween.kill()
		if _stage_3d_viewport:
			_stage_3d_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		if _stage_3d:
			_stage_3d.reset_all()
	)


func _connect_controls() -> void:
	if confirm_btn:
		confirm_btn.pressed.connect(_on_confirm_pressed)
	if close_btn:
		close_btn.pressed.connect(_on_close_pressed)


func _on_close_pressed() -> void:
	SoundManager.play_confirm()
	close_creator()
	canceled.emit()


func _on_confirm_pressed() -> void:
	if _confirming:
		return
	_confirming = true
	if confirm_btn:
		confirm_btn.disabled = true
	SoundManager.play_advance()
	if _stage_3d:
		_stage_3d.trigger_confirm_pulse()

	var tw = create_tween()
	if stasis_beam:
		tw.tween_property(stasis_beam, "modulate:a", 1.0, 0.18)
	if stage_sprite:
		tw.tween_property(stage_sprite, "modulate", Color(1.8, 1.8, 2.2), 0.18)
		tw.tween_property(stage_sprite, "modulate", Color.WHITE, 0.22)
	if stasis_beam:
		tw.tween_property(stasis_beam, "modulate:a", 0.35, 0.22)

	var result: Dictionary = {"character_id": AgentRoster.resolve_id(selected_id)}

	tw.finished.connect(func():
		close_creator()
		appearance_confirmed.emit(result)
	)


func _populate_roster_buttons() -> void:
	if _roster_grid == null:
		return
	for ch in _roster_grid.get_children():
		_roster_grid.remove_child(ch)
		ch.queue_free()
	_roster_buttons.clear()

	var entries := AgentRoster.get_all()
	_roster_grid.columns = mini(3, maxi(1, entries.size()))
	for entry in entries:
		var cid: String = str(entry["id"])
		var short_role: String = str(entry["role"]).split(" // ")[0]
		var btn := ROSTER_BTN_SCENE.instantiate()
		_roster_grid.add_child(btn)
		btn.call("setup", cid, str(entry["name"]), short_role)
		btn.connect("roster_selected", func(picked_id: String):
			SoundManager.play_advance()
			selected_id = picked_id
			_update_preview()
		)
		_roster_buttons[cid] = btn


func _update_preview() -> void:
	var info := AgentRoster.get_character(selected_id)
	var accent: Color = info.get("accent", Color("#00E5FF"))
	var spec: Dictionary = SPECIALTY_INFO.get(selected_id, {})

	if _stage_3d:
		_stage_3d.show_agent_stage(selected_id, accent, true, true)
	if stage_sprite:
		stage_sprite.texture = CharacterManager.get_model_texture(selected_id)
		stage_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_position_elements()
		var target_x: float = stage_sprite.position.x
		stage_sprite.position.x = target_x + 14.0
		stage_sprite.modulate = Color(1.35, 1.35, 1.5, 0.35)
		if _switch_tween and _switch_tween.is_valid():
			_switch_tween.kill()
		_switch_tween = create_tween().set_parallel(true)
		_switch_tween.tween_property(stage_sprite, "position:x", target_x, 0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_switch_tween.tween_property(stage_sprite, "modulate", Color.WHITE, 0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	if spotlight: spotlight.color = Color(accent.r * 0.28, accent.g * 0.32, accent.b * 0.42, 0.36)
	if stasis_beam: stasis_beam.color = Color(accent.r * 0.35, accent.g * 0.55, accent.b * 0.85, 0.26)
	if stasis_floor: stasis_floor.color = Color(accent.r, accent.g, accent.b, 0.85)
	if floor_rings: floor_rings.color = Color(accent.r * 0.7, accent.g * 0.7, accent.b * 0.8, 0.55)
	if binary_particles: binary_particles.color = Color(accent.r, accent.g, accent.b, 0.7)

	if _portrait_preview:
		_portrait_preview.set_character(selected_id, "happy")
	if _name_lbl:
		_name_lbl.text = str(info["name"]).to_upper()
		_name_lbl.add_theme_color_override("font_color", accent)
	if _class_badge:
		_class_badge.text = str(spec.get("class_tag", str(info["role"]).to_upper()))
		_class_badge.add_theme_color_override("font_color", accent.lightened(0.25))
	if _bio_lbl:
		_bio_lbl.text = str(ONBOARDING_BIOS.get(selected_id, info["tagline"])) if is_onboarding_mode else str(info["tagline"])
	if _spec_primary_lbl:
		_spec_primary_lbl.text = str(spec.get("special", ""))
		_spec_primary_lbl.add_theme_color_override("font_color", accent.lightened(0.35))
	if _spec_passive_lbl:
		_spec_passive_lbl.text = str(spec.get("passive", ""))
	if _specialty_demo:
		_specialty_demo.set_character(selected_id)
	if _switch_tween and _switch_tween.is_valid():
		var stagger := 0.0
		for lbl in [_class_badge, _bio_lbl, _spec_primary_lbl, _spec_passive_lbl]:
			if lbl:
				lbl.modulate.a = 0.0
				_switch_tween.tween_property(lbl, "modulate:a", 1.0, 0.18).set_delay(stagger)
				stagger += 0.04
	if confirm_btn and is_onboarding_mode:
		confirm_btn.text = "SELECT %s & CONTINUE >>" % str(info["name"]).to_upper()

	for cid in _roster_buttons.keys():
		var btn: Control = _roster_buttons[cid]
		var is_sel: bool = (cid == selected_id)
		var entry := AgentRoster.get_character(cid)
		var c_acc: Color = entry.get("accent", Color("#00E5FF"))
		btn.call("set_selected", is_sel, c_acc)


func _start_breathing() -> void:
	if stage_sprite == null:
		return
	if breath_tween:
		breath_tween.kill()
	var base_y: float = stage_sprite.position.y
	breath_tween = create_tween().set_loops()
	breath_tween.tween_property(stage_sprite, "position:y", base_y - 4.0, 1.4).set_trans(Tween.TRANS_SINE)
	breath_tween.tween_property(stage_sprite, "position:y", base_y, 1.4).set_trans(Tween.TRANS_SINE)
