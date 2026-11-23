extends SubViewportContainer

signal pedestal_rotated(angle: float)

@onready var sub_viewport: SubViewport = $SubViewport
@onready var camera_3d: Camera3D = $SubViewport/World3D/Camera3D
@onready var pedestal_mount: Node3D = $SubViewport/World3D/PedestalMount
@onready var inner_ring: MeshInstance3D = $SubViewport/World3D/HoloRings/InnerRing
@onready var outer_ring: MeshInstance3D = $SubViewport/World3D/HoloRings/OuterRing
@onready var rim_light: OmniLight3D = $SubViewport/World3D/Lights/RimLight
@onready var floor_light: OmniLight3D = $SubViewport/World3D/Lights/FloorLight
@onready var particles: CPUParticles3D = $SubViewport/World3D/PedestalMount/CyberParticles

@onready var avatar_sprite: Sprite3D = get_node_or_null("SubViewport/World3D/AvatarMount/AvatarSprite3D")
@onready var body_sprite: Sprite3D = get_node_or_null("SubViewport/World3D/AvatarMount/BodySprite3D")
@onready var outfit_sprite: Sprite3D = get_node_or_null("SubViewport/World3D/AvatarMount/OutfitSprite3D")
@onready var face_sprite: Sprite3D = get_node_or_null("SubViewport/World3D/AvatarMount/FaceSprite3D")
@onready var hair_sprite: Sprite3D = get_node_or_null("SubViewport/World3D/AvatarMount/HairSprite3D")

var auto_rotate: bool = true
var rotation_speed: float = 0.5
var is_dragging: bool = false
var drag_start_x: float = 0.0
var base_rotation_y: float = 0.0
var active_accent_color: Color = Color(0.2, 0.85, 1.0)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_on_gui_input)

func _process(delta: float) -> void:
	# Subtle continuous rotation of holographic wireframe rings
	if inner_ring:
		inner_ring.rotate_y(delta * 0.8)
		inner_ring.rotate_x(delta * 0.2)
	if outer_ring:
		outer_ring.rotate_y(-delta * 0.6)
		outer_ring.rotate_z(delta * 0.25)
	
	# Pedestal auto-spin when not interacting
	if auto_rotate and not is_dragging and pedestal_mount:
		pedestal_mount.rotate_y(delta * rotation_speed)

func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				is_dragging = true
				drag_start_x = event.position.x
				if pedestal_mount:
					base_rotation_y = pedestal_mount.rotation.y
			else:
				is_dragging = false
	elif event is InputEventMouseMotion and is_dragging:
		var delta_x = event.position.x - drag_start_x
		if pedestal_mount:
			pedestal_mount.rotation.y = base_rotation_y + (delta_x * 0.015)
			pedestal_rotated.emit(pedestal_mount.rotation.y)

func set_composite_avatar(comp_texture: Texture2D, accent_color: Color) -> void:
	if avatar_sprite:
		avatar_sprite.texture = comp_texture
		avatar_sprite.visible = true
	if body_sprite: body_sprite.visible = false
	if outfit_sprite: outfit_sprite.visible = false
	if face_sprite: face_sprite.visible = false
	if hair_sprite: hair_sprite.visible = false
	set_accent_color(accent_color)

func compose_and_set_avatar(body_tex: Texture2D, outfit_tex: Texture2D, face_tex: Texture2D, hair_tex: Texture2D, hair_color: Color) -> void:
	var img = Image.create(128, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	
	for tex in [body_tex, outfit_tex, face_tex]:
		if tex is Texture2D:
			var part_img = tex.get_image()
			if part_img:
				if part_img.get_format() != Image.FORMAT_RGBA8:
					part_img.convert(Image.FORMAT_RGBA8)
				img.blend_rect(part_img, Rect2i(0, 0, part_img.get_width(), part_img.get_height()), Vector2i.ZERO)
				
	if hair_tex is Texture2D:
		var h_img = hair_tex.get_image()
		if h_img:
			if h_img.get_format() != Image.FORMAT_RGBA8:
				h_img.convert(Image.FORMAT_RGBA8)
			var h_w = h_img.get_width()
			var h_h = h_img.get_height()
			for py in range(h_h):
				for px in range(h_w):
					var c = h_img.get_pixel(px, py)
					if c.a > 0.05:
						var lum = (c.r * 0.299 + c.g * 0.587 + c.b * 0.114)
						var tinted = hair_color * (lum * 1.35)
						tinted.a = c.a
						h_img.set_pixel(px, py, tinted)
			img.blend_rect(h_img, Rect2i(0, 0, h_w, h_h), Vector2i.ZERO)
			
	var comp_tex = ImageTexture.create_from_image(img)
	set_composite_avatar(comp_tex, hair_color)

func set_avatar_textures(body_tex: Texture2D, outfit_tex: Texture2D, face_tex: Texture2D, hair_tex: Texture2D, hair_color: Color) -> void:
	compose_and_set_avatar(body_tex, outfit_tex, face_tex, hair_tex, hair_color)

func set_accent_color(color: Color) -> void:
	active_accent_color = color
	# Dynamic 3D lighting update
	if floor_light:
		floor_light.light_color = color
		floor_light.light_energy = 2.2
	if rim_light:
		rim_light.light_color = color.lerp(Color.WHITE, 0.3)
		rim_light.light_energy = 1.8
	# Update inner ring material emission
	if inner_ring and inner_ring.material_override is StandardMaterial3D:
		var mat = inner_ring.material_override as StandardMaterial3D
		mat.emission = color

func trigger_genesis_flare() -> void:
	# Light pillar & energy charge up when link is established
	auto_rotate = false
	var tween = create_tween().set_parallel(true)
	if floor_light:
		tween.tween_property(floor_light, "light_energy", 8.0, 0.4)
	if rim_light:
		tween.tween_property(rim_light, "light_energy", 6.0, 0.4)
	if particles:
		particles.speed_scale = 3.0
		particles.amount = 60
