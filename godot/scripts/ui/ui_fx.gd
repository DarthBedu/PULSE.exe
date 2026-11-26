class_name UiFx
extends RefCounted
## Small animation helpers so buttons and panels feel alive. No scene changes needed.

## Press squash, release bounce and a soft glow flash on any Button.
static func juice_button(b: Button) -> void:
	if b == null or b.has_meta("_fx"):
		return
	b.set_meta("_fx", true)
	b.pivot_offset = b.size * 0.5
	b.resized.connect(func(): b.pivot_offset = b.size * 0.5)
	b.button_down.connect(func():
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(0.94, 0.94), 0.06).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(b, "modulate", Color(1.35, 1.35, 1.5), 0.06)
	)
	b.button_up.connect(func():
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(1.04, 1.04), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "scale", Vector2.ONE, 0.10)
		tw.parallel().tween_property(b, "modulate", Color.WHITE, 0.18)
	)

## Fade a screen in when its tab is shown (fade only: moving it would break anchored layouts).
static func enter_screen(c: Control) -> void:
	if c == null:
		return
	c.modulate.a = 0.0
	c.create_tween().tween_property(c, "modulate:a", 1.0, 0.2)

## Slow breathing glow on a call-to-action button (PORT IN).
static func pulse_glow(c: Control) -> void:
	if c == null or c.has_meta("_pulse"):
		return
	c.set_meta("_pulse", true)
	var tw := c.create_tween().set_loops()
	tw.tween_property(c, "self_modulate", Color(1.2, 1.2, 1.2), 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(c, "self_modulate", Color.WHITE, 0.9).set_trans(Tween.TRANS_SINE)
