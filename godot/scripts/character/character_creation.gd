extends Control
class_name CharacterCreation

## Reusable character creation scene (scenes/character/character_creation.tscn).
## Host: var c = preload(path).instantiate(); add_child(c); c.open_creator(onboarding, start_look)
## Listen to appearance_confirmed(look) and save the look in the host. This scene saves nothing itself.
## Every option comes from res://assets/sprites/creator/parts.json through AgentLookCompositor,
## so the look chosen here is the same look shown on Main, Talk and Agent.
##
## Card layout (bottom sheet, full width):
##   GENDER: two big buttons (FEMALE / MALE)
##   tap labels, 2 x 2: FACE | HAIR / OUTFIT | COLOUR   (e.g. "FACE: Bright  v")
##   the open list (one at a time), full width, 52 tall rows, scrolls past ~200
##   SAVE
## The COLOUR list starts with a row of colour groups (Skin / Hair / Eyes / Outfit) that picks
## which colour the COLOUR label edits, so one row of labels is enough.
signal appearance_confirmed(look_dict: Dictionary)
signal canceled

# UI References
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
@onready var options_container: VBoxContainer = $CustomizationCard/Margin/VBox/OptionsContainer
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

# Colour groups shown in the COLOUR list: label, look key, parts.json colour list
const COLOUR_GROUPS := [
	{"id": "skin", "label": "Skin", "look": "skin", "list": "skin"},
	{"id": "hair", "label": "Hair", "look": "hairColor", "list": "hairColor"},
	{"id": "eyes", "label": "Eyes", "look": "eyes", "list": "eyes"},
	{"id": "outfit", "label": "Outfit", "look": "outfitColor", "list": "outfitColor"}
]

# Legacy outfit names from older saves
const LEGACY_OUTFITS := ["combat", "hoodie", "coat"]

const CARD_HEIGHT: float = 258.0   # card with every list closed: gender row + 2 x 2 labels + SAVE
const STAGE_SCALE: float = 3.0     # base (largest) scale of the character
const STAGE_MIN_SCALE: float = 1.5
const STAGE_TOP: float = 56.0      # keep the character under the header line
const FLOOR_GAP: float = 16.0      # floor line sits this far above the card

const PICKER_TITLES := {"face": "FACE", "hair": "HAIR", "outfit": "OUTFIT", "color": "COLOUR"}
const PICKER_ROW_H := 52.0
const PICKER_ROW_GAP := 4.0
const PICKER_LIST_MAX_H := 200.0   # whole open area (colour groups + list) stays within this
const ANIM_TIME := 0.18
const ANIM_SLIDE := 14.0

var active_tab: String = "gender"
var active_colour: String = "skin"
var look: Dictionary = {}
var is_onboarding_mode: bool = false
var breath_tween: Tween

var _open_picker: String = ""     # category whose list is open ("" = none). Only one at a time.
var _shown_picker: String = ""    # list that is on screen now (so a rebuild does not replay the open animation)
var _rebuild_queued: bool = false
var _closing: bool = false
var _list_inner: Control = null   # the moving part of the open list
var _list_tween: Tween = null
var _stage_tween: Tween = null
var _card_h: float = 0.0          # card height last laid out

func _ready() -> void:
	visible = false
	_connect_controls()
	_style_ui()
	resized.connect(_on_resized)
	custom_card.minimum_size_changed.connect(_on_card_min_changed)
	_layout_card()
	look = _starting_look()
	_switch_tab("gender")

func _on_resized() -> void:
	_layout_card()
	_position_elements()

## Late size changes (theme shapes, text floor) arrive a frame after a rebuild: follow them.
func _on_card_min_changed() -> void:
	var h: float = maxf(CARD_HEIGHT, custom_card.get_combined_minimum_size().y)
	if absf(h - _card_h) > 1.0:
		_layout_card()
		_position_elements(visible)

## Bottom sheet: full width, sits above the gesture bar. Grows upward when a list is open.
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
	confirm_btn.custom_minimum_size.y = 56.0

## Where the card top is now (same space as the stage nodes).
func _card_top() -> float:
	var vp_h: float = size.y if size.y > 0.0 else get_viewport_rect().size.y
	if custom_card == null:
		return vp_h - 8.0 - CARD_HEIGHT
	return custom_card.position.y

## The character stands on the floor line just above the card.
## Full STAGE_SCALE when there is room; when a list opens and the card grows, it scales down
## (feet stay on the floor line) so the whole character stays visible between header and card.
func _position_elements(animate: bool = false) -> void:
	var vp_size: Vector2 = size if size.x > 0.0 else get_viewport_rect().size
	var cx: float = vp_size.x * 0.5
	var tex_h: float = 128.0
	if stage_sprite and stage_sprite.texture:
		tex_h = float(stage_sprite.texture.get_height())
	var feet_y: float = _card_top() - FLOOR_GAP
	var room: float = maxf(1.0, feet_y - STAGE_TOP)
	var s: float = clampf(room / tex_h, STAGE_MIN_SCALE, STAGE_SCALE)
	s = maxf(STAGE_MIN_SCALE, floorf(s * 4.0) / 4.0)   # quarter steps keep the pixel art even
	var half_h: float = tex_h * 0.5 * s
	var cy: float = feet_y - half_h

	var targets: Array = []   # [node, property, value]
	if stage_sprite:
		targets.append([stage_sprite, "position", Vector2(cx, cy)])
		targets.append([stage_sprite, "scale", Vector2(s, s)])
	if spotlight:
		var sp_size := Vector2(300, half_h * 2.0 + 24.0)
		targets.append([spotlight, "size", sp_size])
		targets.append([spotlight, "position", Vector2(cx - 150, feet_y - sp_size.y)])
	if stasis_beam:
		var sb_size := Vector2(160, maxf(20.0, half_h * 2.0 - 20.0))
		targets.append([stasis_beam, "size", sb_size])
		targets.append([stasis_beam, "position", Vector2(cx - 80, feet_y - sb_size.y)])
	if stasis_floor:
		targets.append([stasis_floor, "position", Vector2(cx - 110, feet_y - 4)])
	if floor_rings:
		targets.append([floor_rings, "position", Vector2(cx - 130, feet_y)])
	if binary_particles:
		targets.append([binary_particles, "position", Vector2(cx, feet_y)])

	if _stage_tween and _stage_tween.is_valid():
		_stage_tween.kill()
	if breath_tween:
		breath_tween.kill()
	if not animate or not visible:
		for t in targets:
			t[0].set(t[1], t[2])
		if visible:
			_start_breathing()
		return
	_stage_tween = create_tween().set_parallel(true)
	for t in targets:
		_stage_tween.tween_property(t[0], t[1], t[2], ANIM_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_stage_tween.chain().tween_callback(_start_breathing)

func open_creator(onboarding_mode: bool = false, start_look: Dictionary = {}) -> void:
	is_onboarding_mode = onboarding_mode
	visible = true
	modulate.a = 0.0

	if close_btn:
		close_btn.visible = not is_onboarding_mode

	look = _starting_look(start_look)

	header_title.text = "AGENT CREATION // NEURAL MATRIX" if is_onboarding_mode else "CYBER-PET // AGENT APPEARANCE"
	confirm_btn.text = "CONFIRM LOOK & WAKE AGENT >>" if is_onboarding_mode else "SAVE & APPLY APPEARANCE >>"

	_update_preview()      # first, so the stage knows the texture height
	_open_picker = ""
	_shown_picker = ""
	_rebuild_customizer()  # now, so the card has its closed height before the stage is placed
	_layout_card()
	_position_elements()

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

## Kept for callers: "gender" closes every list, any other category opens its list.
func _switch_tab(tab_name: String) -> void:
	active_tab = tab_name
	_open_picker = "" if tab_name == "gender" else tab_name
	_queue_rebuild()

## Re-normalizes the look, redraws the preview and refreshes the card.
## While a list is closing, the close animation does the rebuild when it ends.
func _changed() -> void:
	look = AgentLookCompositor.normalize(look)
	_update_preview()
	if not _closing:
		_queue_rebuild()

func _update_preview() -> void:
	if stage_sprite:
		stage_sprite.texture = AgentLookCompositor.compose_full_body(look)

# ---------------------------------------------------------------- picker

## Tap label pressed: open this category's list and close any other one.
## Tapping the label of the open list closes it.
func _toggle_picker(cat: String) -> void:
	SoundManager.play_advance()
	active_tab = cat
	if _open_picker == cat:
		_close_picker()
		return
	_stop_list_tween()
	_open_picker = cat
	_queue_rebuild()

## Close the open list with the short slide-up, then rebuild the card.
func _close_picker() -> void:
	_open_picker = ""
	if _closing:
		return
	if _list_inner == null or not is_instance_valid(_list_inner):
		_queue_rebuild()
		return
	_stop_list_tween()
	_closing = true
	_list_inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list_tween = create_tween().set_parallel(true)
	_list_tween.tween_property(_list_inner, "modulate:a", 0.0, ANIM_TIME)
	for side in ["offset_top", "offset_bottom"]:
		_list_tween.tween_property(_list_inner, side, -ANIM_SLIDE, ANIM_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_list_tween.chain().tween_callback(func():
		_closing = false
		_queue_rebuild()
	)

func _stop_list_tween() -> void:
	if _list_tween and _list_tween.is_valid():
		_list_tween.kill()
	_list_tween = null
	_closing = false

## Rebuild after the current input event is done (never free the pressed button mid-signal).
func _queue_rebuild() -> void:
	if _rebuild_queued:
		return
	_rebuild_queued = true
	_rebuild_customizer.call_deferred(true)

## Card content: GENDER buttons, one tap label per category (2 x 2), then the open list.
func _rebuild_customizer(animate: bool = false) -> void:
	_rebuild_queued = false
	_stop_list_tween()   # no tween may still point at a node that is freed below
	_list_inner = null
	for child in options_container.get_children():
		options_container.remove_child(child)
		child.queue_free()

	# GENDER stays as two big buttons
	var g_row := HBoxContainer.new()
	g_row.add_theme_constant_override("separation", 6)
	for b in _body_entries():
		var bid := str(b.get("id", ""))
		var sym := "♂ MALE" if str(b.get("gender", "female")) == "male" else "♀ FEMALE"
		var gb := Button.new()
		gb.text = sym
		gb.custom_minimum_size = Vector2(120, 52)
		gb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gb.add_theme_font_size_override("font_size", 16)
		_style_pill(gb, str(look.get("body", "")) == bid)
		gb.pressed.connect(func(): _on_gender_picked(bid))
		g_row.add_child(gb)
	options_container.add_child(g_row)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	for cat in ["face", "hair", "outfit", "color"]:
		grid.add_child(_make_picker_label(cat))
	options_container.add_child(grid)

	var was_shown := _shown_picker
	_shown_picker = _open_picker
	if _open_picker != "":
		var list_node := _make_picker_list(_open_picker)
		options_container.add_child(list_node)
		if animate and was_shown != _open_picker:
			_list_inner.modulate.a = 0.0
			_list_inner.offset_top = -ANIM_SLIDE
			_list_inner.offset_bottom = -ANIM_SLIDE
			_list_tween = create_tween().set_parallel(true)
			_list_tween.tween_property(_list_inner, "modulate:a", 1.0, ANIM_TIME)
			for side in ["offset_top", "offset_bottom"]:
				_list_tween.tween_property(_list_inner, side, 0.0, ANIM_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	_layout_card()
	_position_elements(animate)

func _on_gender_picked(bid: String) -> void:
	SoundManager.play_confirm()
	active_tab = "gender"
	_stop_list_tween()
	_open_picker = ""
	_set_body(bid)

## One tappable label, e.g. "FACE: Bright  v". The COLOUR one also shows its group and a chip.
func _make_picker_label(cat: String) -> Button:
	var b := Button.new()
	var arrow := "^" if _open_picker == cat else "v"
	var title := str(PICKER_TITLES.get(cat, cat.to_upper()))
	if cat == "color":
		title = "%s %s" % [str(_colour_group(active_colour)["label"]).to_upper(), title]
	b.text = "%s: %s  %s" % [title, _current_choice_label(cat), arrow]
	b.custom_minimum_size = Vector2(120, 52)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	# Safety only: a very long name trims with "..." instead of pushing the card off screen.
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.add_theme_font_size_override("font_size", 14)
	if cat == "color":
		var cur := _current_id("color")
		for c in _choices_for("color"):
			if str(c["id"]) == cur:
				b.icon = _color_chip(c["chip"])
				break
	_style_pill(b, _open_picker == cat)
	b.pressed.connect(func(): _toggle_picker(cat))
	return b

## Full-width list of every option in the category, 52 tall rows, current one highlighted.
## Returned as a clipping holder; _list_inner is the part that slides and fades.
## _list_inner is pinned to the holder on all four sides (anchors 0..1, left/right offsets 0),
## so it is always exactly the card's inner width. The slide moves only offset_top/offset_bottom:
## setting `position` here would turn the not-yet-laid-out size into fixed offsets and make
## the list wider than the card (rows cut off on the right).
func _make_picker_list(cat: String) -> Control:
	var holder := Control.new()
	holder.clip_contents = true
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 6)
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(inner)
	_list_inner = inner

	var max_h: float = PICKER_LIST_MAX_H
	var head_h: float = 0.0
	if cat == "color":
		# Which colour the COLOUR label edits
		var g_row := HBoxContainer.new()
		g_row.add_theme_constant_override("separation", 4)
		for g in COLOUR_GROUPS:
			var gid := str(g["id"])
			var gb := Button.new()
			gb.text = str(g["label"]).to_upper()
			gb.custom_minimum_size = Vector2(52, 52)
			gb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			gb.add_theme_font_size_override("font_size", 14)
			_style_pill(gb, active_colour == gid)
			gb.pressed.connect(func(): _on_colour_group_picked(gid))
			g_row.add_child(gb)
		inner.add_child(g_row)
		head_h = 52.0 + 6.0
		max_h -= head_h

	var choices := _choices_for(cat)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.clip_contents = true
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", PICKER_ROW_GAP)
	scroll.add_child(rows)
	var cur := _current_id(cat)
	var sel_idx := -1
	for i in choices.size():
		var c: Dictionary = choices[i]
		var cid := str(c["id"])
		var b := Button.new()
		b.text = str(c["label"])
		b.custom_minimum_size = Vector2(0, PICKER_ROW_H)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.add_theme_font_size_override("font_size", 14)
		if c.has("chip"):
			b.icon = _color_chip(c["chip"])
		_style_row(b, cid == cur)
		if cid == cur:
			sel_idx = i
		b.pressed.connect(func(): _on_option_picked(cat, cid))
		rows.add_child(b)
	inner.add_child(scroll)

	var n := choices.size()
	var full_h := n * PICKER_ROW_H + maxf(0.0, n - 1.0) * PICKER_ROW_GAP
	var list_h := minf(max_h, full_h)
	scroll.custom_minimum_size = Vector2(0, list_h)
	holder.custom_minimum_size = Vector2(0, head_h + list_h)
	if sel_idx > 0:
		_scroll_to_row(scroll, sel_idx)
	return holder

## Bring the current option into view once the list has its size (one frame later).
func _scroll_to_row(scroll: ScrollContainer, idx: int) -> void:
	await get_tree().process_frame
	if is_instance_valid(scroll):
		scroll.scroll_vertical = int(maxf(0.0, idx * (PICKER_ROW_H + PICKER_ROW_GAP) - PICKER_ROW_H))

## Colour group pill inside the COLOUR list: switch group, keep the list open.
func _on_colour_group_picked(gid: String) -> void:
	SoundManager.play_confirm()
	active_colour = gid
	_queue_rebuild()

## Row tapped: apply it (preview updates at once), then close the list.
func _on_option_picked(cat: String, pid: String) -> void:
	if _closing:
		return
	SoundManager.play_confirm()
	active_tab = cat
	if cat == "color":
		_pick(str(_colour_group(active_colour)["look"]), pid)
	else:
		_pick(cat, pid)
	_queue_rebuild()

func _current_id(cat: String) -> String:
	if cat == "color":
		return str(look.get(str(_colour_group(active_colour)["look"]), ""))
	return str(look.get(cat, ""))

func _current_choice_label(cat: String) -> String:
	var cur := _current_id(cat)
	for c in _choices_for(cat):
		if str(c["id"]) == cur:
			return str(c["label"])
	return cur

## Options for one category from parts.json for the current body (same lists as before).
## Each entry is {id, label}; colours also carry "chip" (the swatch colour).
func _choices_for(cat: String) -> Array:
	var out: Array = []
	if cat == "color":
		var group := _colour_group(active_colour)
		for entry in AgentLookCompositor.list_for(str(group["list"])):
			if not (entry is Dictionary):
				continue
			var eid := str(entry.get("id", ""))
			if eid == "":
				continue
			out.append({"id": eid, "label": str(entry.get("label", eid)), "chip": _swatch_color(entry)})
		return out
	var body_id := str(look.get("body", "base"))
	for part in AgentLookCompositor.list_for(cat, body_id):
		if not (part is Dictionary):
			continue
		var pid := str(part.get("id", ""))
		if pid == "":
			continue
		out.append({"id": pid, "label": str(part.get("label", pid))})
	return out

## Small colour chip for the COLOUR label and list rows (thin light edge so dark colours show).
func _color_chip(col: Color) -> ImageTexture:
	var img := Image.create_empty(18, 18, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.85, 0.95, 1.0, 0.9))
	img.fill_rect(Rect2i(1, 1, 16, 16), col)
	return ImageTexture.create_from_image(img)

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

func _colour_group(group_id: String) -> Dictionary:
	for g in COLOUR_GROUPS:
		if g["id"] == group_id:
			return g
	return COLOUR_GROUPS[0]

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

# ---------------------------------------------------------------- styling
# Colours come from the current PULSE style (Global.THEMES "primary"). The shapes of the 8 styles
# (slant, cut corners, hard shadow) are added by ThemeKit, which wraps every new Button / Panel
# StyleBoxFlat when it enters the tree (main_controller.gd), so these boxes stay plain StyleBoxFlat.

func _theme_primary() -> Color:
	var th: Dictionary = Global.get_current_theme()
	return th.get("primary", Color(0.2, 0.85, 1.0))

func _style_ui() -> void:
	var pri := _theme_primary()
	var c_sb = StyleBoxFlat.new()
	c_sb.bg_color = Color(0.03, 0.07, 0.14, 0.96)
	c_sb.set_border_width_all(2)
	c_sb.border_color = Color(pri.r, pri.g, pri.b, 0.9)
	c_sb.set_corner_radius_all(10)
	c_sb.shadow_color = Color(pri.r, pri.g, pri.b, 0.25)
	c_sb.shadow_size = 12
	custom_card.add_theme_stylebox_override("panel", c_sb)

	var conf_sb = StyleBoxFlat.new()
	conf_sb.bg_color = Color(pri.r * 0.35, pri.g * 0.35, pri.b * 0.45 + 0.1, 0.95)
	conf_sb.set_border_width_all(2)
	conf_sb.border_width_bottom = 3
	conf_sb.border_color = pri
	conf_sb.set_corner_radius_all(8)
	confirm_btn.add_theme_stylebox_override("normal", conf_sb)
	confirm_btn.add_theme_stylebox_override("hover", conf_sb)
	confirm_btn.add_theme_stylebox_override("pressed", conf_sb)

## Gender buttons, tap labels and colour-group pills. Selected / open = filled with a bright edge.
func _style_pill(btn: Button, is_selected: bool) -> void:
	var pri := _theme_primary()
	var sb = StyleBoxFlat.new()
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	if is_selected:
		sb.bg_color = Color(pri.r * 0.3, pri.g * 0.3, pri.b * 0.3 + 0.08, 0.95)
		sb.set_border_width_all(2)
		sb.border_width_bottom = 3
		sb.border_color = pri
		btn.add_theme_color_override("font_color", Color.WHITE)
	else:
		sb.bg_color = Color(0.04, 0.08, 0.15, 0.9)
		sb.set_border_width_all(1)
		sb.border_width_bottom = 2
		sb.border_color = Color(pri.r, pri.g, pri.b, 0.4)
		btn.add_theme_color_override("font_color", pri.lerp(Color.WHITE, 0.55))
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)

## List rows: an accent bar on the left; the current choice is tinted and its bar is bright.
func _style_row(btn: Button, is_selected: bool) -> void:
	var pri := _theme_primary()
	var sb = StyleBoxFlat.new()
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 14
	sb.content_margin_right = 12
	sb.set_border_width_all(1)
	sb.border_width_left = 4
	if is_selected:
		sb.bg_color = Color(pri.r * 0.25, pri.g * 0.25, pri.b * 0.25 + 0.06, 0.95)
		sb.border_color = pri
		btn.add_theme_color_override("font_color", Color.WHITE)
	else:
		sb.bg_color = Color(0.035, 0.065, 0.12, 0.9)
		sb.border_color = Color(pri.r, pri.g, pri.b, 0.25)
		btn.add_theme_color_override("font_color", Color(0.75, 0.85, 0.95))
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)
