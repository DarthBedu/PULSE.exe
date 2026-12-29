shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_disable;
uniform vec4 modulate_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 env_tint : source_color = vec4(0.94, 0.85, 0.88, 1.0);
uniform float env_harmony : hint_range(0.0, 0.4) = 0.12;
uniform vec4 highlight_color : source_color = vec4(1.0, 0.80, 0.34, 1.0);
uniform float highlight_amount : hint_range(0.0, 1.0) = 0.0;
uniform float emission_boost : hint_range(0.0, 1.5) = 0.28;
uniform float light_wrap : hint_range(0.0, 1.0) = 0.10;
uniform float alpha_scissor : hint_range(0.0, 1.0) = 0.5;
uniform vec3 player_world_pos = vec3(999.0, 0.0, 999.0);
uniform bool enable_player_fade = false;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (UV.x < 0.0 || UV.x > 1.0 || UV.y < 0.0 || UV.y > 1.0) {
		discard;
	}
	vec4 tex = texture(albedo_tex, UV);
	if (tex.a < alpha_scissor) {
		discard;
	}
	if (enable_player_fade) {
		vec3 p_torso = player_world_pos + vec3(0.0, 0.56, 0.0);
		vec3 to_cam = CAMERA_POSITION_WORLD - p_torso;
		float cam_dist = length(to_cam);
		vec3 cam_dir = to_cam / max(cam_dist, 0.001);
		vec3 rel = v_world_pos - p_torso;
		float along = dot(rel, cam_dir);
		if (along > 0.18 && along < cam_dist - 0.35) {
			vec3 perp = rel - cam_dir * along;
			float ray_d = length(vec3(perp.x, perp.y * 0.72, perp.z));
			if (ray_d < 0.74) {
				vec2 cell_px = floor(FRAGCOORD.xy * 0.5);
				if (ray_d < 0.48) {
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

	vec3 base = tex.rgb * modulate_color.rgb;
	vec3 col = mix(base, base * env_tint.rgb, env_harmony);

	// Very subtle accent lift on sunlit highlight/neon pixels without causing AI neon haze
	float max_c = max(col.r, max(col.g, col.b));
	float min_c = min(col.r, min(col.g, col.b));
	float sat = (max_c > 0.001) ? (max_c - min_c) / max_c : 0.0;
	float accent_mask = smoothstep(0.75, 0.96, max_c) * smoothstep(0.45, 0.80, sat);

	float pulse = 0.72 + 0.28 * sin(TIME * 4.5);
	vec3 hl = highlight_color.rgb * (highlight_amount * 0.24 * pulse);
	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	float dark_guard = smoothstep(0.14, 0.36, lum);

	ALBEDO = col;
	ROUGHNESS = 0.96;
	METALLIC = 0.0;
	SPECULAR = 0.06;
	// Crisp faithful pixel colors under daylight lighting + local warm shop lights
	EMISSION = col * (light_wrap * 0.42 * dark_guard + accent_mask * emission_boost) + hl;
}
