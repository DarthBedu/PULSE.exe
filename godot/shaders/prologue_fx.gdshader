shader_type canvas_item;
render_mode unshaded;

// Screen texture for CRT scanlines, vignette, glitch, aberration, and lightning/arc flashes
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;

uniform float scanline_strength : hint_range(0.0, 0.5) = 0.14;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.42;
uniform float glitch_amount : hint_range(0.0, 1.0) = 0.0;
uniform float aberration : hint_range(0.0, 0.06) = 0.0;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 0.92, 0.92, 1.0);
uniform vec4 tint_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float tint_strength : hint_range(0.0, 0.5) = 0.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = SCREEN_UV;

	// 1. Horizontal glitch slice displacement
	if (glitch_amount > 0.001) {
		float slice_y = floor(uv.y * 28.0);
		float tick = floor(TIME * 24.0);
		float n = hash12(vec2(slice_y, tick));
		if (n > 1.0 - glitch_amount * 0.65) {
			float shift = (hash12(vec2(tick, slice_y + 7.0)) - 0.5) * 0.09 * glitch_amount;
			uv.x = clamp(uv.x + shift, 0.0, 1.0);
		}
	}

	// 2. Sample screen with optional RGB chromatic aberration
	vec3 col;
	if (aberration > 0.0005) {
		float r = textureLod(screen_texture, vec2(clamp(uv.x + aberration, 0.0, 1.0), uv.y), 0.0).r;
		float g = textureLod(screen_texture, uv, 0.0).g;
		float b = textureLod(screen_texture, vec2(clamp(uv.x - aberration, 0.0, 1.0), uv.y), 0.0).b;
		col = vec3(r, g, b);
	} else {
		col = textureLod(screen_texture, uv, 0.0).rgb;
	}

	// 3. Subtle CRT scanlines
	float scan = sin(uv.y * 560.0 * 3.14159);
	col *= 1.0 - scanline_strength * (0.5 + 0.5 * scan);

	// 4. Soft elliptical vignette
	vec2 centered = (UV - vec2(0.5)) * vec2(1.15, 1.05);
	float vig = smoothstep(0.35, 0.95, length(centered));
	col *= 1.0 - vig * vignette_strength;

	// 5. Atmospheric tint & lightning / arc-flash overlay
	col = mix(col, tint_color.rgb, tint_strength);
	col = mix(col, flash_color.rgb, flash_amount);

	COLOR = vec4(col, 1.0);
}
