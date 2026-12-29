extends Control
class_name TileGuideOverlay

## Swipeable Tensor Grid Tile Guide (4 Bonus Tiles + 5 Hazard Tiles).
## Used both in Subchapter 1.4's live tutorial and inside EnemyLibrary (Bestiary).

signal closed

const TILES: Array[Dictionary] = [
	{
		"id": "heal",
		"kind": "BONUS",
		"name": "HEAL TILE",
		"color": Color(0.25, 1.0, 0.55),
		"bg": Color(0.08, 0.36, 0.22),
		"effect": "Restores HP over time while standing on it.",
		"tip": "Step here between enemy volleys to recover integrity without spending a Patch prompt."
	},
	{
		"id": "overclock",
		"kind": "BONUS",
		"name": "OVERCLOCK TILE",
		"color": Color(1.0, 0.80, 0.20),
		"bg": Color(0.36, 0.22, 0.05),
		"effect": "+30% damage dealt while standing on it (lasts 14s, no defense penalty).",
		"tip": "Stand on Overclock before firing your Ultimate or a 3-Prompt Program Advance!"
	},
	{
		"id": "high",
		"kind": "BONUS",
		"name": "HIGH GROUND",
		"color": Color(0.68, 0.48, 1.0),
		"bg": Color(0.24, 0.14, 0.45),
		"effect": "+30% damage dealt, but +25% damage taken.",
		"tip": "High-risk offense: great for bursting down armored viruses, but step off before big hits."
	},
	{
		"id": "cover",
		"kind": "BONUS",
		"name": "COVER TILE",
		"color": Color(0.32, 0.85, 1.0),
		"bg": Color(0.10, 0.22, 0.34),
		"effect": "-40% damage taken, -25% damage dealt.",
		"tip": "Use Cover to tank heavy multi-lane sweeps when Guard is on cooldown."
	},
	{
		"id": "cracked",
		"kind": "HAZARD",
		"name": "CRACKED TILE",
		"color": Color(1.0, 0.70, 0.28),
		"bg": Color(0.26, 0.18, 0.10),
		"effect": "Breaks into an impassable hole once you step off it.",
		"tip": "Plan your lane swaps carefully so you don't trap yourself in a corner."
	},
	{
		"id": "spike",
		"kind": "HAZARD",
		"name": "SPIKE TRAP",
		"color": Color(1.0, 0.28, 0.35),
		"bg": Color(0.34, 0.08, 0.12),
		"effect": "Deals sharp contact damage when stepped on.",
		"tip": "Watch for Gatekeeper traps—sidestep around red spiked panels."
	},
	{
		"id": "poison",
		"kind": "HAZARD",
		"name": "POISON TILE",
		"color": Color(0.72, 0.32, 1.0),
		"bg": Color(0.22, 0.08, 0.34),
		"effect": "Deals periodic poison damage while standing on it.",
		"tip": "Never linger on purple toxic panels; keep moving across safe lanes."
	},
	{
		"id": "lava",
		"kind": "HAZARD",
		"name": "LAVA TILE",
		"color": Color(1.0, 0.38, 0.12),
		"bg": Color(0.38, 0.12, 0.04),
		"effect": "Heavy burn damage on contact and while standing.",
		"tip": "Avoid molten panels at all costs—even brief contact chunks your HP."
	},
	{
		"id": "ice",
		"kind": "HAZARD",
		"name": "ICE TILE",
		"color": Color(0.48, 0.90, 1.0),
		"bg": Color(0.10, 0.26, 0.38),
		"effect": "Slippery surface that slides movement across tiles.",
		"tip": "Expect extra momentum when stepping onto frost panels."
	}
]

var _idx: int = 0
var _swipe_start: Vector2 = Vector2.ZERO
var _swiping: bool = false

const GridTilePreviewScript = preload("res://scripts/ui/components/grid_tile_preview.gd")

@onready var _panel: PanelContainer = %Panel
@onready var _card: PanelContainer = %Card
@onready var _badge_lbl: Label = %BadgeLbl
@onready var _name_lbl: Label = %NameLbl
@onready var _effect_lbl: Label = %EffectLbl
@onready var _tip_lbl: Label = %TipLbl
@onready var _page_lbl: Label = %PageLbl
@onready var _preview_host: CenterContainer = %PreviewHost
@onready var _tile_preview: GridTilePreviewScript = %TilePreview
@onready var _dots_row: HBoxContainer = %DotsRow
@onready var _prev_btn: Button = %PrevBtn
@onready var _next_btn: Button = %NextBtn
@onready var _done_btn: Button = %DoneBtn


static func build_tile_preview(tile_def: Dictionary, p_size: Vector2) -> Control:
	var preview := GridTilePreviewScript.new()
	preview.setup(tile_def, p_size)
	return preview


func _ready() -> void:
	visible = false
	_card.gui_input.connect(_on_card_gui_input)
	_prev_btn.pressed.connect(func(): _step(-1))
	_done_btn.pressed.connect(close)
	_next_btn.pressed.connect(func(): _step(1))


func open(start_index: int = 0) -> void:
	_idx = clampi(start_index, 0, TILES.size() - 1)
	visible = true
	SoundManager.play_confirm()
	_render_card()


func close() -> void:
	SoundManager.play_confirm()
	visible = false
	closed.emit()


func _step(delta: int) -> void:
	SoundManager.play_select()
	_idx = (_idx + delta + TILES.size()) % TILES.size()
	_render_card()


func _on_card_gui_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if ev.pressed:
			_swiping = true
			_swipe_start = ev.position
		elif _swiping:
			_swiping = false
			var dx: float = ev.position.x - _swipe_start.x
			if absf(dx) > 40.0:
				_step(-1 if dx > 0.0 else 1)
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			_swiping = true
			_swipe_start = ev.position
		elif _swiping:
			_swiping = false
			var dx: float = ev.position.x - _swipe_start.x
			if absf(dx) > 40.0:
				_step(-1 if dx > 0.0 else 1)


func _render_card() -> void:
	var t: Dictionary = TILES[_idx]
	var col: Color = t.get("color", Color.CYAN)
	var kind := str(t.get("kind", "BONUS"))
	_badge_lbl.text = "[ %s ]" % kind
	_badge_lbl.add_theme_color_override("font_color", Color(0.30, 1.0, 0.58) if kind == "BONUS" else Color(1.0, 0.42, 0.38))
	_page_lbl.text = "%d / %d" % [_idx + 1, TILES.size()]
	_name_lbl.text = str(t.get("name", ""))
	_name_lbl.add_theme_color_override("font_color", col)
	_effect_lbl.text = str(t.get("effect", ""))
	_tip_lbl.text = "TIP: " + str(t.get("tip", ""))

	if _tile_preview:
		_tile_preview.setup(t, Vector2(150, 118))

	var dots := _dots_row.get_children()
	for i in range(dots.size()):
		var dot := dots[i] as ColorRect
		if dot:
			dot.custom_minimum_size = Vector2(14 if i == _idx else 6, 6)
			dot.color = col if i == _idx else Color(0.35, 0.45, 0.60, 0.5)
