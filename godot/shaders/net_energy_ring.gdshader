shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

uniform vec4 accent_color : source_color = vec4(0.2, 0.92, 1.0, 1.0);
uniform int mode : hint_range(0, 2) = 0;
uniform float intensity = 0.72;
uniform float speed = 1.2;

void fragment() {
	vec2 q = floor(UV * 32.0) / 32.0;
	float val = 0.0;
	if (mode == 0) {
		float d = length(q - vec2(0.5)) * 2.0;
		float glow = pow(clamp(1.0 - d, 0.0, 1.0), 2.2);
		// Quantize alpha into 5 clean pixel bands for cohesive HD-2D light pools
		val = floor(glow * 5.0) / 5.0 * (0.9 + 0.1 * sin(TIME * speed * 2.0));
	} else if (mode == 1) {
		float d = length(q - vec2(0.5)) * 2.0;
		float wave = fract(d * 2.2 - TIME * speed * 0.65);
		float ring = step(0.76, wave) * (1.0 - step(0.94, wave));
		float fade = clamp(1.0 - d, 0.0, 1.0);
		val = ring * fade;
	} else {
		float edge_x = step(0.06, q.x) * (1.0 - step(0.94, q.x));
		float edge_y = step(0.06, q.y) * (1.0 - step(0.94, q.y));
		float bars = step(0.45, fract(q.y * 10.0 - TIME * speed * 0.85));
		float shimmer = 0.68 + 0.32 * sin(q.x * 12.0 + TIME * speed * 1.4);
		val = (0.24 + bars * 0.42 * shimmer) * edge_x * edge_y;
	}
	ALBEDO = accent_color.rgb * 1.28;
	ALPHA = clamp(val * intensity, 0.0, 1.0);
}
