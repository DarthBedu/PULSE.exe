shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

// Crisp pixel-art character, NPC & roaming virus shader for Net Overworld.
// Guarantees readable figure-ground separation in dim dungeons with a minimum
// self-illumination floor, luminance-preserving hue tinting, and a crisp 1px
// pixel-art silhouette rim highlight (zero blurry neon halo).

uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_disable;
uniform vec4 tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float tint_preserve_lum : hint_range(0.0, 1.0) = 0.0;
uniform float min_emit_floor : hint_range(0.0, 1.0) = 0.38;
uniform vec4 rim_color : source_color = vec4(1.0, 0.82, 0.47, 1.0);
uniform float rim_strength : hint_range(0.0, 1.5) = 0.0;
uniform float alpha_scissor : hint_range(0.0, 1.0) = 0.5;
uniform float alpha_mult : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec4 tex = texture(albedo_tex, UV);
	if (tex.a < alpha_scissor || alpha_mult < 0.05) {
		discard;
	}

	// Optional luminance-preserving tinting (prevents green * red = black crush)
	vec3 mul_col = tex.rgb * tint_color.rgb;
	float base_lum = dot(tex.rgb, vec3(0.2126, 0.7152, 0.0722));
	vec3 lum_tinted = mix(vec3(base_lum), tint_color.rgb * max(0.32, base_lum * 1.35), 0.72);
	vec3 col = mix(mul_col, lum_tinted, tint_preserve_lum);

	// Crisp 1-texel silhouette rim lift (checks 4 cardinal neighbors)
	float edge_rim = 0.0;
	if (rim_strength > 0.001) {
		vec2 px = 1.0 / max(vec2(1.0), vec2(textureSize(albedo_tex, 0)));
		float a_l = texture(albedo_tex, UV + vec2(-px.x, 0.0)).a;
		float a_r = texture(albedo_tex, UV + vec2(px.x, 0.0)).a;
		float a_u = texture(albedo_tex, UV + vec2(0.0, -px.y)).a;
		float a_d = texture(albedo_tex, UV + vec2(0.0, px.y)).a;
		float min_nb = min(min(a_l, a_r), min(a_u, a_d));
		if (min_nb < alpha_scissor) {
			edge_rim = 1.0;
		}
	}

	// Keep body fabrics readable in dark dungeons without washing out dark outlines
	float lum = dot(col, vec3(0.2126, 0.7152, 0.0722));
	float body_lift = mix(0.65, 1.0, smoothstep(0.06, 0.24, lum));

	ALBEDO = col;
	ROUGHNESS = 0.94;
	METALLIC = 0.0;
	SPECULAR = 0.04;
	EMISSION = col * (min_emit_floor * body_lift) + rim_color.rgb * (edge_rim * rim_strength * 0.42);
}
