class_name SheetKit

## Turns a centered pop-up into a bottom sheet, so one thumb reaches its buttons.
## Works on the common pattern: root Control > Backdrop + CenterContainer > PanelContainer.
## The node tree is NOT changed (scripts keep their $CenterContainer/... paths); only the anchors move.
## Call it from the pop-up's _ready().
##   dock_bottom(self)                     small sheet, as tall as its content
##   dock_bottom(self, true)               tall sheet: fills the screen except a strip at the top
##   dock_bottom(self, true, 56.0, Callable(self, "close"))   also close when the dark area is tapped

const GAP: float = 8.0

## Android gesture navigation lets you swipe up from the bottom edge (home / app switch). Android does not
## report that strip as a "safe area", so buttons placed there get swallowed by the gesture.
## Keep every tap target above this height (screen units; 32 is about 27 dp).
const GESTURE_MIN: float = 32.0

## Bottom inset to use everywhere: the real safe-area inset, but never less than GESTURE_MIN on Android.
static func bottom_inset(real_bottom: float) -> float:
	if OS.get_name() == "Android":
		return maxf(real_bottom, GESTURE_MIN)
	return real_bottom

## left, top, right, bottom safe-area insets in viewport units (zero on desktop and headless).
static func safe_insets(ctrl: Control) -> Vector4:
	var out: Vector4 = Vector4.ZERO
	if ctrl == null or not ctrl.is_inside_tree() or DisplayServer.get_name() == "headless":
		return out
	var vp: Vector2 = ctrl.get_viewport_rect().size
	var win: Vector2i = DisplayServer.window_get_size()
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	if win.x > 0 and win.y > 0 and safe.size.x > 0 and safe.size.y > 0 and vp.x > 0.0 and vp.y > 0.0:
		var sx: float = vp.x / float(win.x)
		var sy: float = vp.y / float(win.y)
		out.x = maxf(0.0, float(safe.position.x) * sx)
		out.y = maxf(0.0, float(safe.position.y) * sy)
		out.z = maxf(0.0, float(win.x - (safe.position.x + safe.size.x)) * sx)
		out.w = maxf(0.0, float(win.y - (safe.position.y + safe.size.y)) * sy)
	out.w = bottom_inset(out.w)
	return out

static func dock_bottom(root: Control, full_height: bool = false, top_gap: float = 56.0, backdrop_tap: Callable = Callable()) -> void:
	if root == null:
		return
	var cc: Control = root.get_node_or_null("CenterContainer") as Control
	if cc == null or cc.get_child_count() == 0:
		return
	var panel: Control = cc.get_child(0) as Control
	if panel == null:
		return
	panel.set_meta("modal_opaque", true)
	var vp: Vector2 = root.get_viewport_rect().size
	var safe: Vector4 = safe_insets(root)
	var bottom: float = safe.w + GAP
	# Anchors first, then offsets (setting an anchor can move the offsets).
	cc.anchor_left = 0.0
	cc.anchor_right = 1.0
	cc.anchor_top = 1.0
	cc.anchor_bottom = 1.0
	cc.offset_left = 0.0
	cc.offset_right = 0.0
	cc.offset_bottom = -bottom
	cc.offset_top = -bottom - 1.0
	cc.grow_vertical = Control.GROW_DIRECTION_BEGIN
	# The CenterContainer centers its child at the child's minimum size, so set that size.
	var want_w: float = vp.x - 2.0 * GAP - safe.x - safe.z
	var ms: Vector2 = panel.custom_minimum_size
	ms.x = want_w
	if full_height:
		ms.y = maxf(ms.y, vp.y - safe.y - top_gap - bottom)
	panel.custom_minimum_size = ms
	if backdrop_tap.is_valid():
		var bd: Control = root.get_node_or_null("Backdrop") as Control
		if bd != null:
			bd.mouse_filter = Control.MOUSE_FILTER_STOP
			var last_frame: Array[int] = [-1]   # a touch can arrive as touch AND emulated mouse: act once
			bd.gui_input.connect(func(ev: InputEvent) -> void:
				var hit: bool = (ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed) \
					or (ev is InputEventScreenTouch and (ev as InputEventScreenTouch).pressed)
				if hit and last_frame[0] != Engine.get_process_frames():
					last_frame[0] = Engine.get_process_frames()
					backdrop_tap.call()
			)
