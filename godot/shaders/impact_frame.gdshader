shader_type canvas_item;
render_mode unshaded;

// Screen texture for full-screen color inversion and high-contrast impact frames
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;

// Dynamic parameters controlled by ImpactFrame script
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform vec4 accent_color : source_color = vec4(1.0, 0.65, 0.2, 1.0);
uniform vec2 center_uv = vec2(0.5, 0.5);
uniform float contrast : hint_range(1.0, 10.0) = 4.0;
uniform float inverted_mode : hint_range(0.0, 1.0) = 1.0; // 0.0 = white flash, 1.0 = inverted silhouette
uniform float line_density : hint_range(8.0, 64.0) = 36.0;
uniform float aspect_ratio = 0.562;

void fragment() {
	if (intensity <= 0.001) {
		COLOR = vec4(0.0);
		discard;
	}

	vec4 src = textureLod(screen_texture, SCREEN_UV, 0.0);

	// 1. Invert colors for the negative impact frame
	vec3 inv = vec3(1.0) - src.rgb;

	// 2. High-contrast monochromatic anime silhouette
	float luma = dot(inv, vec3(0.299, 0.587, 0.114));
	float binary_mask = step(0.40, (luma - 0.5) * contrast + 0.5);

	// 3. Comic/anime radial kinetic shock lines radiating from center_uv
	vec2 delta = SCREEN_UV - center_uv;
	delta.x *= aspect_ratio; // Aspect ratio adjustment for screen rays
	float dist = length(delta);
	float angle = atan(delta.y, delta.x);
	float line_pattern = step(0.38, sin(angle * line_density));
	float line_fade = clamp(1.0 - dist * 1.15, 0.0, 1.0);
	float line_mask = line_pattern * line_fade;

	// 4. Stylized three-tone composition:
	// Dark graphic base + blazing neon accent silhouette + white-hot core
	vec3 dark_tone = vec3(0.02, 0.02, 0.04);
	vec3 bright_tone = mix(accent_color.rgb * 1.75, vec3(1.0), line_mask * 0.75);
	vec3 silhouette = mix(dark_tone, bright_tone, binary_mask);

	// 5. White-hot center burst at point of kinetic impact
	float core_burst = clamp(1.0 - dist * 3.2, 0.0, 1.0);
	silhouette = mix(silhouette, vec3(1.0), core_burst * 0.85);

	// 6. Blend between blinding white flash (early spike) and inverted silhouette (peak frame)
	vec3 out_rgb = mix(vec3(1.0), silhouette, inverted_mode);

	COLOR = vec4(out_rgb, intensity);
}
