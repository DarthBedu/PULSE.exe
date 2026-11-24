extends SceneTree

## Loads the arena, HUD, tuning panel and recorder scripts so parse errors show up. Run:
## godot --headless --path godot --script tools/tuning_load_test.gd

func _init() -> void:
	var fails := 0
	for p in ["res://scripts/battle/battle_tuning.gd", "res://scripts/battle/battle_recorder.gd",
			"res://scripts/battle/battle_tuning_panel.gd", "res://scripts/battle/arena_25d.gd",
			"res://scripts/battle/battle_hud.gd"]:
		var s = load(p)
		if s == null or not (s is GDScript) or not (s as GDScript).can_instantiate():
			print("FAIL load ", p)
			fails += 1
		else:
			print("ok ", p)
	var t := BattleTuning.to_text()
	var extra := {}
	if BattleTuning.from_text(t, extra) != "":
		print("FAIL tuning text round trip")
		fails += 1
	print("TUNING LOAD TEST: ", "PASS" if fails == 0 else "%d failures" % fails)
	quit(fails)
