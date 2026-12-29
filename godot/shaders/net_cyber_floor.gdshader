shader_type spatial;
render_mode cull_disabled;

uniform sampler2D floor_tex : source_color, filter_nearest, repeat_enable;
uniform bool use_floor_tex = true;
uniform vec4 tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 base_color : source_color = vec4(0.78, 0.83, 0.88, 1.0);
uniform vec4 panel_color : source_color = vec4(0.92, 0.95, 0.97, 1.0);
uniform vec4 accent_color : source_color = vec4(0.15, 0.69, 0.72, 1.0);
uniform vec4 sparkle_color : source_color = vec4(0.90, 0.62, 0.17, 1.0);
uniform float tile_scale = 1.0;
uniform float trace_glow_strength = 0.0;
uniform float foot_glow_strength = 0.28;
uniform float pulse_speed = 1.2;
uniform float surface_roughness : hint_range(0.15, 1.0) = 0.86;
uniform float surface_metallic : hint_range(0.0, 0.8) = 0.04;
uniform vec3 player_world_pos = vec3(0.0, 0.0, 0.0);

varying vec3 v_world_pos;

float tile_hash(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.12);
	return fract(p.x * p.y);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = v_world_pos.xz;
	float wave = 0.5 + 0.5 * sin((wp.x + wp.y) * 0.35 - TIME * pulse_speed);

	// Crisp subtle player step ring aligned to tile grid
	vec2 cell_uv = fract(wp);
	float grid_border = clamp(step(cell_uv.x, 0.04) + step(0.96, cell_uv.x) + step(cell_uv.y, 0.04) + step(0.96, cell_uv.y), 0.0, 1.0);
	float p_dist = length(wp - player_world_pos.xz);
	float foot_glow = (1.0 - smoothstep(0.28, 1.35, p_dist)) * (grid_border * 0.55 + 0.10);

	// Deterministic per-tile weathering hash to break sterile grid repetition
	vec2 tile_id = floor(wp);
	float th = tile_hash(tile_id);
	float val_var = 0.94 + th * 0.12;
	float corner_d = length(cell_uv - vec2(0.5)) * 2.0;
	float seam_ao = 1.0 - smoothstep(0.95, 1.42, corner_d) * 0.10;
	float grime_patch = step(0.72, tile_hash(tile_id + vec2(13.7, 29.3))) * (1.0 - smoothstep(0.15, 0.92, corner_d)) * 0.08;
	float weather_mul = val_var * seam_ao * (1.0 - grime_patch);

	if (use_floor_tex) {
		vec2 tex_uv = wp * tile_scale;
		vec3 raw = texture(floor_tex, tex_uv).rgb;
		vec3 col = raw * tint_color.rgb * weather_mul;

		vec3 em = vec3(0.0);
		if (trace_glow_strength > 0.01) {
			float cyan_signal = clamp((raw.g * 0.55 + raw.b * 0.65) - raw.r * 1.15, 0.0, 1.0);
			float trace_mask = smoothstep(0.24, 0.55, cyan_signal);
			col = mix(col, mix(col, accent_color.rgb * 0.85, 0.45), trace_mask);
			em += accent_color.rgb * (trace_mask * trace_glow_strength * (0.75 + 0.25 * wave));
		}
		em += accent_color.rgb * (foot_glow * foot_glow_strength * 0.45);

		ALBEDO = col;
		ROUGHNESS = surface_roughness;
		METALLIC = surface_metallic;
		EMISSION = clamp(em, vec3(0.0), vec3(0.85));
	} else {
		vec3 col = mix(panel_color.rgb, base_color.rgb, grid_border * 0.5) * weather_mul;
		ALBEDO = col * tint_color.rgb;
		ROUGHNESS = surface_roughness;
		METALLIC = surface_metallic;
		EMISSION = accent_color.rgb * (foot_glow * foot_glow_strength * 0.45);
	}
}
