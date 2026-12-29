extends Control

## UI audit tool: renders each screen at phone size (480x854) to a PNG and writes a metrics report
## (small touch targets, tiny text, text overflow, off-screen controls, overlapping buttons).
## Run: godot --rendering-driver opengl3 --path godot res://tools/ui_audit.tscn
## Output: office/ui_audit/<screen>.png and office/ui_audit/report.txt

const OUT_DIR: String = "C:/Work/pulse/office/ui_audit"
const VIEW: Vector2i = Vector2i(480, 854)
const MIN_TARGET: float = 52.0   # 48 dp on a 411 dp wide phone is about 56 units; 52 is the floor we accept
const MIN_FONT: int = 13

const SCREENS: Array = [
	"res://scenes/main/main.tscn",
	"res://scenes/tabs/main_tab.tscn",
	"res://scenes/tabs/agent_tab.tscn",
	"res://scenes/tabs/shop_tab.tscn",
	"res://scenes/tabs/talk_tab.tscn",
	"res://scenes/tabs/tensor_grid_hub.tscn",
	"res://scenes/tabs/net.tscn",
	"res://scenes/ui/theme_drawer.tscn",
	"res://scenes/ui/bottom_dock.tscn",
	"res://scenes/ui/top_nav_bar.tscn",
	"res://scenes/settings/settings_modal.tscn",
	"res://scenes/sector/sector_nav.tscn",
	"res://scenes/character/character_creation.tscn",
	"res://scenes/onboarding/character_creator.tscn",
	"res://scenes/encounter/encounter_alert.tscn",
	"res://scenes/story/story_dialogue.tscn",
	"res://scenes/battle/ready_staging_modal.tscn",
	"res://scenes/battle/order_drawer.tscn",
	"res://scenes/battle/victory_banner.tscn",
	"res://scenes/battle/port_in_overlay.tscn",
	"res://scenes/case_file/case_file_overlay.tscn",
	"res://scenes/battle/battle_hud.tscn",
]

var report: PackedStringArray = PackedStringArray()

func _ready() -> void:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("saves_blocked", true)
	printerr("AUDIT start")
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var win := get_window()
	win.size = Vector2i(VIEW.x, VIEW.y)
	for path in SCREENS:
		await _audit(path)
	var f := FileAccess.open(OUT_DIR + "/report.txt", FileAccess.WRITE)
	f.store_string("\n".join(report))
	f.close()
	printerr("AUDIT done")
	get_tree().quit()

func _audit(path: String) -> void:
	var name_s: String = path.get_file().get_basename()
	report.append("")
	report.append("=== %s ===" % name_s)
	if not ResourceLoader.exists(path):
		report.append("missing scene")
		return
	var ps: PackedScene = load(path)
	if ps == null:
		report.append("could not load")
		return
	var sv := SubViewport.new()
	sv.size = VIEW
	sv.transparent_bg = false
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.05, 0.08)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	sv.add_child(bg)
	var inst: Node = ps.instantiate()
	sv.add_child(inst)
	if inst is Control:
		(inst as Control).visible = true
		if (inst as Control).size.x < 10.0:
			(inst as Control).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Screens that stay hidden until opened: open them so the render shows what the player sees.
	if inst.has_method("open_creator"):
		inst.call("open_creator", false)
	elif name_s == "theme_drawer" and inst.has_method("open"):
		inst.call("open")
	elif name_s == "settings_modal" and inst.has_method("open"):
		inst.call("open")
	elif name_s == "order_drawer" and inst.has_method("open"):
		inst.call("open", ["Cannon", "Spread", "Sword", "Barrier", "Heal", "Jump"])
	elif name_s == "story_dialogue" and inst.has_method("play_chapter"):
		inst.call("play_chapter", 1)
	if name_s != "main":
		for i in range(2):
			await get_tree().process_frame
		var uim: Node = get_node_or_null("/root/UIManager")
		if uim != null and uim.has_method("style_ui_subtree"):
			uim.call("style_ui_subtree", inst)
	for i in range(14):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = sv.get_texture().get_image()
	img.save_png("%s/%s.png" % [OUT_DIR, name_s])
	_measure(inst, name_s)
	sv.queue_free()
	await get_tree().process_frame

func _walk(n: Node, out: Array) -> void:
	if n is Control and (n as Control).is_visible_in_tree():
		out.append(n)
	for c in n.get_children():
		_walk(c, out)

func _label_of(c: Control) -> String:
	if c is BaseButton and "text" in c:
		var t: String = str(c.text).replace("\n", " ")
		if t != "":
			return t.substr(0, 28)
	if c is Label or c is RichTextLabel:
		return str(c.text).replace("\n", " ").substr(0, 28)
	return ""

func _measure(root: Node, nm: String) -> void:
	var ctrls: Array = []
	_walk(root, ctrls)
	for c: Control in ctrls:
		if c is ScrollContainer:
			var sc := c as ScrollContainer
			var ch: Control = null
			for k in sc.get_children():
				if k is Control and not (k is ScrollBar):
					ch = k
			if ch != null:
				report.append("scroll %s: size %s, content min %s, content size %s, v-bar %s" % [sc.name, sc.size, ch.get_combined_minimum_size(), ch.size, sc.get_v_scroll_bar().visible])
	var vr := Rect2(Vector2.ZERO, Vector2(VIEW))
	var small: PackedStringArray = PackedStringArray()
	var tiny: PackedStringArray = PackedStringArray()
	var overflow: PackedStringArray = PackedStringArray()
	var off: PackedStringArray = PackedStringArray()
	var clickables: Array = []
	var n_click: int = 0
	var top_click: int = 0
	for c: Control in ctrls:
		var r: Rect2 = c.get_global_rect()
		if r.size.x < 1.0 or r.size.y < 1.0:
			continue
		var is_click: bool = (c is BaseButton and not (c as BaseButton).disabled) or c is Slider or c is LineEdit or c is TextEdit
		if is_click and c.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			n_click += 1
			clickables.append(c)
			if r.position.y + r.size.y * 0.5 < VIEW.y * 0.25:
				top_click += 1
			if r.size.y < MIN_TARGET or r.size.x < MIN_TARGET:
				small.append("  %s [%s] %dx%d at y=%d" % [c.name, _label_of(c), int(r.size.x), int(r.size.y), int(r.position.y)])
		if c is Label or c is BaseButton or c is RichTextLabel:
			var fs: int = c.get_theme_font_size("font_size")
			if fs > 0 and fs < MIN_FONT and _label_of(c) != "":
				tiny.append("  %s [%s] font %d" % [c.name, _label_of(c), fs])
			if (c is Label or c is BaseButton) and "text" in c and str(c.text) != "":
				var ms: Vector2 = c.get_minimum_size()
				var wraps: bool = (c is Label and (c as Label).autowrap_mode != TextServer.AUTOWRAP_OFF)
				if not wraps and ms.x > r.size.x + 2.0 and not ("clip_text" in c and c.clip_text):
					overflow.append("  %s [%s] needs %dpx has %dpx" % [c.name, _label_of(c), int(ms.x), int(r.size.x)])
				elif "clip_text" in c and c.clip_text and ms.x > r.size.x + 2.0 and not wraps:
					overflow.append("  %s [%s] CLIPPED (needs %d has %d)" % [c.name, _label_of(c), int(ms.x), int(r.size.x)])
		if (r.position.x < -2.0 or r.position.y < -2.0 or r.end.x > VIEW.x + 2.0 or r.end.y > VIEW.y + 2.0) and not (c is ScrollContainer) and r.size.x < 2000.0:
			if c is BaseButton or c is Label:
				off.append("  %s [%s] rect %s" % [c.name, _label_of(c), str(r)])
	var overlaps: PackedStringArray = PackedStringArray()
	for i in range(clickables.size()):
		for j in range(i + 1, clickables.size()):
			var a: Control = clickables[i]
			var b: Control = clickables[j]
			if a.is_ancestor_of(b) or b.is_ancestor_of(a):
				continue
			var ra: Rect2 = a.get_global_rect()
			var rb: Rect2 = b.get_global_rect()
			var inter: Rect2 = ra.intersection(rb)
			if inter.size.x > 0.0 and inter.size.y > 0.0:
				var frac: float = (inter.size.x * inter.size.y) / minf(ra.size.x * ra.size.y, rb.size.x * rb.size.y)
				if frac > 0.3:
					overlaps.append("  %s [%s] overlaps %s [%s] %d%%" % [a.name, _label_of(a), b.name, _label_of(b), int(frac * 100.0)])
	report.append("controls visible: %d, clickable: %d, clickable in top quarter (hard thumb reach): %d" % [ctrls.size(), n_click, top_click])
	_section("SMALL TOUCH TARGETS (< %d)" % int(MIN_TARGET), small)
	_section("TINY TEXT (< %d)" % MIN_FONT, tiny)
	_section("TEXT OVERFLOW / CLIPPED", overflow)
	_section("OFF SCREEN", off)
	_section("OVERLAPPING BUTTONS", overlaps)

func _section(title: String, lines: PackedStringArray) -> void:
	if lines.is_empty():
		return
	report.append("%s: %d" % [title, lines.size()])
	for i in range(mini(lines.size(), 25)):
		report.append(lines[i])
	if lines.size() > 25:
		report.append("  ... %d more" % (lines.size() - 25))
