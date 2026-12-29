extends RefCounted
class_name ArenaGridTiles

## Lazy-bound helper owning Arena25D's 3D grid panel generation, panel state
## visuals (hazards, buffs, cracked/broken, high ground, cover), per-frame
## panel animations/poison ticks, and tactical tile spawning.

var _arena: Node3D = null
var _hero_tile_outline: Node3D = null

# Eye-comfort Warm Dusk floor palette (eliminates glaring default-white core pads)
const CORE_PLAYER_ALBEDO := Color(0.14, 0.30, 0.37, 1.0)
const CORE_ENEMY_ALBEDO := Color(0.36, 0.14, 0.20, 1.0)
const CORE_PLAYER_EMIT := Color(0.18, 0.58, 0.64)
const CORE_ENEMY_EMIT := Color(0.75, 0.24, 0.34)
const RIM_PLAYER_EMIT := Color(0.22, 0.72, 0.76)
const RIM_ENEMY_EMIT := Color(0.86, 0.30, 0.40)

func _init(arena: Node3D = null) -> void:
	_arena = arena

static func get_tile_tooltip(state: String) -> Dictionary:
	match state:
		"high":
			return {"title": "HIGH GROUND", "desc": "Deal +30% DMG, take +25% DMG.", "color": Color(0.75, 0.55, 1.0)}
		"cover":
			return {"title": "COVER", "desc": "Take -40% DMG, deal -25% DMG.", "color": Color(0.35, 0.85, 1.0)}
		"overclock":
			return {"title": "OVERCLOCK", "desc": "Deal +30% DMG while standing here.", "color": Color(1.0, 0.84, 0.22)}
		"shield_node":
			return {"title": "SHIELD NODE", "desc": "Reduces incoming hit impact here.", "color": Color(0.32, 0.95, 1.0)}
		"data_drop":
			return {"title": "DATA DROP", "desc": "Step in for +25% Charge & +20% Compute.", "color": Color(0.40, 1.0, 0.75)}
		"heal":
			return {"title": "HEAL TILE", "desc": "Restores HP while you stand here.", "color": Color(0.30, 1.0, 0.60)}
		"spike":
			return {"title": "SPIKE TRAP", "desc": "Deals 12 DMG on step unless shielding.", "color": Color(1.0, 0.32, 0.18)}
		"poison":
			return {"title": "TOXIC TILE", "desc": "Deals 5 DMG every 1.2s while standing here.", "color": Color(0.35, 1.0, 0.30)}
		"lava":
			return {"title": "LAVA TILE", "desc": "Deals 18 DMG on step (clears after hit).", "color": Color(1.0, 0.45, 0.10)}
		"ice":
			return {"title": "ICE TILE", "desc": "Slip 1 extra tile when stepping (Rook anchors while guarding).", "color": Color(0.55, 0.92, 1.0)}
		"cracked":
			return {"title": "CRACKED", "desc": "Breaks when someone steps off it.", "color": Color(1.0, 0.72, 0.18)}
		"broken":
			return {"title": "BROKEN", "desc": "Unwalkable until it regenerates.", "color": Color(0.55, 0.60, 0.70)}
		"void":
			return {"title": "MEMORY VOID", "desc": "4 DMG & brief Prompt Lock every 1.5s.", "color": Color(0.82, 0.55, 1.0)}
		"chess_trap":
			return {"title": "CHESS TRAP", "desc": "Deals 28 DMG & marks enemies who step in.", "color": Color(1.0, 0.42, 0.58)}
		"invaded":
			return {"title": "CLAIMED TURF", "desc": "Enemies in this lane take +20% DMG.", "color": Color(0.25, 0.95, 1.0)}
		_:
			return {"title": "STANDARD TILE", "desc": "Safe ground. No bonus or hazard.", "color": Color(0.55, 0.78, 1.0)}

func build_3d_grid_panels() -> void:
	if _arena == null:
		return
	var panels_root: Node3D = _arena.panels_root as Node3D
	var panel_nodes: Array = _arena.panel_nodes
	var rows: int = int(_arena.rows)
	var lanes: int = int(_arena.lanes)
	var player_max_row: int = int(_arena.player_max_row)
	var tsx: float = float(_arena.TILE_SPACING_X)
	var tsz: float = float(_arena.TILE_SPACING_Z)
	var p_plate: Color = _arena.TILE_PLAYER_PLATE
	var e_plate: Color = _arena.TILE_ENEMY_PLATE
	var p_rim: Color = _arena.TILE_PLAYER_RIM
	var e_rim: Color = _arena.TILE_ENEMY_RIM

	for child in panels_root.get_children():
		child.queue_free()
	panel_nodes.clear()

	# Solid Under-Platform Backing Plate
	var backing := MeshInstance3D.new()
	backing.name = "GridBackingPlate"
	var b_box := BoxMesh.new()
	b_box.size = Vector3(float(lanes) * tsx + 0.80, 0.14, float(rows) * tsz + 0.80)
	backing.mesh = b_box
	var back_mat := StandardMaterial3D.new()
	back_mat.albedo_color = Color(0.012, 0.022, 0.048, 1.0)
	back_mat.metallic = 0.0
	back_mat.roughness = 1.0
	backing.material_override = back_mat
	backing.position = Vector3(0.0, -0.22, 0.0)
	panels_root.add_child(backing)

	var s_box: BoxMesh = PoolManager.get_shared_mesh(&"grid_slab_box", func():
		var m := BoxMesh.new()
		m.size = Vector3(tsx - 0.14, 0.28, tsz - 0.16)
		return m
	)
	var plate_box: BoxMesh = PoolManager.get_shared_mesh(&"grid_plate_box", func():
		var m := BoxMesh.new()
		m.size = Vector3(tsx - 0.22, 0.025, tsz - 0.24)
		return m
	)
	var rim_box: BoxMesh = PoolManager.get_shared_mesh(&"grid_rim_box", func():
		var m := BoxMesh.new()
		m.size = Vector3(tsx - 0.19, 0.02, tsz - 0.21)
		return m
	)
	var core_box: BoxMesh = PoolManager.get_shared_mesh(&"grid_core_box", func():
		var m := BoxMesh.new()
		m.size = Vector3(1.65, 0.012, 1.55)
		return m
	)

	for r in range(rows):
		var row_arr: Array = []
		for c in range(lanes):
			var is_player: bool = (r <= player_max_row)
			var tile_group := Node3D.new()
			tile_group.position = _arena.grid_to_world_3d(r, c)

			var slab := MeshInstance3D.new()
			slab.mesh = s_box
			var slab_mat := StandardMaterial3D.new()
			slab_mat.metallic = 0.0
			slab_mat.roughness = 0.88
			slab_mat.albedo_color = Color(0.04, 0.16, 0.38, 1.0) if is_player else Color(0.38, 0.05, 0.09, 1.0)
			slab.material_override = slab_mat
			slab.position = Vector3(0.0, -0.14, 0.0)
			tile_group.add_child(slab)

			var plate := MeshInstance3D.new()
			plate.mesh = plate_box
			var mat := StandardMaterial3D.new()
			mat.metallic = 0.0
			mat.roughness = 0.82
			mat.albedo_color = p_plate if is_player else e_plate
			plate.material_override = mat
			plate.position = Vector3(0.0, 0.005, 0.0)
			tile_group.add_child(plate)

			var rim := MeshInstance3D.new()
			rim.mesh = rim_box
			var rim_mat := StandardMaterial3D.new()
			rim_mat.albedo_color = p_rim if is_player else e_rim
			rim_mat.emission_enabled = true
			rim_mat.emission = RIM_PLAYER_EMIT if is_player else RIM_ENEMY_EMIT
			rim_mat.emission_energy_multiplier = 0.24
			rim.material_override = rim_mat
			rim.position = Vector3(0.0, 0.015, 0.0)
			tile_group.add_child(rim)

			var core := MeshInstance3D.new()
			core.mesh = core_box
			var core_mat := StandardMaterial3D.new()
			core_mat.metallic = 0.0
			core_mat.roughness = 0.90
			core_mat.albedo_color = CORE_PLAYER_ALBEDO if is_player else CORE_ENEMY_ALBEDO
			core_mat.emission_enabled = true
			core_mat.emission = CORE_PLAYER_EMIT if is_player else CORE_ENEMY_EMIT
			core_mat.emission_energy_multiplier = 0.10
			core.material_override = core_mat
			core.position = Vector3(0.0, 0.022, 0.0)
			tile_group.add_child(core)

			panels_root.add_child(tile_group)
			row_arr.append({
				"group": tile_group,
				"slab": slab,
				"plate": plate,
				"mat": mat,
				"rim": rim,
				"rim_mat": rim_mat,
				"core": core,
				"core_mat": core_mat,
				"is_player": is_player,
				"row": r,
				"col": c,
				"state": "normal",
				"regen_timer": 0.0,
				"trap_mesh": null,
				"heal_tick_timer": 0.0
			})
		panel_nodes.append(row_arr)

	# Warm crisp gold-cream perimeter outline clearly showing where the player is standing.
	var outline := Node3D.new()
	outline.name = "HeroTileOutline"
	var ol_mat := StandardMaterial3D.new()
	ol_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ol_mat.albedo_color = Color(0.95, 0.92, 0.80, 0.98)
	ol_mat.emission_enabled = true
	ol_mat.emission = Color(0.94, 0.74, 0.36)
	ol_mat.emission_energy_multiplier = 2.6
	var ow: float = tsx - 0.16
	var od: float = tsz - 0.18
	var thick: float = 0.10
	var bar_h: float = 0.06
	for spec in [
		[Vector3(0.0, 0.055, -od * 0.5), Vector3(ow + thick, bar_h, thick)],
		[Vector3(0.0, 0.055, od * 0.5), Vector3(ow + thick, bar_h, thick)],
		[Vector3(-ow * 0.5, 0.055, 0.0), Vector3(thick, bar_h, od)],
		[Vector3(ow * 0.5, 0.055, 0.0), Vector3(thick, bar_h, od)],
	]:
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = spec[1] as Vector3
		bar.mesh = bm
		bar.material_override = ol_mat
		bar.position = spec[0] as Vector3
		outline.add_child(bar)
	panels_root.add_child(outline)
	_hero_tile_outline = outline
	_hero_tile_outline.position = _arena.grid_to_world_3d(int(_arena.hero_row), int(_arena.hero_col))

func set_panel_state(r: int, c: int, state: String) -> void:
	if _arena == null:
		return
	var panel_nodes: Array = _arena.panel_nodes
	if r < 0 or r >= panel_nodes.size() or c < 0 or c >= panel_nodes[r].size():
		return
	var p: Dictionary = panel_nodes[r][c]
	p["state"] = state
	if is_instance_valid(p.get("trap_mesh", null)):
		(p["trap_mesh"] as Node).queue_free()
	p["trap_mesh"] = null

	var is_player: bool = bool(p["is_player"])
	var slab: MeshInstance3D = p["slab"] as MeshInstance3D
	var plate: MeshInstance3D = p["plate"] as MeshInstance3D
	var core: MeshInstance3D = p["core"] as MeshInstance3D
	var mat: StandardMaterial3D = p["mat"] as StandardMaterial3D
	var rim_mat: StandardMaterial3D = p["rim_mat"] as StandardMaterial3D
	var core_mat: StandardMaterial3D = p["core_mat"] as StandardMaterial3D
	var group: Node3D = p["group"] as Node3D

	match state:
		"normal":
			p["regen_timer"] = 0.0
			p["heal_tick_timer"] = 0.0
			if is_instance_valid(slab): slab.visible = true
			if is_instance_valid(plate): plate.visible = true
			if is_instance_valid(core): core.visible = true
			if mat:
				mat.albedo_color = _arena.TILE_PLAYER_PLATE if is_player else _arena.TILE_ENEMY_PLATE
			if rim_mat:
				rim_mat.albedo_color = _arena.TILE_PLAYER_RIM if is_player else _arena.TILE_ENEMY_RIM
				rim_mat.emission = RIM_PLAYER_EMIT if is_player else RIM_ENEMY_EMIT
				rim_mat.emission_energy_multiplier = 0.24
			if core_mat:
				core_mat.albedo_color = CORE_PLAYER_ALBEDO if is_player else CORE_ENEMY_ALBEDO
				core_mat.emission = CORE_PLAYER_EMIT if is_player else CORE_ENEMY_EMIT
				core_mat.emission_energy_multiplier = 0.10
		"cracked":
			p["regen_timer"] = 0.0
			if is_instance_valid(slab): slab.visible = true
			if is_instance_valid(plate): plate.visible = true
			if is_instance_valid(core): core.visible = true
			if mat:
				mat.albedo_color = Color(0.28, 0.24, 0.16, 1.0)
			if core_mat:
				core_mat.albedo_color = Color(0.32, 0.25, 0.14, 1.0)
				core_mat.emission = Color(1.0, 0.65, 0.12)
			if rim_mat:
				rim_mat.albedo_color = Color(1.0, 0.72, 0.18)
				rim_mat.emission = Color(1.0, 0.65, 0.12)
				rim_mat.emission_energy_multiplier = 0.55
			var crack_root := Node3D.new()
			crack_root.name = "CrackOverlay"
			var crack_mat := StandardMaterial3D.new()
			crack_mat.albedo_color = Color(0.05, 0.03, 0.02, 1.0)
			crack_mat.emission_enabled = true
			crack_mat.emission = Color(1.0, 0.58, 0.12)
			crack_mat.emission_energy_multiplier = 1.6
			for ang in [32.0, -32.0]:
				var bar := MeshInstance3D.new()
				var bmesh := BoxMesh.new()
				bmesh.size = Vector3(2.15, 0.03, 0.12)
				bar.mesh = bmesh
				bar.material_override = crack_mat
				bar.position = Vector3(0.0, 0.026, 0.0)
				bar.rotation_degrees.y = float(ang)
				crack_root.add_child(bar)
			group.add_child(crack_root)
			p["trap_mesh"] = crack_root
		"broken":
			p["regen_timer"] = 5.5
			if is_instance_valid(slab): slab.visible = false
			if is_instance_valid(plate): plate.visible = false
			if is_instance_valid(core): core.visible = false
			if rim_mat:
				rim_mat.albedo_color = Color(0.16, 0.18, 0.24, 0.45)
				rim_mat.emission = Color(0.12, 0.15, 0.22)
				rim_mat.emission_energy_multiplier = 0.08
		"spike":
			p["regen_timer"] = 0.0
			if is_instance_valid(slab): slab.visible = true
			if is_instance_valid(plate): plate.visible = true
			if is_instance_valid(core): core.visible = true
			if mat:
				mat.albedo_color = Color(0.42, 0.06, 0.24, 1.0)
			if rim_mat:
				rim_mat.albedo_color = Color(1.0, 0.28, 0.12)
				rim_mat.emission = Color(1.0, 0.25, 0.10)
				rim_mat.emission_energy_multiplier = 0.70
			if core_mat:
				core_mat.emission = Color(1.0, 0.20, 0.15)
				core_mat.albedo_color = core_mat.emission.darkened(0.45)
			var spike_root := Node3D.new()
			spike_root.name = "SpikeTrap"
			var sp_mat := StandardMaterial3D.new()
			sp_mat.albedo_color = Color(1.0, 0.30, 0.15)
			sp_mat.emission_enabled = true
			sp_mat.emission = Color(1.0, 0.35, 0.10)
			sp_mat.emission_energy_multiplier = 2.6
			for off in [Vector3(-0.55, 0.28, -0.55), Vector3(0.55, 0.28, -0.55), Vector3(-0.55, 0.28, 0.55), Vector3(0.55, 0.28, 0.55)]:
				var cone := MeshInstance3D.new()
				var cmesh := CylinderMesh.new()
				cmesh.top_radius = 0.01
				cmesh.bottom_radius = 0.22
				cmesh.height = 0.56
				cone.mesh = cmesh
				cone.material_override = sp_mat
				cone.position = off as Vector3
				spike_root.add_child(cone)
			group.add_child(spike_root)
			p["trap_mesh"] = spike_root
		"poison":
			p["regen_timer"] = 0.0
			p["heal_tick_timer"] = 0.0
			if is_instance_valid(slab): slab.visible = true
			if is_instance_valid(plate): plate.visible = true
			if is_instance_valid(core): core.visible = true
			if mat:
				mat.albedo_color = Color(0.12, 0.36, 0.14, 1.0)
			if rim_mat:
				rim_mat.albedo_color = Color(0.32, 0.95, 0.25)
				rim_mat.emission = Color(0.32, 0.95, 0.25)
				rim_mat.emission_energy_multiplier = 0.70
			if core_mat:
				core_mat.emission = Color(0.32, 0.95, 0.25)
				core_mat.albedo_color = core_mat.emission.darkened(0.45)
			var pois_root := Node3D.new()
			pois_root.name = "PoisonHazard"
			var p_mat := StandardMaterial3D.new()
			p_mat.albedo_color = Color(0.35, 1.0, 0.30)
			p_mat.emission_enabled = true
			p_mat.emission = Color(0.32, 0.95, 0.25)
			p_mat.emission_energy_multiplier = 2.2
			for off in [Vector3(-0.38, 0.18, -0.25), Vector3(0.35, 0.22, 0.15), Vector3(0.0, 0.16, 0.38)]:
				var bub := MeshInstance3D.new()
				var smesh := SphereMesh.new()
				smesh.radius = 0.16
				smesh.height = 0.32
				bub.mesh = smesh
				bub.material_override = p_mat
				bub.position = off as Vector3
				pois_root.add_child(bub)
			group.add_child(pois_root)
			p["trap_mesh"] = pois_root
		"lava":
			p["regen_timer"] = 0.0
			if is_instance_valid(slab): slab.visible = true
			if is_instance_valid(plate): plate.visible = true
			if is_instance_valid(core): core.visible = true
			if mat:
				mat.albedo_color = Color(0.48, 0.12, 0.04, 1.0)
			if rim_mat:
				rim_mat.albedo_color = Color(1.0, 0.40, 0.08)
				rim_mat.emission = Color(1.0, 0.40, 0.08)
				rim_mat.emission_energy_multiplier = 0.85
			if core_mat:
				core_mat.emission = Color(1.0, 0.40, 0.08)
				core_mat.albedo_color = core_mat.emission.darkened(0.45)
			var lava_root := Node3D.new()
			lava_root.name = "LavaHazard"
			var l_mat := StandardMaterial3D.new()
			l_mat.albedo_color = Color(1.0, 0.35, 0.06)
			l_mat.emission_enabled = true
			l_mat.emission = Color(1.0, 0.42, 0.08)
			l_mat.emission_energy_multiplier = 2.6
			var crust := MeshInstance3D.new()
			var cmesh := BoxMesh.new()
			cmesh.size = Vector3(1.5, 0.06, 1.5)
			crust.mesh = cmesh
			crust.material_override = l_mat
			crust.position = Vector3(0.0, 0.04, 0.0)
			lava_root.add_child(crust)
			group.add_child(lava_root)
			p["trap_mesh"] = lava_root
		"ice":
			p["regen_timer"] = 0.0
			if is_instance_valid(slab): slab.visible = true
			if is_instance_valid(plate): plate.visible = true
			if is_instance_valid(core): core.visible = true
			if mat:
				mat.albedo_color = Color(0.38, 0.72, 0.92, 1.0)
			if rim_mat:
				rim_mat.albedo_color = Color(0.55, 0.92, 1.0)
				rim_mat.emission = Color(0.55, 0.92, 1.0)
				rim_mat.emission_energy_multiplier = 0.65
			if core_mat:
				core_mat.emission = Color(0.55, 0.92, 1.0)
				core_mat.albedo_color = core_mat.emission.darkened(0.45)
			var ice_root := Node3D.new()
			ice_root.name = "IceHazard"
			var i_mat := StandardMaterial3D.new()
			i_mat.albedo_color = Color(0.55, 0.90, 1.0, 0.85)
			i_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			i_mat.metallic = 0.35
			i_mat.roughness = 0.1
			i_mat.emission_enabled = true
			i_mat.emission = Color(0.45, 0.85, 1.0)
			i_mat.emission_energy_multiplier = 1.4
			var frost := MeshInstance3D.new()
			var fmesh := BoxMesh.new()
			fmesh.size = Vector3(1.55, 0.04, 1.55)
			frost.mesh = fmesh
			frost.material_override = i_mat
			frost.position = Vector3(0.0, 0.03, 0.0)
			ice_root.add_child(frost)
			group.add_child(ice_root)
			p["trap_mesh"] = ice_root
		"high":
			p["regen_timer"] = 0.0
			if is_instance_valid(slab): slab.visible = true
			if is_instance_valid(plate): plate.visible = true
			if is_instance_valid(core): core.visible = true
			if mat:
				mat.albedo_color = Color(0.26, 0.14, 0.52, 1.0)
			if rim_mat:
				rim_mat.albedo_color = Color(0.75, 0.55, 1.0)
				rim_mat.emission = Color(0.70, 0.50, 1.0)
				rim_mat.emission_energy_multiplier = 0.80
			if core_mat:
				core_mat.emission = Color(0.6, 0.4, 1.0)
				core_mat.albedo_color = core_mat.emission.darkened(0.45)
			var hi_root := Node3D.new()
			hi_root.name = "HighGround"
			var hi_mat := StandardMaterial3D.new()
			hi_mat.albedo_color = Color(0.30, 0.16, 0.72)
			hi_mat.emission_enabled = true
			hi_mat.emission = Color(0.55, 0.40, 1.0)
			hi_mat.emission_energy_multiplier = 0.9
			var hi_block := MeshInstance3D.new()
			var hi_mesh := BoxMesh.new()
			hi_mesh.size = Vector3(1.5, 0.45, 1.5)
			hi_block.mesh = hi_mesh
			hi_block.material_override = hi_mat
			hi_block.position = Vector3(0.0, 0.22, 0.0)
			hi_root.add_child(hi_block)
			group.add_child(hi_root)
			p["trap_mesh"] = hi_root
		"cover":
			p["regen_timer"] = 0.0
			if is_instance_valid(slab): slab.visible = true
			if is_instance_valid(plate): plate.visible = true
			if is_instance_valid(core): core.visible = true
			if mat:
				mat.albedo_color = Color(0.12, 0.22, 0.34, 1.0)
			if rim_mat:
				rim_mat.albedo_color = Color(0.35, 0.80, 1.0)
				rim_mat.emission = Color(0.30, 0.75, 1.0)
				rim_mat.emission_energy_multiplier = 0.70
			if core_mat:
				core_mat.albedo_color = Color(0.14, 0.25, 0.36, 1.0)
				core_mat.emission = Color(0.24, 0.62, 0.78)
			var cv_root := Node3D.new()
			cv_root.name = "CoverBuilding"
			var wall_mat := StandardMaterial3D.new()
			wall_mat.albedo_color = Color(0.22, 0.36, 0.55)
			wall_mat.emission_enabled = true
			wall_mat.emission = Color(0.20, 0.45, 0.75)
			wall_mat.emission_energy_multiplier = 0.9
			wall_mat.metallic = 0.3
			wall_mat.roughness = 0.7
			var win_mat := StandardMaterial3D.new()
			win_mat.albedo_color = Color(0.5, 0.9, 1.0)
			win_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			for spec in [[Vector3(-0.46, 0.275, -0.58), Vector3(0.68, 0.55, 0.44)], [Vector3(0.42, 0.21, -0.54), Vector3(0.74, 0.42, 0.44)]]:
				var pos_v: Vector3 = spec[0] as Vector3
				var sz_v: Vector3 = spec[1] as Vector3
				var bld := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = sz_v
				bld.mesh = bm
				bld.material_override = wall_mat
				bld.position = pos_v
				cv_root.add_child(bld)
				for wy in range(int(sz_v.y / 0.28)):
					var win := MeshInstance3D.new()
					var wm := BoxMesh.new()
					wm.size = Vector3(0.12, 0.08, 0.02)
					win.mesh = wm
					win.material_override = win_mat
					win.position = pos_v + Vector3(-0.12 if wy % 2 == 0 else 0.12, -sz_v.y * 0.5 + 0.22 + wy * 0.28, sz_v.z * 0.5 + 0.01)
					cv_root.add_child(win)
			group.add_child(cv_root)
			p["trap_mesh"] = cv_root
		"heal":
			p["regen_timer"] = 0.0
			p["heal_tick_timer"] = 0.0
			if is_instance_valid(slab): slab.visible = true
			if is_instance_valid(plate): plate.visible = true
			if is_instance_valid(core): core.visible = true
			if mat:
				mat.albedo_color = Color(0.08, 0.52, 0.30, 1.0)
			if rim_mat:
				rim_mat.albedo_color = Color(0.25, 1.0, 0.55)
				rim_mat.emission = Color(0.25, 1.0, 0.55)
				rim_mat.emission_energy_multiplier = 0.65
			if core_mat:
				core_mat.emission = Color(0.2, 1.0, 0.5)
				core_mat.albedo_color = core_mat.emission.darkened(0.45)
			var heal_root := Node3D.new()
			heal_root.name = "HealCross"
			var h_mat := StandardMaterial3D.new()
			h_mat.albedo_color = Color(0.35, 1.0, 0.65)
			h_mat.emission_enabled = true
			h_mat.emission = Color(0.30, 1.0, 0.60)
			h_mat.emission_energy_multiplier = 3.0
			for sz in [Vector3(0.85, 0.14, 0.26), Vector3(0.26, 0.14, 0.85)]:
				var bar := MeshInstance3D.new()
				var bmesh := BoxMesh.new()
				bmesh.size = sz as Vector3
				bar.mesh = bmesh
				bar.material_override = h_mat
				bar.position = Vector3(0.0, 0.28, 0.0)
				heal_root.add_child(bar)
			group.add_child(heal_root)
			p["trap_mesh"] = heal_root
		"overclock":
			p["regen_timer"] = 14.0
			if is_instance_valid(slab): slab.visible = true
			if is_instance_valid(plate): plate.visible = true
			if is_instance_valid(core): core.visible = true
			if mat:
				mat.albedo_color = Color(0.40, 0.22, 0.04, 1.0)
			if rim_mat:
				rim_mat.albedo_color = Color(1.0, 0.78, 0.18)
				rim_mat.emission = Color(1.0, 0.72, 0.12)
				rim_mat.emission_energy_multiplier = 0.85
			if core_mat:
				core_mat.emission = Color(1.0, 0.78, 0.20)
				core_mat.albedo_color = core_mat.emission.darkened(0.45)
			var oc_root := Node3D.new()
			oc_root.name = "OverclockNode"
			var oc_mat := StandardMaterial3D.new()
			oc_mat.albedo_color = Color(1.0, 0.84, 0.22)
			oc_mat.emission_enabled = true
			oc_mat.emission = Color(1.0, 0.75, 0.15)
			oc_mat.emission_energy_multiplier = 2.8
			var prism := MeshInstance3D.new()
			var pmesh := PrismMesh.new()
			pmesh.size = Vector3(0.55, 0.65, 0.55)
			prism.mesh = pmesh
			prism.material_override = oc_mat
			prism.position = Vector3(0.0, 0.42, 0.0)
			oc_root.add_child(prism)
			group.add_child(oc_root)
			p["trap_mesh"] = oc_root
		"shield_node":
			p["regen_timer"] = 16.0
			if is_instance_valid(slab): slab.visible = true
			if is_instance_valid(plate): plate.visible = true
			if is_instance_valid(core): core.visible = true
			if mat:
				mat.albedo_color = Color(0.06, 0.28, 0.46, 1.0)
			if rim_mat:
				rim_mat.albedo_color = Color(0.28, 0.92, 1.0)
				rim_mat.emission = Color(0.22, 0.88, 1.0)
				rim_mat.emission_energy_multiplier = 0.85
			if core_mat:
				core_mat.emission = Color(0.22, 0.90, 1.0)
				core_mat.albedo_color = core_mat.emission.darkened(0.45)
			var sh_root := Node3D.new()
			sh_root.name = "ShieldNode"
			var sh_mat := StandardMaterial3D.new()
			sh_mat.albedo_color = Color(0.32, 0.95, 1.0, 0.88)
			sh_mat.emission_enabled = true
			sh_mat.emission = Color(0.25, 0.92, 1.0)
			sh_mat.emission_energy_multiplier = 2.4
			sh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			var ring := MeshInstance3D.new()
			var rmesh := TorusMesh.new()
			rmesh.inner_radius = 0.52
			rmesh.outer_radius = 0.68
			ring.mesh = rmesh
			ring.material_override = sh_mat
			ring.position = Vector3(0.0, 0.30, 0.0)
			sh_root.add_child(ring)
			group.add_child(sh_root)
			p["trap_mesh"] = sh_root
		"data_drop":
			p["regen_timer"] = 12.0
			if is_instance_valid(slab): slab.visible = true
			if is_instance_valid(plate): plate.visible = true
			if is_instance_valid(core): core.visible = true
			if mat:
				mat.albedo_color = Color(0.08, 0.36, 0.26, 1.0)
			if rim_mat:
				rim_mat.albedo_color = Color(0.35, 1.0, 0.72)
				rim_mat.emission = Color(0.30, 1.0, 0.65)
				rim_mat.emission_energy_multiplier = 0.85
			if core_mat:
				core_mat.emission = Color(0.35, 1.0, 0.72)
				core_mat.albedo_color = core_mat.emission.darkened(0.45)
			var dd_root := Node3D.new()
			dd_root.name = "DataDrop"
			var dd_mat := StandardMaterial3D.new()
			dd_mat.albedo_color = Color(0.45, 1.0, 0.75)
			dd_mat.emission_enabled = true
			dd_mat.emission = Color(0.32, 1.0, 0.68)
			dd_mat.emission_energy_multiplier = 3.0
			var cube := MeshInstance3D.new()
			var cmesh := BoxMesh.new()
			cmesh.size = Vector3(0.46, 0.46, 0.46)
			cube.mesh = cmesh
			cube.material_override = dd_mat
			cube.position = Vector3(0.0, 0.48, 0.0)
			cube.rotation_degrees = Vector3(35.0, 45.0, 0.0)
			dd_root.add_child(cube)
			group.add_child(dd_root)
			p["trap_mesh"] = dd_root
		"void":
			p["regen_timer"] = 10.0
			p["heal_tick_timer"] = 0.0
			if is_instance_valid(slab): slab.visible = true
			if is_instance_valid(plate): plate.visible = true
			if is_instance_valid(core): core.visible = true
			if mat:
				mat.albedo_color = Color(0.03, 0.02, 0.07, 1.0)
			if rim_mat:
				rim_mat.albedo_color = Color(0.68, 0.45, 1.0)
				rim_mat.emission = Color(0.60, 0.35, 1.0)
				rim_mat.emission_energy_multiplier = 0.90
			if core_mat:
				core_mat.emission = Color(0.35, 0.12, 0.72)
				core_mat.albedo_color = core_mat.emission.darkened(0.45)
			var void_root := Node3D.new()
			void_root.name = "MemoryVoid"
			var disc := MeshInstance3D.new()
			var dmesh := CylinderMesh.new()
			dmesh.top_radius = 0.62
			dmesh.bottom_radius = 0.62
			dmesh.height = 0.03
			disc.mesh = dmesh
			var disc_mat := StandardMaterial3D.new()
			disc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			disc_mat.albedo_color = Color(0.02, 0.01, 0.04, 1.0)
			disc.material_override = disc_mat
			disc.position = Vector3(0.0, 0.05, 0.0)
			void_root.add_child(disc)
			var vring := MeshInstance3D.new()
			var vrmesh := TorusMesh.new()
			vrmesh.inner_radius = 0.60
			vrmesh.outer_radius = 0.76
			vring.mesh = vrmesh
			var vring_mat := StandardMaterial3D.new()
			vring_mat.albedo_color = Color(0.75, 0.50, 1.0, 0.92)
			vring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			vring_mat.emission_enabled = true
			vring_mat.emission = Color(0.75, 0.50, 1.0)
			vring_mat.emission_energy_multiplier = 2.6
			vring.material_override = vring_mat
			vring.position = Vector3(0.0, 0.08, 0.0)
			void_root.add_child(vring)
			group.add_child(void_root)
			p["trap_mesh"] = void_root
		"chess_trap":
			p["regen_timer"] = 10.0
			p["heal_tick_timer"] = 0.0
			if is_instance_valid(slab): slab.visible = true
			if is_instance_valid(plate): plate.visible = true
			if is_instance_valid(core): core.visible = true
			if mat:
				mat.albedo_color = Color(0.38, 0.08, 0.18, 1.0)
			if rim_mat:
				rim_mat.albedo_color = Color(1.0, 0.82, 0.25)
				rim_mat.emission = Color(1.0, 0.72, 0.20)
				rim_mat.emission_energy_multiplier = 0.95
			if core_mat:
				core_mat.emission = Color(0.95, 0.28, 0.45)
				core_mat.albedo_color = core_mat.emission.darkened(0.45)
			var ct_root := Node3D.new()
			ct_root.name = "ChessTrap"
			var ct_ring := MeshInstance3D.new()
			var ct_rm := TorusMesh.new()
			ct_rm.inner_radius = 0.56
			ct_rm.outer_radius = 0.72
			ct_ring.mesh = ct_rm
			var ct_mat := StandardMaterial3D.new()
			ct_mat.albedo_color = Color(1.0, 0.84, 0.28, 0.95)
			ct_mat.emission_enabled = true
			ct_mat.emission = Color(1.0, 0.72, 0.22)
			ct_mat.emission_energy_multiplier = 2.6
			ct_ring.material_override = ct_mat
			ct_ring.position = Vector3(0.0, 0.09, 0.0)
			ct_root.add_child(ct_ring)
			group.add_child(ct_root)
			p["trap_mesh"] = ct_root
		"invaded":
			p["regen_timer"] = 8.0
			if is_instance_valid(slab): slab.visible = true
			if is_instance_valid(plate): plate.visible = true
			if is_instance_valid(core): core.visible = true
			if mat:
				mat.albedo_color = Color(0.06, 0.36, 0.62, 1.0)
			if rim_mat:
				rim_mat.albedo_color = Color(0.30, 0.95, 1.0)
				rim_mat.emission = Color(0.25, 0.92, 1.0)
				rim_mat.emission_energy_multiplier = 1.05
			if core_mat:
				core_mat.emission = Color(0.25, 0.95, 1.0)
				core_mat.albedo_color = core_mat.emission.darkened(0.45)
			var inv_root := Node3D.new()
			inv_root.name = "InvadedTurf"
			var chev_mat := StandardMaterial3D.new()
			chev_mat.albedo_color = Color(0.42, 1.0, 1.0)
			chev_mat.emission_enabled = true
			chev_mat.emission = Color(0.25, 0.95, 1.0)
			chev_mat.emission_energy_multiplier = 2.4
			for ang in [34.0, -34.0]:
				var bar := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(0.85, 0.04, 0.14)
				bar.mesh = bm
				bar.material_override = chev_mat
				bar.position = Vector3(-0.28 if ang > 0.0 else 0.28, 0.04, 0.0)
				bar.rotation_degrees.y = float(ang)
				inv_root.add_child(bar)
			group.add_child(inv_root)
			p["trap_mesh"] = inv_root

func _make_tile_label(txt: String, col: Color, pos: Vector3, fsize: int) -> Label3D:
	var lbl := Label3D.new()
	lbl.text = txt
	lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	lbl.font_size = fsize
	lbl.pixel_size = 0.010
	lbl.modulate = col
	lbl.outline_size = 8
	lbl.position = pos
	return lbl

func update_panel_visuals(delta: float) -> void:
	if _arena == null:
		return
	var panel_nodes: Array = _arena.panel_nodes
	var rows: int = int(_arena.rows)
	var lanes: int = int(_arena.lanes)
	var hero_row: int = int(_arena.hero_row)
	var hero_col: int = int(_arena.hero_col)
	var enemy_min_row: int = int(_arena.enemy_min_row)
	var is_battle_active: bool = bool(_arena.is_battle_active)
	var hero_shield_active: bool = bool(_arena.hero_shield_active)
	var enemies: Array = _arena.enemies
	var tut_target: Vector2i = _arena._tut_move_target

	var t: float = float(Time.get_ticks_msec()) * 0.006
	var locked: Dictionary = _arena._get_locked_enemy()
	var has_locked: bool = not locked.is_empty()
	for r in range(rows):
		for c in range(lanes):
			if r >= panel_nodes.size() or c >= panel_nodes[r].size():
				continue
			var p: Dictionary = panel_nodes[r][c]
			var st: String = str(p.get("state", "normal"))
			var core_mat: StandardMaterial3D = p["core_mat"] as StandardMaterial3D
			var rim_mat: StandardMaterial3D = p["rim_mat"] as StandardMaterial3D
			if st == "broken":
				p["regen_timer"] = float(p.get("regen_timer", 0.0)) - delta
				if float(p["regen_timer"]) <= 0.0:
					_arena.set_panel_state(r, c, "normal")
				else:
					rim_mat.emission_energy_multiplier = 0.08
					continue
			elif st == "heal":
				var htm: Node3D = p.get("trap_mesh", null) as Node3D
				if is_instance_valid(htm):
					htm.rotation.y += delta * 2.2
				if r == hero_row and c == hero_col and Global.hp < Global.max_hp:
					p["heal_tick_timer"] = float(p.get("heal_tick_timer", 0.0)) + delta
					if float(p["heal_tick_timer"]) >= 1.5:
						p["heal_tick_timer"] = 0.0
						Global.heal_hp(6)
						_arena._spawn_heal_vfx(r, c)
						_arena.player_hit.emit(0, Global.hp)
			elif st == "poison":
				if r == hero_row and c == hero_col and is_battle_active:
					p["heal_tick_timer"] = float(p.get("heal_tick_timer", 0.0)) + delta
					if float(p["heal_tick_timer"]) >= 1.2:
						p["heal_tick_timer"] = 0.0
						if not hero_shield_active:
							_arena._damage_hero(5)
							var p_pos: Vector3 = _arena.grid_to_world_3d(r, c) + Vector3(0.0, 0.95, 0.0)
							_arena.spawn_floating_text(p_pos, "⊗ POISON -5", Color(0.4, 1.0, 0.35))
							_arena.spawn_impact_sparks(p_pos, Color(0.35, 1.0, 0.3), 10)
			elif st == "void":
				var vm: Node3D = p.get("trap_mesh", null) as Node3D
				if is_instance_valid(vm):
					vm.rotation.y -= delta * 2.4
				p["regen_timer"] = float(p.get("regen_timer", 0.0)) - delta
				if float(p["regen_timer"]) <= 0.0:
					_arena.set_panel_state(r, c, "normal")
					st = "normal"
				elif r == hero_row and c == hero_col and is_battle_active:
					p["heal_tick_timer"] = float(p.get("heal_tick_timer", 0.0)) + delta
					if float(p["heal_tick_timer"]) >= 1.5:
						p["heal_tick_timer"] = 0.0
						if not hero_shield_active:
							_arena._damage_hero(4)
							_arena.prompt_lock_timer = maxf(float(_arena.prompt_lock_timer), 1.6)
							_arena.prompts_locked_changed.emit(float(_arena.prompt_lock_timer))
							var v_pos: Vector3 = _arena.grid_to_world_3d(r, c) + Vector3(0.0, 0.95, 0.0)
							_arena.spawn_floating_text(v_pos, "◌ FORGOTTEN! -4", Color(0.82, 0.58, 1.0))
			elif st == "chess_trap":
				var ctm: Node3D = p.get("trap_mesh", null) as Node3D
				if is_instance_valid(ctm):
					ctm.rotation.y += delta * 2.8
				p["regen_timer"] = float(p.get("regen_timer", 0.0)) - delta
				if float(p["regen_timer"]) <= 0.0:
					_arena.set_panel_state(r, c, "normal")
					st = "normal"
				elif is_battle_active:
					var stepped_e: Dictionary = {}
					for en in enemies:
						if bool(en.get("alive", false)) and int(en.get("row", -1)) == r and int(en.get("col", -1)) == c:
							stepped_e = en
							break
					if not stepped_e.is_empty():
						p["heal_tick_timer"] = float(p.get("heal_tick_timer", 0.0)) + delta
						if float(p["heal_tick_timer"]) >= 0.35:
							var te_pos: Vector3 = _arena.grid_to_world_3d(r, c) + Vector3(0.0, 1.35, 0.0)
							stepped_e["sera_marked_until"] = Time.get_ticks_msec() + 4500
							_arena._damage_enemy(int(stepped_e["index"]), 28, "Chess Trap", "Disrupt", false, false)
							_arena.spawn_affinity_callout_3d(te_pos + Vector3(0.0, 0.45, 0.0), "◆ CHESS TRAP! -28", Color(1.0, 0.42, 0.58))
							_arena.set_panel_state(r, c, "normal")
							st = "normal"
			elif st == "invaded":
				p["regen_timer"] = float(p.get("regen_timer", 0.0)) - delta
				if float(p["regen_timer"]) <= 0.0:
					_arena.set_panel_state(r, c, "normal")
					st = "normal"
			elif st in ["overclock", "shield_node", "data_drop"]:
				var tm: Node3D = p.get("trap_mesh", null) as Node3D
				if is_instance_valid(tm) and tm.get_child_count() > 0:
					(tm.get_child(0) as Node3D).rotation.y += delta * (2.6 if st == "data_drop" else 1.8)
				p["regen_timer"] = float(p.get("regen_timer", 0.0)) - delta
				if float(p["regen_timer"]) <= 0.0:
					_arena.set_panel_state(r, c, "normal")
					st = "normal"

			var is_hero_tile: bool = (r == hero_row and c == hero_col)
			var is_enemy_tile: bool = false
			for e in enemies:
				if bool(e["alive"]) and int(e["row"]) == r and int(e["col"]) == c:
					is_enemy_tile = true
					break

			if is_hero_tile:
				core_mat.emission_energy_multiplier = sin(t * 2.0) * 0.14 + 0.55
				rim_mat.emission_energy_multiplier = 1.15
				if is_instance_valid(_hero_tile_outline):
					_hero_tile_outline.position = _hero_tile_outline.position.lerp(_arena.grid_to_world_3d(r, c), clampf(delta * 20.0, 0.0, 1.0))
					var op: float = 1.0 + sin(t * 2.4) * 0.025
					_hero_tile_outline.scale = Vector3(op, 1.0, op)
			elif tut_target.x == r and tut_target.y == c:
				core_mat.emission = Color(1.0, 0.85, 0.22)
				core_mat.emission_energy_multiplier = 0.85 + sin(t * 4.0) * 0.35
				rim_mat.emission = Color(1.0, 0.92, 0.35)
				rim_mat.emission_energy_multiplier = 1.35
			elif is_enemy_tile:
				core_mat.emission_energy_multiplier = sin(t * 2.0 + 1.2) * 0.12 + 0.40
				rim_mat.emission_energy_multiplier = 0.65 if (has_locked and c == hero_col) else 0.50
			elif st in ["spike", "poison", "lava", "ice", "void", "chess_trap", "invaded"]:
				core_mat.emission_energy_multiplier = 0.55 + sin(t * 3.0) * 0.20
				rim_mat.emission_energy_multiplier = 0.72
			elif st == "heal":
				core_mat.emission_energy_multiplier = 0.50 + sin(t * 2.5) * 0.15
				rim_mat.emission_energy_multiplier = 0.65
			elif st in ["overclock", "shield_node", "data_drop"]:
				core_mat.emission_energy_multiplier = 0.55 + sin(t * 3.0) * 0.18
				rim_mat.emission_energy_multiplier = 0.85
			elif st == "cracked":
				core_mat.emission_energy_multiplier = 0.25
				rim_mat.emission_energy_multiplier = 0.55
			elif has_locked and r >= enemy_min_row and c == hero_col:
				core_mat.emission_energy_multiplier = 0.20
				rim_mat.emission_energy_multiplier = 0.58
			else:
				core_mat.emission_energy_multiplier = 0.06
				rim_mat.emission_energy_multiplier = 0.14

func place_battle_terrain(config: Dictionary) -> void:
	if _arena == null:
		return
	if bool(config.get("is_tutorial", false)) or bool(config.get("is_chip_tutorial", false)) or bool(config.get("is_tile_tutorial", false)) or bool(config.get("is_element_tutorial", false)) or bool(config.get("no_tactical_tiles", false)):
		return
	var panel_nodes: Array = _arena.panel_nodes
	var pmax: int = int(_arena.player_max_row)
	var h_row: int = int(_arena.hero_row)
	var h_col: int = int(_arena.hero_col)
	var has_terrain: bool = false
	var cells: Array[Vector2i] = []
	for r in range(mini(pmax + 1, panel_nodes.size())):
		for c in range(panel_nodes[r].size()):
			var st: String = str(panel_nodes[r][c].get("state", "normal"))
			if st == "high" or st == "cover":
				has_terrain = true
			elif st == "normal" and not (r == h_row and c == h_col):
				cells.append(Vector2i(r, c))
	if has_terrain or cells.is_empty():
		return
	cells.shuffle()
	var is_sb: bool = bool(config.get("is_sandbox", false)) and not bool(config.get("is_agent_trial", false))
	var high_count: int = 2 if is_sb else 1
	var total: int = mini(high_count + 1, cells.size())
	for i in range(total):
		_arena.set_panel_state(cells[i].x, cells[i].y, "high" if i < high_count else "cover")

func update_tactical_tiles(delta: float) -> void:
	if _arena == null:
		return
	var cfg: Dictionary = _arena.current_config
	if bool(_arena._tut_shield) or bool(cfg.get("is_tutorial", false)) or bool(cfg.get("is_chip_tutorial", false)) or bool(cfg.get("no_tactical_tiles", false)):
		return
	_arena._tactical_tile_timer = float(_arena._tactical_tile_timer) - delta
	if float(_arena._tactical_tile_timer) > 0.0:
		return
	_arena._tactical_tile_timer = float(_arena.TACTICAL_TILE_INTERVAL)
	var panel_nodes: Array = _arena.panel_nodes
	var player_max_row: int = int(_arena.player_max_row)
	var hero_row: int = int(_arena.hero_row)
	var hero_col: int = int(_arena.hero_col)
	var active_cnt: int = 0
	var free_cells: Array[Vector2i] = []
	for r in range(mini(player_max_row + 1, panel_nodes.size())):
		for c in range(panel_nodes[r].size()):
			var st: String = str(panel_nodes[r][c].get("state", "normal"))
			if st in ["overclock", "shield_node", "data_drop"]:
				active_cnt += 1
			elif st == "normal" and not (r == hero_row and c == hero_col):
				free_cells.append(Vector2i(r, c))
	if active_cnt >= 1 or free_cells.is_empty():
		return
	var pick: Vector2i = free_cells[randi() % free_cells.size()]
	var kinds: Array[String] = ["overclock", "shield_node", "data_drop"]
	var chosen: String = kinds[randi() % kinds.size()]
	_arena.set_panel_state(pick.x, pick.y, chosen)
	SoundManager.play_tile_spawn()
	var wp: Vector3 = _arena.grid_to_world_3d(pick.x, pick.y) + Vector3(0.0, 0.85, 0.0)
	match chosen:
		"overclock":
			_arena.spawn_floating_text(wp, "⚡ OVERCLOCK TILE!", Color(1.0, 0.85, 0.22))
		"shield_node":
			_arena.spawn_floating_text(wp, "◇ SHIELD NODE!", Color(0.32, 0.95, 1.0))
		"data_drop":
			_arena.spawn_floating_text(wp, "◈ DATA DROP!", Color(0.40, 1.0, 0.72))
