extends Node

## Headless verification runner invoked by godot/tools/verify_godot.ps1 -Mode check.
## Compiles and validates dynamically loaded scripts (Net zones, events, UI modal components)
## plus main.tscn with real autoloads active so parse errors in lazy-loaded files cannot slip through.

const SCAN_DIRS: Array[String] = [
	"res://scripts/net/zones",
	"res://scripts/net/events",
	"res://scripts/battle/events",
	"res://scripts/ui/components",
]

func _ready() -> void:
	SaveManager.saves_blocked = true
	call_deferred("_run_checks")

func _run_checks() -> void:
	var checked_count: int = 0
	var failures: Array[String] = []

	# Verify main.tscn compiles cleanly
	var main_packed = ResourceLoader.load("res://scenes/main/main.tscn")
	if not (main_packed is PackedScene):
		failures.append("res://scenes/main/main.tscn (failed to load PackedScene)")

	# Verify every dynamically loaded GDScript in SCAN_DIRS
	for dir_path in SCAN_DIRS:
		var files: Array[String] = _collect_gd_files(dir_path)
		for fpath in files:
			checked_count += 1
			var res = ResourceLoader.load(fpath, "", ResourceLoader.CACHE_MODE_IGNORE)
			if not (res is GDScript) or not (res as GDScript).can_instantiate():
				failures.append(fpath)

	if failures.is_empty():
		print("[VERIFY_DYNAMIC] OK: verified %d dynamic scripts + main.tscn" % checked_count)
		get_tree().quit(0)
	else:
		for f in failures:
			push_error("Failed to load script \"%s\" (dynamic verify check)" % f)
		get_tree().quit(1)

func _collect_gd_files(dir_path: String) -> Array[String]:
	var out: Array[String] = []
	var da := DirAccess.open(dir_path)
	if da == null:
		return out
	da.list_dir_begin()
	var fname: String = da.get_next()
	while fname != "":
		if not da.current_is_dir() and fname.ends_with(".gd"):
			out.append(dir_path.path_join(fname))
		fname = da.get_next()
	da.list_dir_end()
	out.sort()
	return out
