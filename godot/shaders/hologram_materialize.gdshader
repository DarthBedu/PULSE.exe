shader_type canvas_item;
render_mode unshaded;

uniform float reveal : hint_range(0.0, 1.0) = 1.0;
uniform float holo_mix : hint_range(0.0, 1.0) = 0.0;
uniform float jam_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 scan_color : source_color = vec4(0.28, 0.88, 1.0, 1.0);

varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	if (reveal >= 0.999 && holo_mix <= 0.001 && jam_amount <= 0.001) {
		vec4 base = texture(TEXTURE, UV);
		if (base.a <= 0.001) {
			discard;
		}
		COLOR = base * v_modulate;
	} else {
		vec2 uv = UV;
		if (jam_amount > 0.001) {
			float slice = floor(uv.y * 22.0);
			float tick = floor(TIME * 26.0);
			if (hash12(vec2(slice, tick)) > 1.0 - jam_amount * 0.55) {
				uv.x += (hash12(vec2(tick, slice + 3.0)) - 0.5) * 0.08 * jam_amount;
			}
		}

		vec4 tex = texture(TEXTURE, uv);
		if (tex.a <= 0.001 || UV.y > reveal) {
			discard;
		}

		vec3 rgb = tex.rgb;
		if (holo_mix > 0.001) {
			float scan = smoothstep(0.35, 0.95, sin(UV.y * 95.0 - TIME * 14.0));
			rgb += scan_color.rgb * scan * holo_mix * 0.28;
		}

		if (reveal < 0.995) {
			float edge = 1.0 - smoothstep(0.0, 0.032, abs(UV.y - reveal));
			rgb = mix(rgb, vec3(0.85, 0.98, 1.0), edge * 0.85);
		}

		if (jam_amount > 0.001) {
			float flick = step(0.65, hash12(vec2(floor(TIME * 20.0), 1.0)));
			rgb = mix(rgb, vec3(1.0, 0.18, 0.28), jam_amount * 0.45 * flick);
		}

		COLOR = vec4(rgb, tex.a) * v_modulate;
	}
}
