shader_type canvas_item;
render_mode unshaded, blend_add;

void fragment() {
	float hx = smoothstep(0.0, 0.30, UV.x) * smoothstep(1.0, 0.70, UV.x);
	float vy = smoothstep(0.0, 0.28, UV.y) * smoothstep(1.0, 0.90, UV.y);
	float ribbons = 0.72 + 0.28 * sin(UV.x * 24.0 + TIME * 1.3) * sin(UV.x * 11.0 - TIME * 0.8);
	float scan = 0.86 + 0.14 * sin(UV.y * 85.0 + TIME * 6.5);
	COLOR = vec4(COLOR.rgb, COLOR.a * hx * vy * ribbons * scan);
}
