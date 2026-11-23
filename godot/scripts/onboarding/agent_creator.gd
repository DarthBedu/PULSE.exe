extends Control
class_name AgentCreator

## Standalone Agent Character Creation & Visual Customization Matrix
signal appearance_confirmed(look_dict: Dictionary)
signal canceled

# UI References
@onready var tech_womb: Control = $TechWomb
@onready var binary_particles: CPUParticles2D = $TechWomb/BinaryParticles
@onready var spotlight: ColorRect = $TechWomb/Spotlight
@onready var stasis_beam: ColorRect = $TechWomb/StasisBeam
@onready var stasis_floor: ColorRect = $TechWomb/StasisFloor
@onready var floor_rings: ColorRect = $TechWomb/FloorRings
@onready var stage_sprite: Sprite2D = $TechWomb/StageSprite

@onready var header_title: Label = $HeaderTitle
@onready var close_btn: Button = $CloseBtn

# Customization Card
@onready var custom_card: PanelContainer = $CustomizationCard
@onready var tab_gender: Button = $CustomizationCard/Margin/VBox/CategoryTabs/TabGender
@onready var tab_face: Button = $CustomizationCard/Margin/VBox/CategoryTabs/TabFace
@onready var tab_hair: Button = $CustomizationCard/Margin/VBox/CategoryTabs/TabHair
@onready var tab_color: Button = $CustomizationCard/Margin/VBox/CategoryTabs/TabColor
@onready var tab_outfit: Button = $CustomizationCard/Margin/VBox/CategoryTabs/TabOutfit
@onready var options_container: HBoxContainer = $CustomizationCard/Margin/VBox/OptionsContainer
@onready var confirm_btn: Button = $CustomizationCard/Margin/VBox/ConfirmLookBtn

# Palette Swatches
const PALETTE_COLORS = [
	Color(0.0, 0.9, 1.0),   # Cyan
	Color(1.0, 0.85, 0.2),  # Gold
	Color(1.0, 0.25, 0.55), # Magenta
	Color(0.2, 0.95, 0.45), # Green
	Color(0.9, 0.92, 0.98), # Platinum
	Color(0.2, 0.22, 0.28)  # Obsidian
]

var current_body: String = "base"
var current_outfit: String = "combat"
var current_face: String = "bright"
var current_hair: String = "spiky"
var current_hair_color: Color = Color(0.0, 0.9, 1.0)

var active_tab: String = "gender"
var is_onboarding_mode: bool = false
var breath_tween: Tween
var composite_tex: ImageTexture

func _ready() -> void:
	visible = false
	_connect_controls()
	_style_ui()
	resized.connect(_position_elements)

func _position_elements() -> void:
	var vp_size = get_viewport_rect().size
	var cx = vp_size.x * 0.5
	var cy = vp_size.y * 0.38
	var feet_y = cy + 95.0
	
	if stage_sprite:
		stage_sprite.position = Vector2(cx, cy)
		stage_sprite.scale = Vector2(2.5, 2.5)
	if spotlight:
		spotlight.position = Vector2(cx - 150, cy - 200)
	if stasis_beam:
		stasis_beam.position = Vector2(cx - 75, cy - 160)
	if stasis_floor:
		stasis_floor.position = Vector2(cx - 110, feet_y - 4)
	if floor_rings:
		floor_rings.position = Vector2(cx - 130, feet_y)
	if binary_particles:
		binary_particles.position = Vector2(cx, feet_y + 30)

func open_creator(onboarding_mode: bool = false) -> void:
	is_onboarding_mode = onboarding_mode
	visible = true
	modulate.a = 0.0
	
	if close_btn:
		close_btn.visible = not is_onboarding_mode
	
	# Load current look or defaults
	var current_look = Global.hero_look if Global.hero_look != null and not Global.hero_look.is_empty() else {}
	current_body = current_look.get("body", "base")
	current_outfit = current_look.get("outfit", "combat")
	current_face = current_look.get("face", "bright")
	current_hair = current_look.get("hair", "spiky")
	var hex_col = current_look.get("hair_color", "#00e5ff")
	current_hair_color = Color.from_string(hex_col, Color(0.0, 0.9, 1.0))
	
	header_title.text = "AGENT CREATION // NEURAL MATRIX" if is_onboarding_mode else "CYBER-PET // AGENT APPEARANCE"
	confirm_btn.text = "CONFIRM LOOK & WAKE AGENT >>" if is_onboarding_mode else "SAVE & APPLY APPEARANCE >>"
	
	_position_elements()
	_update_composite_avatar()
	_start_breathing()
	_switch_tab("gender")
	
	SoundManager.play_confirm()
	var tw = create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.22)

func close_creator() -> void:
	var tw = create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.18)
	tw.finished.connect(func():
		visible = false
		if breath_tween: breath_tween.kill()
	)

func _connect_controls() -> void:
	tab_gender.pressed.connect(func(): _switch_tab("gender"))
	tab_face.pressed.connect(func(): _switch_tab("face"))
	tab_hair.pressed.connect(func(): _switch_tab("hair"))
	tab_color.pressed.connect(func(): _switch_tab("color"))
	tab_outfit.pressed.connect(func(): _switch_tab("outfit"))
	
	confirm_btn.pressed.connect(_on_confirm_pressed)
	if close_btn:
		close_btn.pressed.connect(_on_close_pressed)

func _on_close_pressed() -> void:
	SoundManager.play_confirm()
	close_creator()
	canceled.emit()

func _on_confirm_pressed() -> void:
	SoundManager.play_advance()
	
	# Glow flash on avatar
	var tw = create_tween()
	tw.tween_property(stasis_beam, "modulate:a", 1.0, 0.2)
	tw.tween_property(stage_sprite, "modulate", Color(2.0, 2.0, 2.5), 0.2)
	tw.tween_property(stage_sprite, "modulate", Color.WHITE, 0.25)
	tw.tween_property(stasis_beam, "modulate:a", 0.35, 0.25)
	
	var hex_hair = "#%02x%02x%02x" % [
		int(current_hair_color.r * 255),
		int(current_hair_color.g * 255),
		int(current_hair_color.b * 255)
	]
	
	var look_dict = {
		"body": current_body,
		"outfit": current_outfit,
		"face": current_face,
		"hair": current_hair,
		"hair_color": hex_hair,
		"persona": Global.persona_name if Global.persona_name != "" else "Friendly"
	}
	
	Global.hero_look = look_dict
	SaveManager.save_game()
	
	tw.finished.connect(func():
		close_creator()
		appearance_confirmed.emit(look_dict)
	)

func _switch_tab(tab_name: String) -> void:
	active_tab = tab_name
	var tabs_map = {
		"gender": tab_gender,
		"face": tab_face,
		"hair": tab_hair,
		"color": tab_color,
		"outfit": tab_outfit
	}
	for k in tabs_map.keys():
		var btn = tabs_map[k]
		if k == tab_name:
			btn.modulate = Color(0.2, 0.95, 1.0)
		else:
			btn.modulate = Color(0.7, 0.7, 0.7)
	
	for child in options_container.get_children():
		child.queue_free()
	
	match tab_name:
		"gender":
			for g in [{"id": "base", "sym": "♀ FEMALE"}, {"id": "male", "sym": "♂ MALE"}]:
				var b = Button.new()
				b.text = g["sym"]
				b.custom_minimum_size = Vector2(85, 42)
				b.add_theme_font_size_override("font_size", 12)
				_style_pill(b, current_body == g["id"])
				var gid = g["id"]
				b.pressed.connect(func():
					current_body = gid
					if gid == "male":
						current_face = "male"
						current_outfit = "male_suit"
						current_hair = "buzz"
					else:
						current_face = "bright"
						current_outfit = "combat"
						current_hair = "spiky"
					SoundManager.play_confirm()
					_update_composite_avatar()
					_switch_tab("gender")
				)
				options_container.add_child(b)
		"face":
			for f in [{"id": "bright", "label": "Bright"}, {"id": "sharp", "label": "Sharp"}, {"id": "base", "label": "Classic"}, {"id": "male", "label": "Cool"}]:
				var b = Button.new()
				b.text = f["label"]
				b.custom_minimum_size = Vector2(65, 38)
				b.add_theme_font_size_override("font_size", 11)
				_style_pill(b, current_face == f["id"])
				var fid = f["id"]
				b.pressed.connect(func():
					current_face = fid
					SoundManager.play_confirm()
					_update_composite_avatar()
					_switch_tab("face")
				)
				options_container.add_child(b)
		"hair":
			for h in [{"id": "spiky", "label": "Spiky"}, {"id": "long", "label": "Long"}, {"id": "ponytail", "label": "Ponytail"}, {"id": "base", "label": "Short"}, {"id": "buzz", "label": "Buzz"}]:
				var b = Button.new()
				b.text = h["label"]
				b.custom_minimum_size = Vector2(60, 38)
				b.add_theme_font_size_override("font_size", 10)
				_style_pill(b, current_hair == h["id"])
				var hid = h["id"]
				b.pressed.connect(func():
					current_hair = hid
					SoundManager.play_confirm()
					_update_composite_avatar()
					_switch_tab("hair")
				)
				options_container.add_child(b)
		"color":
			for c_col in PALETTE_COLORS:
				var swatch = Button.new()
				swatch.custom_minimum_size = Vector2(40, 40)
				var sb = StyleBoxFlat.new()
				sb.bg_color = c_col
				sb.set_corner_radius_all(6)
				if current_hair_color == c_col:
					sb.border_width_left = 3
					sb.border_width_top = 3
					sb.border_width_right = 3
					sb.border_width_bottom = 3
					sb.border_color = Color.WHITE
				swatch.add_theme_stylebox_override("normal", sb)
				swatch.add_theme_stylebox_override("hover", sb)
				swatch.add_theme_stylebox_override("pressed", sb)
				var col_val = c_col
				swatch.pressed.connect(func():
					current_hair_color = col_val
					SoundManager.play_confirm()
					_update_composite_avatar()
					_switch_tab("color")
				)
				options_container.add_child(swatch)
		"outfit":
			for o in [{"id": "combat", "label": "Combat"}, {"id": "hoodie", "label": "Hoodie"}, {"id": "coat", "label": "Coat"}, {"id": "male_suit", "label": "Suit"}, {"id": "base", "label": "Casual"}]:
				var b = Button.new()
				b.text = o["label"]
				b.custom_minimum_size = Vector2(60, 38)
				b.add_theme_font_size_override("font_size", 10)
				_style_pill(b, current_outfit == o["id"])
				var oid = o["id"]
				b.pressed.connect(func():
					current_outfit = oid
					SoundManager.play_confirm()
					_update_composite_avatar()
					_switch_tab("outfit")
				)
				options_container.add_child(b)

func _update_composite_avatar() -> void:
	var b_tex = _get_part_texture("res://assets/sprites/creator/body_%s.png" % current_body)
	var o_tex = _get_part_texture("res://assets/sprites/creator/outfit_%s.png" % current_outfit)
	var f_tex = _get_part_texture("res://assets/sprites/creator/face_%s.png" % current_face)
	var h_tex = _get_part_texture("res://assets/sprites/creator/hair_%s.png" % current_hair)
	
	var img = Image.create(128, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	
	for tex in [b_tex, o_tex, f_tex]:
		if tex is Texture2D:
			var p_img = tex.get_image()
			if p_img:
				if p_img.get_format() != Image.FORMAT_RGBA8: p_img.convert(Image.FORMAT_RGBA8)
				img.blend_rect(p_img, Rect2i(0, 0, 128, 128), Vector2i.ZERO)
				
	if h_tex is Texture2D:
		var h_img = h_tex.get_image()
		if h_img:
			if h_img.get_format() != Image.FORMAT_RGBA8: h_img.convert(Image.FORMAT_RGBA8)
			var hw = h_img.get_width()
			var hh = h_img.get_height()
			for py in range(hh):
				for px in range(hw):
					var col = h_img.get_pixel(px, py)
					if col.a > 0.05:
						var lum = (col.r * 0.299 + col.g * 0.587 + col.b * 0.114)
						var tinted = current_hair_color * (lum * 1.35)
						tinted.a = col.a
						h_img.set_pixel(px, py, tinted)
			img.blend_rect(h_img, Rect2i(0, 0, hw, hh), Vector2i.ZERO)
			
	composite_tex = ImageTexture.create_from_image(img)
	if stage_sprite:
		stage_sprite.texture = composite_tex

func _get_part_texture(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var res = load(res_path)
		if res is Texture2D: return res
	var global_path = ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(global_path):
		var img = Image.load_from_file(global_path)
		if img: return ImageTexture.create_from_image(img)
	return null

func _start_breathing() -> void:
	if breath_tween: breath_tween.kill()
	if not stage_sprite: return
	var base_y = stage_sprite.position.y
	breath_tween = create_tween().set_loops()
	breath_tween.tween_property(stage_sprite, "position:y", base_y - 3.0, 1.4).set_trans(Tween.TRANS_SINE)
	breath_tween.tween_property(stage_sprite, "position:y", base_y + 3.0, 1.4).set_trans(Tween.TRANS_SINE)

func _style_ui() -> void:
	var c_sb = StyleBoxFlat.new()
	c_sb.bg_color = Color(0.03, 0.07, 0.14, 0.96)
	c_sb.border_width_left = 2
	c_sb.border_width_top = 2
	c_sb.border_width_right = 2
	c_sb.border_width_bottom = 2
	c_sb.border_color = Color(0.2, 0.75, 1.0, 0.9)
	c_sb.set_corner_radius_all(10)
	c_sb.shadow_color = Color(0.0, 0.5, 0.9, 0.3)
	c_sb.shadow_size = 12
	custom_card.add_theme_stylebox_override("panel", c_sb)
	
	var conf_sb = StyleBoxFlat.new()
	conf_sb.bg_color = Color(0.08, 0.35, 0.65, 0.95)
	conf_sb.border_width_left = 2
	conf_sb.border_width_top = 2
	conf_sb.border_width_right = 2
	conf_sb.border_width_bottom = 2
	conf_sb.border_color = Color(0.3, 0.9, 1.0)
	conf_sb.set_corner_radius_all(8)
	confirm_btn.add_theme_stylebox_override("normal", conf_sb)
	confirm_btn.add_theme_stylebox_override("hover", conf_sb)
	confirm_btn.add_theme_stylebox_override("pressed", conf_sb)

func _style_pill(btn: Button, is_selected: bool) -> void:
	var sb = StyleBoxFlat.new()
	sb.set_corner_radius_all(6)
	if is_selected:
		sb.bg_color = Color(0.12, 0.48, 0.8, 0.95)
		sb.border_width_left = 2
		sb.border_width_top = 2
		sb.border_width_right = 2
		sb.border_width_bottom = 2
		sb.border_color = Color(0.4, 0.95, 1.0)
		btn.add_theme_color_override("font_color", Color.WHITE)
	else:
		sb.bg_color = Color(0.04, 0.08, 0.15, 0.9)
		sb.border_width_left = 1
		sb.border_width_top = 1
		sb.border_width_right = 1
		sb.border_width_bottom = 1
		sb.border_color = Color(0.18, 0.32, 0.5, 0.7)
		btn.add_theme_color_override("font_color", Color(0.7, 0.85, 0.95))
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)
