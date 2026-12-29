shader_type canvas_item;
render_mode unshaded;

uniform vec4 accent_color : source_color = vec4(0.2, 0.85, 1.0, 1.0);
uniform float alarm_mix : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 grid_uv = UV * vec2(12.0, 22.0);
	vec2 f = fract(grid_uv) - 0.5;
	float d = abs(f.x) + abs(f.y);
	float diamond = 1.0 - smoothstep(0.45, 0.50, d);
	float edge = smoothstep(0.44, 0.48, d) * (1.0 - smoothstep(0.48, 0.52, d));

	float scan_wave = 0.5 + 0.5 * sin(UV.y * 10.0 + TIME * 1.6);
	float radial = exp(-length((UV - vec2(0.5, 0.42)) * vec2(1.1, 0.9)) * 2.4);

	float strobe = mix(1.0, 0.75 + 0.25 * sin(TIME * 12.0), step(0.05, alarm_mix));
	vec3 col = mix(accent_color.rgb, vec3(1.0, 0.12, 0.22), alarm_mix) * strobe;

	float alpha = (edge * 0.16 + diamond * 0.03 * scan_wave + radial * 0.14) * clamp(radial * 1.4 + 0.15, 0.0, 1.0);
	COLOR = vec4(col, clamp(alpha, 0.0, 0.28));
}
