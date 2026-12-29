shader_type spatial;
render_mode depth_draw_never, cull_disabled;

uniform vec4 accent_color : source_color = vec4(0.2, 0.9, 1.0, 1.0);
uniform float scroll_speed = 1.35;
uniform float length_units = 4.0;
uniform float opacity = 0.62;

void fragment() {
	// Pixel-quantized UV to match crisp pixel-art floor tiles
	float qx = floor(UV.x * 16.0) / 16.0;
	float qy = floor(UV.y * max(8.0, length_units * 12.0)) / max(8.0, length_units * 12.0);

	float end_fade = smoothstep(0.0, 0.08, qy) * smoothstep(1.0, 0.92, qy);
	float cx = abs(qx - 0.5) * 2.0;

	// Recessed dark weathered iron rail edges
	float rail = step(0.80, cx) * (0.70 + 0.30 * step(0.30, fract(qy * length_units * 1.5)));
	// Subtle cross-ties
	float tie = step(0.86, fract(qy * length_units * 1.0)) * (1.0 - step(0.76, cx)) * 0.20;

	// Muted inner signal filament seated inside pavement
	float p_fwd = step(0.84, fract(qy * length_units * 0.5 - TIME * scroll_speed * 0.40));
	float p_rev = step(0.84, fract(qy * length_units * 0.5 + TIME * scroll_speed * 0.40));
	float center_track = (1.0 - step(0.18, cx));
	float filament = center_track * 0.28 + (p_fwd + p_rev) * 0.32 * center_track;

	vec3 rail_col = vec3(0.14, 0.15, 0.21);
	vec3 sig_col = accent_color.rgb * 0.85;
	float track_mask = clamp(rail * 0.65 + tie + 0.12, 0.0, 1.0);
	ALBEDO = mix(rail_col, sig_col, clamp(filament * 1.35, 0.0, 1.0));
	ROUGHNESS = 0.82;
	METALLIC = 0.18;
	EMISSION = sig_col * (filament * 0.38);
	ALPHA = clamp((track_mask * 0.55 + filament * 0.45) * end_fade * opacity * 0.42, 0.0, 0.65);
}
