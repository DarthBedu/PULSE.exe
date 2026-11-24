extends SceneTree

## Builds the Tensor Grid battle sprite for every body x outfit x hair x face and checks it.
## Run on PC:  godot --headless --path godot --script res://tools/battle_sprite_audit.gd
## Optional:   add  -- quick   to test only ~60 random looks (about 10 seconds).
## Checks per look: 26 frames, none empty, none touching the frame edge (clipped), feet height steady.
## The shoot frames reach the right edge on purpose (cannon flash), so that one case is ignored.

const FW := AgentLookCompositor.B_FW
const FH := AgentLookCompositor.B_FH

var _fails: Array = []
var _times: Array = []
var _feet_bottoms: Array = []

func _initialize() -> void:
	var quick := OS.get_cmdline_user_args().has("quick")
	var looks: Array = _all_looks() if not quick else _random_looks(60)
	print("[AUDIT] looks to test: ", looks.size(), " (quick=", quick, ")")
	var t_all := Time.get_ticks_msec()
	for i in range(looks.size()):
		_check(looks[i])
		if (i + 1) % 200 == 0:
			print("[AUDIT] ... ", i + 1, "/", looks.size())
	_report(looks.size(), Time.get_ticks_msec() - t_all)
	quit(1 if _fails.size() > 0 else 0)

func _ids(category: String, body: String) -> Array:
	var out: Array = []
	for e in AgentLookCompositor.list_for(category, body):
		out.append(str(e.get("id", "")))
	return out

func _all_looks() -> Array:
	var out: Array = []
	for b in _ids("body", "all"):
		for o in _ids("outfit", b):
			for h in _ids("hair", b):
				for f in _ids("face", b):
					out.append({"body": b, "outfit": o, "hair": h, "face": f})
	return out

func _random_looks(n: int) -> Array:
	var out: Array = []
	for i in range(n):
		out.append(AgentLookCompositor.randomize_look())
	return out

func _name_of(look: Dictionary) -> String:
	return "%s/%s/%s/%s" % [look.get("body"), look.get("outfit"), look.get("hair"), look.get("face")]

func _check(look: Dictionary) -> void:
	AgentLookCompositor._battle_cache.clear()
	var t0 := Time.get_ticks_msec()
	var sf := AgentLookCompositor.compose_battle_frames(look)
	_times.append(Time.get_ticks_msec() - t0)
	var nm := _name_of(look)
	if sf == null:
		_fails.append("%s: no SpriteFrames" % nm)
		return
	for anim in ["idle", "move", "shoot", "charge", "sword", "hurt"]:
		if not sf.has_animation(anim) or sf.get_frame_count(anim) == 0:
			_fails.append("%s: animation '%s' missing" % [nm, anim])
	var total := 0
	for anim in sf.get_animation_names():
		total += sf.get_frame_count(anim)
	if total != AgentLookCompositor.B_NF:
		_fails.append("%s: %d frames, expected %d" % [nm, total, AgentLookCompositor.B_NF])
	for anim in sf.get_animation_names():
		for k in range(sf.get_frame_count(anim)):
			var tex := sf.get_frame_texture(anim, k)
			if tex == null:
				_fails.append("%s: %s[%d] null texture" % [nm, anim, k])
				continue
			var img := tex.get_image()
			if img == null or img.is_empty():
				_fails.append("%s: %s[%d] empty image" % [nm, anim, k])
				continue
			var r := img.get_used_rect()
			if r.size.x == 0 or r.size.y == 0:
				_fails.append("%s: %s[%d] fully transparent" % [nm, anim, k])
			elif r.position.x <= 0 or r.position.y <= 0 or (r.end.x >= FW and anim != "shoot") or r.end.y >= FH:
				var sides := PackedStringArray()
				if r.position.x <= 0: sides.append("left")
				if r.position.y <= 0: sides.append("top")
				if r.end.x >= FW and anim != "shoot": sides.append("right")
				if r.end.y >= FH: sides.append("bottom")
				_fails.append("%s: %s[%d] touches %s edge %s" % [nm, anim, k, "+".join(sides), str(r)])
			if anim == "idle" and k == 0 and r.size.y > 0:
				_feet_bottoms.append(r.end.y)

func _report(n: int, total_ms: int) -> void:
	_times.sort()
	var avg := 0.0
	for t in _times:
		avg += float(t)
	avg /= max(1, _times.size())
	print("[AUDIT] ---- RESULT ----")
	print("[AUDIT] looks: %d, total %.1f s" % [n, total_ms / 1000.0])
	if _times.size() > 0:
		print("[AUDIT] build ms: avg %.0f, median %d, worst %d" % [avg, _times[_times.size() / 2], _times[_times.size() - 1]])
	if _feet_bottoms.size() > 0:
		_feet_bottoms.sort()
		print("[AUDIT] idle bottom row: min %d, median %d, max %d (spread shows feet jumping between looks)" % [_feet_bottoms[0], _feet_bottoms[_feet_bottoms.size() / 2], _feet_bottoms[_feet_bottoms.size() - 1]])
	print("[AUDIT] failures: ", _fails.size())
	# Group by message type so a repeated problem prints once with a count.
	var groups: Dictionary = {}
	for f in _fails:
		var key: String = str(f).substr(str(f).find(": ") + 2)
		var ia := key.find("[")
		var ib := key.find("]")
		if ia > 0 and ib > ia:
			var edge := key.find(" edge")
			key = key.substr(0, ia) + (key.substr(ib + 1, edge - ib - 1) if edge > 0 else key.substr(ib + 1))
		if not groups.has(key):
			groups[key] = {"count": 0, "example": f}
		groups[key]["count"] += 1
	for k in groups:
		print("[AUDIT] FAIL x%d  e.g. %s" % [groups[k]["count"], groups[k]["example"]])
