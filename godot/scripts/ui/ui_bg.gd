class_name UiBg
extends ColorRect
## Animated menu background: soft drifting colour glows, a slow perspective grid,
## rising data motes and a faint scan sweep. One cheap shader, limited palette
## (deep navy, cyan, violet, a touch of magenta). Sits behind the menus.

const SHADER_CODE := """
shader_type canvas_item;
uniform vec3 cyan = vec3(0.0, 0.85, 1.0);
uniform vec3 violet = vec3(0.48, 0.30, 1.0);
uniform vec3 magenta = vec3(1.0, 0.25, 0.65);
uniform float strength = 1.25;
uniform float motion_scale = 1.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 uv = UV;
	float t = TIME * motion_scale;
	float aspect = 0.46; // phone portrait: width / height
	vec2 p = vec2(uv.x * aspect, uv.y);
	vec3 col = vec3(0.0);
	float a = 0.0;

	// soft orbiting colour glows
	vec2 c1 = vec2(0.5 * aspect + sin(t * 0.21) * 0.18, 0.18 + cos(t * 0.17) * 0.08);
	vec2 c2 = vec2(0.5 * aspect + cos(t * 0.15) * 0.20, 0.78 + sin(t * 0.19) * 0.09);
	vec2 c3 = vec2(0.9 * aspect + sin(t * 0.12) * 0.08, 0.48 + cos(t * 0.23) * 0.12);
	float g1 = exp(-length(p - c1) * 3.0);
	float g2 = exp(-length(p - c2) * 2.6);
	float g3 = exp(-length(p - c3) * 5.0);
	col += cyan * g1 * 0.55 + violet * g2 * 0.65 + magenta * g3 * 0.22;
	a += g1 * 0.30 + g2 * 0.34 + g3 * 0.12;

	// slow perspective grid in the lower half
	float h = clamp((uv.y - 0.55) / 0.45, 0.0, 1.0);
	if (h > 0.0) {
		float depth = 1.0 / (0.15 + h);
		float gy = fract(depth * 1.4 - t * 0.25);
		float gx = fract((uv.x - 0.5) * depth * 2.2 + 0.5);
		float ly = smoothstep(0.045, 0.0, min(gy, 1.0 - gy));
		float lx = smoothstep(0.030 * depth, 0.0, min(gx, 1.0 - gx));
		float line = max(ly, lx) * h;
		col += violet * line * 0.9;
		a += line * 0.22;
	}

	// rising data motes
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		vec2 q = vec2(uv.x * 14.0 + fi * 7.3, uv.y * 24.0 + t * (0.55 + fi * 0.25));
		vec2 id = floor(q);
		vec2 f = fract(q) - 0.5;
		float r = hash(id + fi * 13.7);
		float mote = step(0.965, r) * smoothstep(0.22, 0.0, length(f));
		float tw = 0.5 + 0.5 * sin(t * 2.0 + r * 40.0);
		col += cyan * mote * tw;
		a += mote * tw * 0.35;
	}

	// faint scan sweep
	float sweep = smoothstep(0.06, 0.0, abs(fract(t * 0.07) - uv.y));
	col += cyan * sweep * 0.5;
	a += sweep * 0.10;

	COLOR = vec4(col * strength, clamp(a * strength, 0.0, 0.9));
}
"""

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = Color(0, 0, 0, 0)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sh := Shader.new()
	sh.code = SHADER_CODE
	var mat := ShaderMaterial.new()
	mat.shader = sh
	material = mat
	if not Global.theme_changed.is_connected(apply_theme):
		Global.theme_changed.connect(apply_theme)
	if Global.has_signal("calm_bg_changed") and not Global.calm_bg_changed.is_connected(_on_calm_bg_changed):
		Global.calm_bg_changed.connect(_on_calm_bg_changed)
	apply_theme(Global.theme_id)

func _on_calm_bg_changed(_enabled: bool) -> void:
	apply_theme(Global.theme_id)

func apply_theme(_theme_id: String = "") -> void:
	var mat: ShaderMaterial = material as ShaderMaterial
	if mat == null:
		return
	var th: Dictionary = Global.get_current_theme()
	var pri: Color = th.get("primary", Color(0.941, 0.678, 0.302))
	var acc: Color = th.get("accent", Color(0.239, 0.722, 0.690))
	var ter: Color = th.get("tertiary", acc.lerp(pri, 0.5))
	mat.set_shader_parameter("cyan", Vector3(pri.r, pri.g, pri.b))
	mat.set_shader_parameter("violet", Vector3(acc.r, acc.g, acc.b))
	mat.set_shader_parameter("magenta", Vector3(ter.r, ter.g, ter.b))
	var eff_id: String = str(Global.theme_id)
	var calm: bool = bool(Global.calm_bg_enabled) if "calm_bg_enabled" in Global else false
	var strength: float = 0.40 if eff_id == "warm_dusk" else (0.78 if eff_id == "one_bit" else 1.15)
	if calm:
		strength = minf(strength, 0.22 if eff_id == "warm_dusk" else 0.28)
	mat.set_shader_parameter("strength", strength)
	mat.set_shader_parameter("motion_scale", 0.0 if calm else (0.35 if eff_id == "warm_dusk" else 1.0))

const NO_GLOW_THEMES: Array[String] = ["warm_dusk", "tactical_rig", "one_bit", "void_archive"]

## Soft neon glow under every panel (skipped for calm/eye-comfort themes like Warm Dusk).
static func glow_panels(root: Node) -> void:
	for n in root.find_children("*", "PanelContainer", true, false):
		_glow_one(n)

static func _glow_one(pc: PanelContainer) -> void:
	if pc.has_meta("tk_skip"):
		return
	var no_glow: bool = NO_GLOW_THEMES.has(str(Global.theme_id))
	var sb: StyleBox = pc.get_theme_stylebox("panel")
	if no_glow:
		if sb is StyleBoxFlat and pc.has_meta("_glow"):
			var calm_sb: StyleBoxFlat = (sb as StyleBoxFlat).duplicate() as StyleBoxFlat
			calm_sb.shadow_color = Color(0.07, 0.08, 0.14, 0.65)
			calm_sb.shadow_size = 2
			calm_sb.bg_color.a = maxf(calm_sb.bg_color.a, 0.94)
			pc.add_theme_stylebox_override("panel", calm_sb)
		return
	if pc.has_meta("_glow"):
		return
	if sb is StyleBoxFlat:
		var f: StyleBoxFlat = (sb as StyleBoxFlat).duplicate() as StyleBoxFlat
		var bc: Color = f.border_color
		if f.border_width_left > 0 or f.border_width_top > 0:
			f.shadow_color = Color(bc.r, bc.g, bc.b, 0.42)
			f.shadow_size = 14
			if pc.has_meta("modal_opaque"):
				f.bg_color.a = maxf(f.bg_color.a, 0.95)
			else:
				f.bg_color.a = minf(f.bg_color.a, 0.80)  # let the animated background show through
			pc.add_theme_stylebox_override("panel", f)
			pc.set_meta("_glow", true)
