extends Control
class_name CharacterCreation

## Reusable character creation scene (scenes/character/character_creation.tscn).
## Host: var c = preload(path).instantiate(); add_child(c); c.open_creator(onboarding, start_look)
## Listen to appearance_confirmed(look) and save the look in the host. This scene saves nothing itself.
## Every option comes from res://assets/sprites/creator/parts.json through AgentLookCompositor,
## so the look chosen here is the same look shown on Main, Talk and Agent.
signal appearance_confirmed(look_dict: Dictionary)
signal canceled

# UI References (scene layout unchanged)
@onready var tech_womb: Control = $TechWomb
@onready var binary_particles: CPUParticles2D = $TechWomb/BinaryParticles
@onready var spotlight: ColorRect = $TechWomb/Spotlight
@onready var stasis_beam: ColorRect = $TechWomb/StasisBeam
@onready var stasis_floor: ColorRect = $TechWomb/StasisFloor
@onready var floor_rings: ColorRect = $TechWomb/FloorRings
@onready var stage_sprite: Sprite2D = $TechWomb/StageSprite

@onready var header_title: Label = $HeaderTitle
@onready var close_btn: Button = $CloseBtn

# Customization Card
@onready var custom_card: PanelContainer = $CustomizationCard
@onready var tab_gender: Button = $CustomizationCard/Margin/VBox/CategoryTabs/TabGender
@onready var tab_face: Button = $CustomizationCard/Margin/VBox/CategoryTabs/TabFace
@onready var tab_hair: Button = $CustomizationCard/Margin/VBox/CategoryTabs/TabHair
@onready var tab_color: Button = $CustomizationCard/Margin/VBox/CategoryTabs/TabColor
@onready var tab_outfit: Button = $CustomizationCard/Margin/VBox/CategoryTabs/TabOutfit
@onready var options_container: HBoxContainer = $CustomizationCard/Margin/VBox/OptionsContainer
@onready var confirm_btn: Button = $CustomizationCard/Margin/VBox/ConfirmLookBtn

# Starting look when nothing is saved yet (ids from parts.json)
const DEFAULT_LOOK := {
	"body": "base",
	"face": "bright",
	"hair": "spiky",
	"outfit": "f_combat",
	"skin": "light",
	"hairColor": "midnight",
	"eyes": "blue",
	"outfitColor": "navy"
}

# Colour groups shown in the Colour tab: label, look key, parts.json colour list
const COLOUR_GROUPS := [
	{"id": "skin", "label": "Skin", "look": "skin", "list": "skin"},
	{"id": "hair", "label": "Hair", "look": "hairColor", "list": "hairColor"},
	{"id": "eyes", "label": "Eyes", "look": "eyes", "list": "eyes"},
	{"id": "outfit", "label": "Outfit", "look": "outfitColor", "list": "outfitColor"}
]

# Legacy outfit names from older saves
const LEGACY_OUTFITS := ["combat", "hoodie", "coat"]

var active_tab: String = "gender"
var active_colour: String = "skin"
var look: Dictionary = {}
var is_onboarding_mode: bool = false
var breath_tween: Tween

var _flow: HFlowContainer
var _sub_row: HBoxContainer

func _ready() -> void:
	visible = false
	_build_option_layout()
	_connect_controls()
	_style_ui()
	resized.connect(_position_elements)
	look = _starting_look()
	_switch_tab("gender")

## Replaces the single option row with a wrapping row (options) and a colour-group row above it.
func _build_option_layout() -> void:
	var parent := options_container.get_parent()
	var idx := options_container.get_index()

	_sub_row = HBoxContainer.new()
	_sub_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_sub_row.add_theme_constant_override("separation", 6)
	_sub_row.visible = false
	parent.add_child(_sub_row)
	parent.move_child(_sub_row, idx)

	_flow = HFlowContainer.new()
	_flow.alignment = FlowContainer.ALIGNMENT_CENTER
	_flow.add_theme_constant_override("h_separation", 6)
	_flow.add_theme_constant_override("v_separation", 6)
	parent.add_child(_flow)
	parent.move_child(_flow, idx + 1)

	options_container.visible = false

func _position_elements() -> void:
	var vp_size = get_viewport_rect().size
	var cx = vp_size.x * 0.5
	var cy = vp_size.y * 0.38
	var feet_y = cy + 95.0

	if stage_sprite:
		stage_sprite.position = Vector2(cx, cy)
		stage_sprite.scale = Vector2(2.5, 2.5)
	if spotlight:
		spotlight.position = Vector2(cx - 150, cy - 200)
	if stasis_beam:
		stasis_beam.position = Vector2(cx - 75, cy - 160)
	if stasis_floor:
		stasis_floor.position = Vector2(cx - 110, feet_y - 4)
	if floor_rings:
		floor_rings.position = Vector2(cx - 130, feet_y)
	if binary_particles:
		binary_particles.position = Vector2(cx, feet_y + 30)

func open_creator(onboarding_mode: bool = false, start_look: Dictionary = {}) -> void:
	is_onboarding_mode = onboarding_mode
	visible = true
	modulate.a = 0.0

	if close_btn:
		close_btn.visible = not is_onboarding_mode

	look = _starting_look(start_look)

	header_title.text = "AGENT CREATION // NEURAL MATRIX" if is_onboarding_mode else "CYBER-PET // AGENT APPEARANCE"
	confirm_btn.text = "CONFIRM LOOK & WAKE AGENT >>" if is_onboarding_mode else "SAVE & APPLY APPEARANCE >>"

	_position_elements()
	_update_preview()
	_start_breathing()
	_switch_tab("gender")

	SoundManager.play_confirm()
	var tw = create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.22)

func close_creator() -> void:
	var tw = create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.18)
	tw.finished.connect(func():
		visible = false
		if breath_tween: breath_tween.kill()
	)

## Saved look (with legacy migration) or the default look, normalized to valid parts.json ids.
func _starting_look(start_look: Dictionary = {}) -> Dictionary:
	var saved: Dictionary = start_look if not start_look.is_empty() else (Global.hero_look if Global.hero_look is Dictionary else {})
	var raw: Dictionary = DEFAULT_LOOK.duplicate() if saved.is_empty() else saved.duplicate()

	var out_id := str(raw.get("outfit", ""))
	if out_id in LEGACY_OUTFITS:
		var prefix := "m_" if str(raw.get("body", "base")) == "male" else "f_"
		raw["outfit"] = prefix + out_id

	var cur_persona := str(raw.get("persona", ""))
	if cur_persona == "":
		cur_persona = str(Global.intro_answers.get("persona", "Friendly"))
	raw["persona"] = cur_persona if cur_persona != "" else "Friendly"
	return AgentLookCompositor.normalize(raw)

func _connect_controls() -> void:
	tab_gender.pressed.connect(func(): _switch_tab("gender"))
	tab_face.pressed.connect(func(): _switch_tab("face"))
	tab_hair.pressed.connect(func(): _switch_tab("hair"))
	tab_color.pressed.connect(func(): _switch_tab("color"))
	tab_outfit.pressed.connect(func(): _switch_tab("outfit"))

	confirm_btn.pressed.connect(_on_confirm_pressed)
	if close_btn:
		close_btn.pressed.connect(_on_close_pressed)

func _on_close_pressed() -> void:
	SoundManager.play_confirm()
	close_creator()
	canceled.emit()

func _on_confirm_pressed() -> void:
	SoundManager.play_advance()

	var tw = create_tween()
	tw.tween_property(stasis_beam, "modulate:a", 1.0, 0.2)
	tw.tween_property(stage_sprite, "modulate", Color(2.0, 2.0, 2.5), 0.2)
	tw.tween_property(stage_sprite, "modulate", Color.WHITE, 0.25)
	tw.tween_property(stasis_beam, "modulate:a", 0.35, 0.25)

	var final_look := AgentLookCompositor.normalize(look)
	final_look["persona"] = look.get("persona", "Friendly")


	tw.finished.connect(func():
		close_creator()
		appearance_confirmed.emit(final_look)
	)

func _switch_tab(tab_name: String) -> void:
	active_tab = tab_name
	_render_options()

## Re-normalizes the look, redraws the preview and rebuilds the option buttons.
func _changed() -> void:
	look = AgentLookCompositor.normalize(look)
	_update_preview()
	_render_options()

func _update_preview() -> void:
	if stage_sprite:
		stage_sprite.texture = AgentLookCompositor.compose_full_body(look)

func _render_options() -> void:
	_highlight_tabs()
	for child in _flow.get_children():
		child.queue_free()
	for child in _sub_row.get_children():
		child.queue_free()
	_sub_row.visible = active_tab == "color"

	var body_id := str(look.get("body", "base"))
	match active_tab:
		"gender":
			for b in _body_entries():
				var bid := str(b.get("id", ""))
				var sym := "♂ MALE" if str(b.get("gender", "female")) == "male" else "♀ FEMALE"
				_add_option(sym, look.get("body") == bid, Vector2(120, 42), 12, func(): _set_body(bid))
		"face":
			_add_part_options("face", body_id, Vector2(84, 38), 11)
		"hair":
			_add_part_options("hair", body_id, Vector2(84, 38), 11)
		"outfit":
			_add_part_options("outfit", body_id, Vector2(118, 38), 10)
		"color":
			_render_colour_groups()
			_render_colour_swatches()

func _highlight_tabs() -> void:
	var tabs_map = {
		"gender": tab_gender,
		"face": tab_face,
		"hair": tab_hair,
		"color": tab_color,
		"outfit": tab_outfit
	}
	for k in tabs_map.keys():
		tabs_map[k].modulate = Color(0.2, 0.95, 1.0) if k == active_tab else Color(0.7, 0.7, 0.7)

## Body entries for the male/female choice (the PixelLab body is kept out of this list).
func _body_entries() -> Array:
	var out: Array = []
	for b in AgentLookCompositor.get_manifest().get("parts", {}).get("body", []):
		if b is Dictionary and str(b.get("set", "std")) == "std":
			out.append(b)
	return out

func _find_part(cat: String, part_id: String) -> Dictionary:
	for p in AgentLookCompositor.get_manifest().get("parts", {}).get(cat, []):
		if p is Dictionary and str(p.get("id", "")) == part_id:
			return p
	return {}

## Choosing a body also picks its matching face, hair and outfit (the "with" field in parts.json).
func _set_body(body_id: String) -> void:
	look["body"] = body_id
	var pairs: Dictionary = _find_part("body", body_id).get("with", {})
	for k in pairs.keys():
		look[k] = pairs[k]
	_changed()

func _pick(cat: String, part_id: String) -> void:
	look[cat] = part_id
	_changed()

func _add_part_options(cat: String, body_id: String, btn_size: Vector2, font: int) -> void:
	for part in AgentLookCompositor.list_for(cat, body_id):
		var pid := str(part.get("id", ""))
		var label := str(part.get("label", pid))
		_add_option(label, str(look.get(cat, "")) == pid, btn_size, font, func(): _pick(cat, pid))

func _add_option(label: String, selected: bool, btn_size: Vector2, font: int, on_pick: Callable) -> void:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = btn_size
	b.add_theme_font_size_override("font_size", font)
	_style_pill(b, selected)
	b.pressed.connect(func():
		SoundManager.play_confirm()
		on_pick.call()
	)
	_flow.add_child(b)

func _colour_group(group_id: String) -> Dictionary:
	for g in COLOUR_GROUPS:
		if g["id"] == group_id:
			return g
	return COLOUR_GROUPS[0]

func _render_colour_groups() -> void:
	for g in COLOUR_GROUPS:
		var gid := str(g["id"])
		var b := Button.new()
		b.text = str(g["label"]).to_upper()
		b.custom_minimum_size = Vector2(72, 32)
		b.add_theme_font_size_override("font_size", 11)
		_style_pill(b, active_colour == gid)
		b.pressed.connect(func():
			SoundManager.play_confirm()
			active_colour = gid
			_render_options()
		)
		_sub_row.add_child(b)

func _render_colour_swatches() -> void:
	var group := _colour_group(active_colour)
	var look_key := str(group["look"])
	for entry in AgentLookCompositor.list_for(str(group["list"])):
		if not (entry is Dictionary):
			continue
		var eid := str(entry.get("id", ""))
		_add_swatch(_swatch_color(entry), str(look.get(look_key, "")) == eid, str(entry.get("label", eid)), func(): _pick(look_key, eid))

func _add_swatch(col: Color, selected: bool, tip: String, on_pick: Callable) -> void:
	var sw := Button.new()
	sw.custom_minimum_size = Vector2(40, 40)
	sw.tooltip_text = tip
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(6)
	if selected:
		sb.set_border_width_all(3)
		sb.border_color = Color.WHITE
	for st in ["normal", "hover", "pressed", "focus"]:
		sw.add_theme_stylebox_override(st, sb)
	sw.pressed.connect(func():
		SoundManager.play_confirm()
		on_pick.call()
	)
	_flow.add_child(sw)

## The first colour of the entry's first ramp (ramps run light to dark).
func _swatch_color(entry: Dictionary) -> Color:
	var ramps: Dictionary = entry.get("ramps", {})
	for k in ramps.keys():
		var arr: Array = ramps[k]
		if not arr.is_empty():
			return Color.from_string(str(arr[0]), Color.GRAY)
	return Color.GRAY

func _start_breathing() -> void:
	if breath_tween: breath_tween.kill()
	if not stage_sprite: return
	var base_y = stage_sprite.position.y
	breath_tween = create_tween().set_loops()
	breath_tween.tween_property(stage_sprite, "position:y", base_y - 3.0, 1.4).set_trans(Tween.TRANS_SINE)
	breath_tween.tween_property(stage_sprite, "position:y", base_y + 3.0, 1.4).set_trans(Tween.TRANS_SINE)

func _style_ui() -> void:
	var c_sb = StyleBoxFlat.new()
	c_sb.bg_color = Color(0.03, 0.07, 0.14, 0.96)
	c_sb.border_width_left = 2
	c_sb.border_width_top = 2
	c_sb.border_width_right = 2
	c_sb.border_width_bottom = 2
	c_sb.border_color = Color(0.2, 0.75, 1.0, 0.9)
	c_sb.set_corner_radius_all(10)
	c_sb.shadow_color = Color(0.0, 0.5, 0.9, 0.3)
	c_sb.shadow_size = 12
	custom_card.add_theme_stylebox_override("panel", c_sb)

	var conf_sb = StyleBoxFlat.new()
	conf_sb.bg_color = Color(0.08, 0.35, 0.65, 0.95)
	conf_sb.border_width_left = 2
	conf_sb.border_width_top = 2
	conf_sb.border_width_right = 2
	conf_sb.border_width_bottom = 2
	conf_sb.border_color = Color(0.3, 0.9, 1.0)
	conf_sb.set_corner_radius_all(8)
	confirm_btn.add_theme_stylebox_override("normal", conf_sb)
	confirm_btn.add_theme_stylebox_override("hover", conf_sb)
	confirm_btn.add_theme_stylebox_override("pressed", conf_sb)

func _style_pill(btn: Button, is_selected: bool) -> void:
	var sb = StyleBoxFlat.new()
	sb.set_corner_radius_all(6)
	if is_selected:
		sb.bg_color = Color(0.12, 0.48, 0.8, 0.95)
		sb.border_width_left = 2
		sb.border_width_top = 2
		sb.border_width_right = 2
		sb.border_width_bottom = 2
		sb.border_color = Color(0.4, 0.95, 1.0)
		btn.add_theme_color_override("font_color", Color.WHITE)
	else:
		sb.bg_color = Color(0.04, 0.08, 0.15, 0.9)
		sb.border_width_left = 1
		sb.border_width_top = 1
		sb.border_width_right = 1
		sb.border_width_bottom = 1
		sb.border_color = Color(0.18, 0.32, 0.5, 0.7)
		btn.add_theme_color_override("font_color", Color(0.7, 0.85, 0.95))
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)
