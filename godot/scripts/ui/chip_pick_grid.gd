extends VBoxContainer
class_name ChipPickGrid

## Tap-to-pick chip list (2026-11-26). Replaces the old swap / move-up / move-down steps.
## The player taps up to 3 chips. Each picked chip shows a 1, 2 or 3 badge in the order it
## was tapped: that is the play order. Tapping a picked chip again drops it.
## Copies of the same chip are separate cards, so 3 Cannons (a SUPER COMBO) can be picked.
## Used by the in-battle MY CHIPS drawer (order_drawer.gd) and the CHIPS tab (agent_tab.gd).

signal picks_changed(picked_ids: Array)
signal chip_inspected(chip_id: String)

const MAX_PICKS := 3
## Card height in game units. 1 unit is about 2.25 px on a 1080 wide phone, so 64 units is
## about 144 px (about 55 dp). The touch target rule is at least 48 dp.
const CARD_H := 64.0
const CARD_SCENE: PackedScene = preload("res://scenes/ui/components/battle_chip_pick_card.tscn")

@onready var _grid: GridContainer = get_node_or_null("%PickGrid")
@onready var _detail_panel: PanelContainer = get_node_or_null("%ChipDetailPanel")
@onready var _detail_title: Label = get_node_or_null("%DetailTitle")
@onready var _detail_body: Label = get_node_or_null("%DetailBody")

var columns: int = 2:
	set(val):
		columns = val
		if _grid:
			_grid.columns = columns
var _ids: Array = []          # one chip id per card
var _order: Array = []        # picked card indexes, in tap order
var _cards: Array = []
var _inspected_id: String = ""

func _ready() -> void:
	if _grid:
		_grid.columns = columns
		for c in _grid.get_children():
			_grid.remove_child(c)
			c.queue_free()

func show_initial_detail(pid: String) -> void:
	if not Global.battle_helper_enabled:
		if _detail_panel:
			_detail_panel.visible = false
		return
	_show_chip_detail(pid)

func hide_detail() -> void:
	if _detail_panel:
		_detail_panel.visible = false

func _show_chip_detail(pid: String) -> void:
	_inspected_id = PromptData.normalize_name(pid)
	if not _detail_panel:
		return
	if not Global.battle_helper_enabled:
		_detail_panel.visible = false
		return
	var pinfo: Dictionary = PromptData.get_effective_prompt(_inspected_id)
	var full_n: String = str(pinfo.get("name", _inspected_id))
	var ai_n: String = PromptData.get_ai_name(_inspected_id)
	var g_label: String = str(pinfo.get("grade_label", "Mk I"))
	var g_num: int = int(pinfo.get("grade", 1))
	var cost: int = int(round(float(pinfo.get("compute_cost", 70.0))))
	var tag: String = str(pinfo.get("tag", "Strike")).to_upper()
	var helper: String = PromptData.get_helper_text(_inspected_id)
	var perk: String = str(pinfo.get("perk", ""))
	var col: Color = chip_color(_inspected_id)
	if _detail_title:
		_detail_title.text = "%s (%s) %s [%s] • ⚡%d%%" % [ai_n.to_upper(), full_n, g_label, tag, cost]
		_detail_title.add_theme_color_override("font_color", col.lerp(Color.WHITE, 0.25))
	if _detail_body:
		var line: String = helper
		if g_num > 1 and perk != "":
			line += "  |  %s: %s" % [g_label, perk]
		if Global.is_net_shop_online():
			line += "  (Stock: x%d)" % Global.get_prompt_stock(_inspected_id)
		_detail_body.text = line
	var base := _detail_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if base:
		var sb := base.duplicate() as StyleBoxFlat
		sb.border_color = col
		_detail_panel.add_theme_stylebox_override("panel", sb)
	_detail_panel.visible = true
	chip_inspected.emit(_inspected_id)

## ids: chip ids, one per card. preselect: chip ids to pick at the start, in order.
func set_chips(ids: Array, preselect: Array = []) -> void:
	if _grid == null:
		return
	_ids = []
	for raw in ids:
		_ids.append(PromptData.normalize_name(str(raw)))
	_order = []
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	_cards = []
	for i in range(_ids.size()):
		var card := CARD_SCENE.instantiate() as Button
		_grid.add_child(card)
		card.setup(i, str(_ids[i]))
		card.card_pressed.connect(_on_card_pressed)
		_cards.append(card)
	for raw_pick in preselect:
		if _order.size() >= needed_count():
			break
		var want := PromptData.normalize_name(str(raw_pick))
		for i in range(_ids.size()):
			if str(_ids[i]) == want and not _order.has(i):
				_order.append(i)
				break
	_refresh()

## How many picks are needed: 3, or fewer when there are fewer than 3 cards.
func needed_count() -> int:
	return mini(MAX_PICKS, _ids.size())

func is_complete() -> bool:
	return _ids.size() > 0 and _order.size() >= needed_count()

func get_picked_ids() -> Array:
	var out: Array = []
	for i in _order:
		out.append(_ids[int(i)])
	return out

func picked_count() -> int:
	return _order.size()

func card_count() -> int:
	return _ids.size()

func clear_picks() -> void:
	_order = []
	_refresh()
	picks_changed.emit(get_picked_ids())

## Test hook: same as a tap on card idx.
func tap_card(idx: int) -> void:
	_on_card_pressed(idx)

func _on_card_pressed(idx: int) -> void:
	if idx < 0 or idx >= _ids.size():
		return
	_show_chip_detail(str(_ids[idx]))
	if _order.has(idx):
		_order.erase(idx)
		SoundManager.play_select()
	elif _order.size() < MAX_PICKS:
		_order.append(idx)
		SoundManager.play_confirm()
	else:
		SoundManager.play_cancel()   # 3 already picked: tap a picked chip to drop it first
		return
	_refresh()
	picks_changed.emit(get_picked_ids())

## Short effect text for a card, e.g. "40 dmg, lane".
static func short_effect(pinfo: Dictionary) -> String:
	var eff := str(pinfo.get("effect", ""))
	if eff != "":
		return eff
	var dmg := int(pinfo.get("dmg", pinfo.get("damage", 0)))
	if str(pinfo.get("kind", "")) == "Heal" and dmg > 0:
		return "+%d HP" % dmg
	if dmg > 0:
		return "%d dmg" % dmg
	return str(pinfo.get("tag", ""))

static func chip_color(pid: String) -> Color:
	var pinfo := PromptData.get_prompt(pid)
	var tag := str(pinfo.get("tag", "Strike"))
	var c = pinfo.get("color", null)
	if c is Color:
		return c
	return PromptData.TAG_COLORS.get(tag, Color(0.3, 0.85, 1.0))

func _refresh() -> void:
	var full := _order.size() >= MAX_PICKS
	for i in range(_cards.size()):
		var card = _cards[i]
		if not is_instance_valid(card):
			continue
		var pos := _order.find(i)
		card.set_pick_state(pos, full)
