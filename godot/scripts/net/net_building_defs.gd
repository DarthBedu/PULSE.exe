extends RefCounted
class_name NetBuildingDefs

## Exact measured 2:1 isometric corner anchors & footprint specs for V-fold Net structures.
## Generated from godot/tools/measure_net_buildings.py.

const SPECS: Dictionary = {
	"shop_kairo_mart.png": {"footprint": Vector2(2.0, 3.0), "scale_mode": "footprint", "tip_x_uv": 0.4469, "tip_y_uv": 0.9000, "left_u": 0.1437, "right_u": 0.8500},
	"shop_mod_forge.png": {"footprint": Vector2(2.0, 3.0), "scale_mode": "footprint", "tip_x_uv": 0.4313, "tip_y_uv": 0.9000, "left_u": 0.1125, "right_u": 0.9000},
	"shop_style_boutique.png": {"footprint": Vector2(2.0, 3.0), "scale_mode": "footprint", "tip_x_uv": 0.4313, "tip_y_uv": 0.9125, "left_u": 0.1062, "right_u": 0.8875},
	"shop_chip_arcade.png": {"footprint": Vector2(3.0, 2.0), "scale_mode": "footprint", "tip_x_uv": 0.5563, "tip_y_uv": 0.8750, "left_u": 0.1812, "right_u": 0.8125},
	"shop_data_cafe_v2.png": {"footprint": Vector2(2.0, 2.0), "scale_mode": "footprint", "tip_x_uv": 0.5469, "tip_y_uv": 0.9062, "left_u": 0.1187, "right_u": 0.8500},
	"shop_task_hall.png": {"footprint": Vector2(3.0, 2.0), "scale_mode": "footprint", "tip_x_uv": 0.5875, "tip_y_uv": 0.9563, "left_u": 0.0688, "right_u": 0.9437},
	"quarantine_gate.png": {"footprint": Vector2(2.0, 1.0), "scale_mode": "footprint", "tip_x_uv": 0.6750, "tip_y_uv": 0.9187, "left_u": 0.1562, "right_u": 0.8375},
	"archive_core_gate.png": {"footprint": Vector2(2.0, 1.0), "scale_mode": "footprint", "tip_x_uv": 0.6969, "tip_y_uv": 0.9812, "left_u": 0.1187, "right_u": 0.8375},
	"core_fountain_v2.png": {"footprint": Vector2(2.0, 2.0), "scale_mode": "footprint", "tip_x_uv": 0.4938, "tip_y_uv": 0.9250, "left_u": 0.2000, "right_u": 0.7938},
	"newsboard_kiosk.png": {"footprint": Vector2(1.0, 1.0), "scale_mode": "height", "tip_x_uv": 0.7031, "tip_y_uv": 0.9167, "left_u": 0.1979, "right_u": 0.7708},
	"prop_relay_switch.png": {"footprint": Vector2(1.0, 1.0), "scale_mode": "height", "tip_x_uv": 0.4688, "tip_y_uv": 0.8646, "left_u": 0.2708, "right_u": 0.7292},
	"prop_lore_terminal.png": {"footprint": Vector2(1.0, 1.0), "scale_mode": "height", "tip_x_uv": 0.5052, "tip_y_uv": 0.8646, "left_u": 0.2500, "right_u": 0.7604},
	"prop_service_hatch.png": {"footprint": Vector2(1.0, 1.0), "scale_mode": "height", "tip_x_uv": 0.4635, "tip_y_uv": 0.8021, "left_u": 0.1771, "right_u": 0.9479},
	"prop_archive_shelf.png": {"footprint": Vector2(1.0, 1.0), "scale_mode": "height", "tip_x_uv": 0.5573, "tip_y_uv": 0.9375, "left_u": 0.2500, "right_u": 0.6771},
	"server_pillar.png": {"footprint": Vector2(1.0, 1.0), "scale_mode": "height", "tip_x_uv": 0.4922, "tip_y_uv": 0.9583, "left_u": 0.1406, "right_u": 0.8438},
	"cyber_planter.png": {"footprint": Vector2(1.0, 1.0), "scale_mode": "height", "tip_x_uv": 0.4922, "tip_y_uv": 0.9531, "left_u": 0.1875, "right_u": 0.7969},
	"plaza_bench.png": {"footprint": Vector2(1.2, 0.7), "scale_mode": "height", "tip_x_uv": 0.3516, "tip_y_uv": 0.9062, "left_u": 0.1094, "right_u": 0.8750},
	"supply_crate.png": {"footprint": Vector2(1.0, 1.0), "scale_mode": "height", "tip_x_uv": 0.5078, "tip_y_uv": 0.8906, "left_u": 0.1406, "right_u": 0.8438},
	"prop_vending.png": {"footprint": Vector2(0.8, 0.9), "scale_mode": "height", "tip_x_uv": 0.4375, "tip_y_uv": 1.0000, "left_u": 0.1250, "right_u": 0.8125},
}

static func get_spec(tex: Texture2D) -> Dictionary:
	if tex == null or tex.resource_path == "":
		return {}
	var key := tex.resource_path.get_file()
	if SPECS.has(key):
		return SPECS[key] as Dictionary
	return {}
