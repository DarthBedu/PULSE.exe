class_name DataRegistry
extends RefCounted

## Utility for loading all `.tres` / `.res` Resource files from a data folder.
## Example: `var agents := DataRegistry.load_dir("res://data/agents")`

static func load_dir(dir_path: String) -> Array[Resource]:
	var out: Array[Resource] = []
	var da := DirAccess.open(dir_path)
	if da == null:
		return out
	da.list_dir_begin()
	var fname := da.get_next()
	while fname != "":
		if not da.current_is_dir() and (fname.ends_with(".tres") or fname.ends_with(".res")):
			var res := ResourceLoader.load(dir_path.path_join(fname))
			if res:
				out.append(res)
		fname = da.get_next()
	da.list_dir_end()
	return out
