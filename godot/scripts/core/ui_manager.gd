extends Node

## Global UIManager autoload — manages scoped UI styling (ThemeKit/UiFloor/UiFx),
## lazy overlay instantiation, Android back-stack, and background shader / 3D viewport power gating.

var _overlay_stack: Array[Dictionary] = []
var _overlay_cache: Dictionary = {}
var _menu_fx: ColorRect = null
var _battle_hud: Control = null
var _in_battle: bool = false
var _toast_layer: CanvasLayer = null
var _toast_panel: PanelContainer = null
var _toast_lbl: Label = null
var _toast_tween: Tween = null


func register_shell_nodes(menu_fx: ColorRect, battle_hud: Control) -> void:
	_menu_fx = menu_fx
	_battle_hud = battle_hud
	if not Global.theme_changed.is_connected(_on_theme_changed):
		Global.theme_changed.connect(_on_theme_changed)
	if Global.has_signal("graphics_quality_changed") and not Global.graphics_quality_changed.is_connected(_on_theme_changed):
		Global.graphics_quality_changed.connect(_on_theme_changed)
	set_battle_active(false)


func _on_theme_changed(_theme_id: String) -> void:
	_update_menu_fx_power()


func set_battle_active(active: bool) -> void:
	_in_battle = active
	_update_menu_fx_power()
	if is_instance_valid(_battle_hud) and _battle_hud.has_method("set_viewport_rendering_enabled"):
		_battle_hud.set_viewport_rendering_enabled(active)


func _update_menu_fx_power() -> void:
	if not is_instance_valid(_menu_fx):
		return
	var allow_fx: bool = bool(Global.get_graphics_profile().get("menu_fx", true)) if Global.has_method("get_graphics_profile") else true
	var should_run := (not _in_battle) and (not Global.battery_saver) and allow_fx
	_menu_fx.visible = should_run
	_menu_fx.process_mode = Node.PROCESS_MODE_INHERIT if should_run else Node.PROCESS_MODE_DISABLED


## Applies ThemeKit, UiFloor, UiFx button juice, and UiBg panel glow ONLY to a UI subtree.
## Avoids global SceneTree.node_added hooks firing on 3D battle projectiles/particles/labels.
func style_ui_subtree(root: Node) -> void:
	if root == null or not is_instance_valid(root):
		return
	ThemeKit.apply_tree(root)
	UiFloor.apply_tree(root)
	UiBg.glow_panels(root)
	for btn in root.find_children("*", "Button", true, false):
		UiFx.juice_button(btn as Button)


func style_ui_node(n: Node) -> void:
	if n == null or not is_instance_valid(n):
		return
	if n is Button or n is Panel or n is PanelContainer:
		ThemeKit.apply_node(n)
	if n is Control:
		UiFloor.apply_node(n)
	if n is Button:
		UiFx.juice_button(n as Button)
	if n is PanelContainer:
		UiBg._glow_one(n as PanelContainer)


## Lazily instantiates an overlay scene when first requested and styles its UI subtree.
func get_or_create_overlay(key: StringName, scene_path: String, parent: Node) -> Node:
	var existing = _overlay_cache.get(key, null)
	if is_instance_valid(existing):
		return existing
	var packed := load(scene_path) as PackedScene
	if packed == null:
		push_warning("UIManager: Failed to load overlay scene '%s'" % scene_path)
		return null
	var inst := packed.instantiate()
	inst.visible = false
	if parent:
		parent.add_child(inst)
	_overlay_cache[key] = inst
	style_ui_subtree.call_deferred(inst)
	return inst


func push_overlay(overlay_id: StringName, node: CanvasItem, close_cb: Callable = Callable()) -> void:
	if node == null or not is_instance_valid(node):
		return
	# Remove duplicate entry if already on stack
	pop_overlay(overlay_id, false)
	_overlay_stack.append({
		"id": overlay_id,
		"node": node,
		"close": close_cb
	})
	EventManager.overlay_opened.emit(overlay_id)


func pop_overlay(overlay_id: StringName, emit_closed: bool = true) -> void:
	for i in range(_overlay_stack.size() - 1, -1, -1):
		if _overlay_stack[i]["id"] == overlay_id:
			_overlay_stack.remove_at(i)
			if emit_closed:
				EventManager.overlay_closed.emit(overlay_id)
			return


func has_open_overlay() -> bool:
	for entry in _overlay_stack:
		var node = entry.get("node", null)
		if is_instance_valid(node) and node.visible:
			return true
	return false


func handle_back() -> bool:
	for i in range(_overlay_stack.size() - 1, -1, -1):
		var entry: Dictionary = _overlay_stack[i]
		var node = entry.get("node", null)
		if not is_instance_valid(node) or not node.visible:
			_overlay_stack.remove_at(i)
			continue
		var cb: Callable = entry.get("close", Callable())
		var oid: StringName = entry.get("id", &"")
		_overlay_stack.remove_at(i)
		if cb.is_valid():
			cb.call()
		else:
			node.visible = false
		EventManager.overlay_closed.emit(oid)
		return true
	return false


func show_toast(message: String, duration: float = 2.4) -> void:
	if _toast_layer == null or not is_instance_valid(_toast_layer):
		_toast_layer = CanvasLayer.new()
		_toast_layer.name = "ToastLayer"
		_toast_layer.layer = 120
		add_child(_toast_layer)

		var anchor := Control.new()
		anchor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_toast_layer.add_child(anchor)

		_toast_panel = PanelContainer.new()
		_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_toast_panel.set_meta("modal_opaque", true)
		_toast_panel.set_meta("tk_skip", true)
		_toast_panel.anchor_left = 0.06
		_toast_panel.anchor_right = 0.94
		_toast_panel.anchor_top = 0.0
		_toast_panel.anchor_bottom = 0.0
		_toast_panel.offset_top = 56.0
		_toast_panel.offset_bottom = 102.0
		var th: Dictionary = Global.get_current_theme()
		var pri: Color = th.get("primary", Color(0.25, 0.85, 1.0))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.03, 0.06, 0.12, 0.96)
		sb.border_color = pri
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(8)
		sb.set_content_margin_all(10)
		_toast_panel.add_theme_stylebox_override("panel", sb)
		anchor.add_child(_toast_panel)

		_toast_lbl = Label.new()
		_toast_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_toast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_toast_lbl.add_theme_font_size_override("font_size", 13)
		_toast_lbl.add_theme_color_override("font_color", Color.WHITE)
		_toast_panel.add_child(_toast_lbl)
	elif is_instance_valid(_toast_panel):
		var cur_sb: StyleBox = _toast_panel.get_theme_stylebox("panel")
		if cur_sb is StyleBoxFlat:
			var th_now: Dictionary = Global.get_current_theme()
			(cur_sb as StyleBoxFlat).border_color = th_now.get("primary", Color(0.25, 0.85, 1.0))

	if _toast_lbl:
		_toast_lbl.text = message
	_toast_panel.visible = true
	_toast_panel.modulate.a = 0.0
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast_panel, "modulate:a", 1.0, 0.15)
	_toast_tween.tween_interval(duration)
	_toast_tween.tween_property(_toast_panel, "modulate:a", 0.0, 0.25)
	_toast_tween.tween_callback(func():
		if is_instance_valid(_toast_panel):
			_toast_panel.visible = false
	)
