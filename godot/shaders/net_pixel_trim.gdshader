shader_type spatial;
render_mode cull_back;

uniform vec4 base_color : source_color = vec4(0.08, 0.13, 0.21, 1.0);
uniform vec4 trim_color : source_color = vec4(0.15, 0.23, 0.36, 1.0);
uniform vec4 accent_color : source_color = vec4(0.24, 0.92, 1.0, 1.0);
uniform float pixel_density = 40.0;
uniform float accent_strength = 0.28;
uniform vec3 player_world_pos = vec3(999.0, 0.0, 999.0);
uniform bool enable_player_fade = false;

varying vec3 v_world_pos;
varying vec3 v_world_norm;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.12);
	return fract(p.x * p.y);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (enable_player_fade) {
		vec3 p_torso = player_world_pos + vec3(0.0, 0.58, 0.0);
		vec3 to_cam = CAMERA_POSITION_WORLD - p_torso;
		float cam_dist = length(to_cam);
		vec3 cam_dir = to_cam / max(cam_dist, 0.001);
		vec3 rel = v_world_pos - p_torso;
		float along = dot(rel, cam_dir);
		if (along > 0.10 && along < cam_dist - 0.35) {
			vec3 perp = rel - cam_dir * along;
			float ray_d = length(vec3(perp.x, perp.y * 0.72, perp.z));
			if (ray_d < 0.72) {
				vec2 cell_px = floor(FRAGCOORD.xy * 0.5);
				if (ray_d < 0.44) {
					float bayer = mod(cell_px.x, 2.0) * 2.0 + mod(cell_px.y, 2.0) * 3.0;
					if (mod(bayer, 4.0) < 3.0) {
						discard;
					}
				} else if (mod(cell_px.x + cell_px.y, 2.0) < 0.5) {
					discard;
				}
			}
		}
	}
	// Triplanar world-space pixel grid so every curb, slab, stair, and tower shares uniform pixel density
	vec3 an = abs(v_world_norm);
	vec2 wp = (an.y > 0.6) ? v_world_pos.xz : ((an.x > 0.6) ? v_world_pos.zy : v_world_pos.xy);
	vec2 px = floor(wp * pixel_density) / pixel_density;
	vec2 cell = floor(px);
	vec2 uv = fract(px);

	float seam = clamp(step(uv.x, 0.08) + step(0.92, uv.x) + step(uv.y, 0.08) + step(0.92, uv.y), 0.0, 1.0);
	float hi = step(0.08, uv.y) * step(uv.y, 0.16) * (1.0 - seam);
	float rivet = step(0.14, uv.x) * step(uv.x, 0.22) * step(0.14, uv.y) * step(uv.y, 0.22);
	float h = hash21(cell);

	vec3 col = mix(base_color.rgb * (0.92 + h * 0.14), trim_color.rgb, hi * 0.65 + rivet * 0.45);
	col = mix(col, base_color.rgb * 0.55, seam * 0.85);

	// Subtle vertical weathering / AO darkening near base of vertical faces
	float is_vert = 1.0 - step(0.6, an.y);
	float base_ao = mix(1.0, 0.72 + 0.28 * smoothstep(0.0, 0.55, fract(v_world_pos.y + 0.02)), is_vert);
	col *= base_ao;

	// Subtle glowing micro-trace on vertical faces
	float trace = is_vert * step(0.46, uv.y) * step(uv.y, 0.54) * step(0.62, h);

	ALBEDO = col;
	ROUGHNESS = 0.72;
	METALLIC = 0.16;
	EMISSION = accent_color.rgb * (trace * accent_strength);
}
