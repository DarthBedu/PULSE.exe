shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

uniform vec4 accent_color : source_color = vec4(0.24, 0.94, 1.0, 1.0);
uniform float opacity = 0.24;
uniform float scan_speed = 1.6;

void fragment() {
	vec2 q = floor(UV * vec2(16.0, 24.0)) / vec2(16.0, 24.0);
	float scan = step(0.45, fract(q.y * 6.0 - TIME * scan_speed));
	float fade_v = smoothstep(0.0, 0.18, q.y) * (1.0 - smoothstep(0.75, 1.0, q.y));
	float dither = 0.65 + 0.35 * scan;
	ALBEDO = accent_color.rgb * 1.25;
	ALPHA = clamp(fade_v * dither * opacity, 0.0, 1.0);
}
