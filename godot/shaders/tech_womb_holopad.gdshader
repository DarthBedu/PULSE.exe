shader_type canvas_item;
render_mode unshaded, blend_add;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float ang = atan(p.y, p.x);

	float clip = 1.0 - smoothstep(0.94, 1.0, r);
	float core = exp(-r * r * 3.8) * 0.45;

	float r1 = smoothstep(0.46, 0.49, r) * (1.0 - smoothstep(0.51, 0.54, r));
	float r2 = smoothstep(0.70, 0.73, r) * (1.0 - smoothstep(0.75, 0.78, r));
	float r3 = smoothstep(0.88, 0.91, r) * (1.0 - smoothstep(0.93, 0.96, r));

	float ticks_mid = step(0.2, sin(ang * 12.0 + TIME * 1.1));
	float ticks_out = step(0.35, sin(ang * 18.0 - TIME * 0.65));

	float pulse_r = fract(TIME * 0.55);
	float pulse_ring = smoothstep(pulse_r - 0.04, pulse_r, r) * (1.0 - smoothstep(pulse_r, pulse_r + 0.04, r)) * (1.0 - pulse_r);

	float alpha = (core + r1 * 0.75 + r2 * ticks_mid * 0.8 + r3 * ticks_out * 0.85 + pulse_ring * 0.6) * clip;
	COLOR = vec4(COLOR.rgb, COLOR.a * clamp(alpha, 0.0, 1.0));
}
