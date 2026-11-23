extends RefCounted
class_name GridPanel

## Represents a single tile on the 3x6 Tensor Grid
enum PanelOwner { PLAYER, ENEMY }
enum PanelState { NORMAL, CRACKED, BROKEN, HAZARD }
enum HazardType { NONE, POISON, LAVA, ICE }

var row: int = 0
var col: int = 0
var panel_owner: PanelOwner = PanelOwner.PLAYER
var state: PanelState = PanelState.NORMAL
var hazard: HazardType = HazardType.NONE

var broken_duration: float = 7.0
var broken_timer: float = 0.0
var has_occupant: bool = false
var is_occupied: bool:
	get: return has_occupant
var crack_pending_break: bool = false

func _init(p_row: int, p_col: int, p_owner: PanelOwner) -> void:
	row = p_row
	col = p_col
	panel_owner = p_owner
	state = PanelState.NORMAL

func update(delta: float) -> void:
	if state == PanelState.BROKEN:
		broken_timer -= delta
		if broken_timer <= 0.0:
			restore()

func step_on() -> void:
	has_occupant = true
	if state == PanelState.CRACKED:
		crack_pending_break = true

func step_off() -> void:
	has_occupant = false
	if crack_pending_break:
		crack_pending_break = false
		break_panel()

func crack() -> void:
	if state == PanelState.NORMAL:
		state = PanelState.CRACKED

func break_panel() -> void:
	state = PanelState.BROKEN
	broken_timer = broken_duration

func restore() -> void:
	state = PanelState.NORMAL
	crack_pending_break = false
	broken_timer = 0.0

func steal(new_owner: PanelOwner) -> void:
	panel_owner = new_owner

func is_walkable(for_player: bool) -> bool:
	if state == PanelState.BROKEN:
		return false
	if for_player:
		return panel_owner == PanelOwner.PLAYER
	else:
		return panel_owner == PanelOwner.ENEMY

func get_panel_color() -> Color:
	match state:
		PanelState.BROKEN:
			return Color(0.04, 0.05, 0.08, 0.95)
		PanelState.CRACKED:
			if panel_owner == PanelOwner.PLAYER:
				return Color(0.3, 0.55, 0.85, 0.9)
			else:
				return Color(0.9, 0.45, 0.25, 0.9)
		_:
			if panel_owner == PanelOwner.PLAYER:
				return Color(0.12, 0.45, 0.88, 0.85)
			else:
				return Color(0.85, 0.22, 0.22, 0.85)

func get_border_color() -> Color:
	match state:
		PanelState.BROKEN:
			return Color(0.4, 0.1, 0.1, 0.6)
		PanelState.CRACKED:
			return Color(1.0, 0.85, 0.2, 1.0)
		_:
			return Color(0.35, 0.8, 1.0) if panel_owner == PanelOwner.PLAYER else Color(1.0, 0.5, 0.5)
