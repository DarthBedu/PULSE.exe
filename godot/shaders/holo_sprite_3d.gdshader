shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D albedo_tex : source_color, filter_nearest;
uniform vec4 uv_region = vec4(0.0, 0.0, 1.0, 1.0);
uniform float reveal : hint_range(0.0, 1.0) = 1.0;
uniform float holo_mix : hint_range(0.0, 1.0) = 0.0;
uniform float jam_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 scan_color : source_color = vec4(0.28, 0.88, 1.0, 1.0);

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = UV;
	if (jam_amount > 0.001) {
		float slice = floor(uv.y * 22.0);
		float tick = floor(TIME * 26.0);
		if (hash12(vec2(slice, tick)) > 1.0 - jam_amount * 0.55) {
			uv.x += (hash12(vec2(tick, slice + 3.0)) - 0.5) * 0.08 * jam_amount;
		}
	}

	vec2 sample_uv = uv_region.xy + uv * uv_region.zw;
	vec4 tex = texture(albedo_tex, sample_uv);
	if (tex.a < 0.1 || UV.y > reveal) {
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

	ALBEDO = rgb;
	ALPHA = tex.a;
}
