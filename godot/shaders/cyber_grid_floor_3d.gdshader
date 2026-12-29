shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec4 grid_color : source_color = vec4(0.14, 0.78, 1.0, 1.0);
uniform vec4 bg_color : source_color = vec4(0.012, 0.02, 0.04, 1.0);
uniform float alarm_mix : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 g = UV * 36.0;
	vec2 f = abs(fract(g - 0.5) - 0.5) / max(fwidth(g), vec2(0.001));
	float line = 1.0 - min(min(f.x, f.y), 1.0);

	float dist = length(UV - vec2(0.5)) * 2.0;
	float radial_fade = 1.0 - smoothstep(0.25, 0.98, dist);
	float pulse = 0.72 + 0.28 * sin(dist * 18.0 - TIME * 2.2);

	vec3 col = mix(grid_color.rgb, vec3(1.0, 0.14, 0.26), alarm_mix);
	vec3 final_rgb = mix(bg_color.rgb, col, line * radial_fade * pulse * 0.75);
	ALBEDO = final_rgb;
}
