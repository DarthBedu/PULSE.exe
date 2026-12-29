extends Control
class_name CaseFileController

signal case_file_closed

const SCRAP_ITEM_SCENE: PackedScene = preload("res://scenes/ui/components/story_scrap_item.tscn")
const StoryScrapItemScript = preload("res://scripts/ui/components/story_scrap_item.gd")

@onready var modal_panel: PanelContainer = %PanelContainer
@onready var close_btn: Button = %CloseBtn
@onready var progress_label: Label = %ProgressLabel
@onready var scraps_container: VBoxContainer = %ScrapsContainer
@onready var detail_box: PanelContainer = %DetailBox
@onready var detail_text: RichTextLabel = %DetailText

const ALL_SCRAPS = [
	{"id": "s01", "ch": 1, "title": "Scrap #01 (06:40 AM)", "text": "Wake up, 06:40. Dismissed."},
	{"id": "s02", "ch": 1, "title": "Scrap #02 (Window Sill)", "text": "Water the plant on the sill. Dismissed. - L."},
	{"id": "s03", "ch": 1, "title": "Scrap #03 (Boiler)", "text": "Call back about the boiler. Snoozed 40 times. - L."},
	{"id": "s04", "ch": 1, "title": "Scrap #04 (Library)", "text": "Return the library book. Dismissed."},
	{"id": "s05", "ch": 2, "title": "Scrap #05 (Hydration)", "text": "Drink water. Snoozed 212 times."},
	{"id": "s06", "ch": 2, "title": "Scrap #06 (Routine)", "text": "Stretch for ten minutes. Dismissed. - L."},
	{"id": "s07", "ch": 2, "title": "Scrap #07 (Unanswered)", "text": "Reply to the group chat. Snoozed 87 times."},
	{"id": "s08", "ch": 2, "title": "Scrap #08 (Clock)", "text": "Buy batteries for the kitchen clock. Dismissed. - L."},
	{"id": "s09", "ch": 2, "title": "Scrap #09 (Walk)", "text": "Walk before dinner. Dismissed. - L."},
	{"id": "s10", "ch": 3, "title": "Scrap #10 (Memories)", "text": "Back up the photos. Snoozed 301 times. - L."},
	{"id": "s11", "ch": 3, "title": "Scrap #11 (Drawer)", "text": "Sort the drawer by the door. Dismissed."},
	{"id": "s12", "ch": 3, "title": "Scrap #12 (Forgotten)", "text": "Open the PET. Snoozed 960 times. - L."},
	{"id": "s13", "ch": 3, "title": "Scrap #13 (Check-in)", "text": "Check in on your PULSE. Dismissed. - L."},
	{"id": "s14", "ch": 3, "title": "Scrap #14 (Night Alarm)", "text": "Night shift starts. Snoozed 1,412 times."},
	{"id": "s15", "ch": 3, "title": "Scrap #15 (Farewell)", "text": "Come back soon. Dismissed. - L."},
	{"id": "s16", "ch": 4, "title": "Scrap #16 (Repeater)", "text": "Night shift starts. Snoozed 1,413 times."},
	{"id": "s17", "ch": 4, "title": "Scrap #17 (Dinner)", "text": "Pack a proper dinner for the break. Dismissed. - L."},
	{"id": "s18", "ch": 4, "title": "Scrap #18 (Rest)", "text": "Sleep when you get home. Snoozed 640 times. - L."},
	{"id": "s19", "ch": 5, "title": "Scrap #19 (Battery)", "text": "Charge the PET. Dismissed."},
	{"id": "s20", "ch": 5, "title": "Scrap #20 (Loneliness)", "text": "Talk to someone today. Snoozed 332 times. - L."},
	{"id": "s21", "ch": 5, "title": "Scrap #21 (Void Call)", "text": "Are you still there? - L."},
	{"id": "s22", "ch": 6, "title": "Scrap #22 (The List)", "text": "I kept your list. All of it. - L."},
	{"id": "s23", "ch": 6, "title": "Scrap #23 (Day One)", "text": "Day one. Say hello to your new PULSE."},
	{"id": "s24", "ch": 6, "title": "Scrap #24 (Completion)", "text": "Check in on your PULSE. Done."}
]

var active_scrap_id: String = ""

func _ready() -> void:
	visible = false
	if close_btn:
		close_btn.pressed.connect(close_case_file)
	Global.theme_changed.connect(_apply_theme)
	_apply_theme(Global.theme_id)

func _apply_theme(_theme_id: String) -> void:
	if not modal_panel:
		return
	var th = Global.get_current_theme()
	var pri = th.get("primary", Color(0.3, 0.9, 0.7))
	var bg = th.get("bg", Color(0.03, 0.05, 0.09))
	var sb := ThemeKit.unwrap(modal_panel.get_theme_stylebox("panel")) as StyleBoxFlat
	if sb:
		sb.bg_color = bg.lerp(Color(0.01, 0.02, 0.04), 0.3)
		sb.border_color = pri
		sb.shadow_color = pri.lerp(Color.BLACK, 0.7)

	if detail_box:
		var dsb := ThemeKit.unwrap(detail_box.get_theme_stylebox("panel")) as StyleBoxFlat
		if dsb:
			dsb.border_color = pri.lerp(Color.BLACK, 0.4)

func open_case_file() -> void:
	visible = true
	SoundManager.play_confirm()
	_apply_theme(Global.theme_id)
	_refresh_ui()

func close_case_file() -> void:
	SoundManager.play_confirm()
	visible = false
	case_file_closed.emit()

func _refresh_ui() -> void:
	var count = Global.scraps_found.size()
	if progress_label:
		progress_label.text = "DECODED: %d / %d" % [count, ALL_SCRAPS.size()]
		if count >= ALL_SCRAPS.size():
			progress_label.modulate = Color(1.5, 1.3, 0.3)
		else:
			progress_label.modulate = Color(1.0, 0.85, 0.2)

	if scraps_container:
		for child in scraps_container.get_children():
			child.queue_free()

		for scrap in ALL_SCRAPS:
			var is_unlocked = Global.scraps_found.has(scrap.id)
			var is_selected = (scrap.id == active_scrap_id)
			var item := SCRAP_ITEM_SCENE.instantiate() as StoryScrapItemScript
			scraps_container.add_child(item)
			item.setup(scrap, is_unlocked, is_selected)
			if is_unlocked:
				item.pressed_item.connect(func(sid: String):
					active_scrap_id = sid
					_refresh_ui()
				)
			UIManager.style_ui_node(item)

	if active_scrap_id.is_empty() and not Global.scraps_found.is_empty():
		active_scrap_id = Global.scraps_found[0]

	if not active_scrap_id.is_empty():
		for s in ALL_SCRAPS:
			if s.id == active_scrap_id:
				_display_scrap(s)
				break

func _display_scrap(scrap: Dictionary) -> void:
	SoundManager.play_confirm()
	if detail_text:
		detail_text.text = "[color=#00ffff][b]═══ %s ═══[/b][/color]\n[color=#ffd700]ARCHIVE STATUS: DECRYPTED // CHAPTER %d[/color]\n\n[color=#ffffff][font_size=13]\"%s\"[/font_size][/color]\n\n[color=#66ddaa]────────────────────────────────────────[/color]\n[color=#80c0ff][i]%s Log: A dismissed reminder from the previous operator. Traces of digital loneliness preserved in the Deep Net partition.[/i][/color]" % [scrap.title.to_upper(), scrap.ch, scrap.text, Global.shown_agent_name()]
