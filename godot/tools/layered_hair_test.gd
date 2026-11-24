extends SceneTree
## Run: godot --headless --path godot --script res://tools/layered_hair_test.gd
## Builds the layered hero (bald + recoloured hair) for every hair colour, checks size/source/time and
## writes user://layered_hair_preview.png (frame 0 of each colour side by side, 3x).

func _init() -> void:
	var colours: Array = AgentLookCompositor.list_for("hairColor")
	var fails := 0
	var thumbs: Array = []
	var jobs: Array = []
	for outfit in ["f_combat", "f_hoodie", "f_coat"]:
		for hair_id in ["long", "ponytail"]:
			for c in colours:
				jobs.append([outfit, c, hair_id])
	for job in jobs:
		var c = job[1]
		var cid: String = str(c.get("id", ""))
		var look := {"body": "base", "outfit": job[0], "hair": job[2], "hairColor": cid}
		print(job[0], " ", job[2])
		HeroBattleCache.clear_all()
		var sf: SpriteFrames = HeroBattleCache.get_frames(look)
		var ok := sf != null and HeroBattleCache.last_is_art
		var n_idle := sf.get_frame_count("idle") if sf != null else 0
		print("%-9s source=%-6s art=%s ms=%d idle=%d" % [cid, HeroBattleCache.last_source, str(HeroBattleCache.last_is_art), HeroBattleCache.last_ms, n_idle])
		if not ok or n_idle != 8:
			fails += 1
			continue
		# second call must come from memory, and a fresh memory must come from disk
		HeroBattleCache.get_frames(look)
		if HeroBattleCache.last_source != "memory":
			fails += 1
			print("  FAIL: expected memory")
		HeroBattleCache.clear_memory()
		HeroBattleCache.get_frames(look)
		# silver uses the whole hand-drawn strip directly (source "art"); every other colour is cached on disk
		var expect_src := "art" if (cid == "silver" and job[0] == "f_combat" and job[2] == "long") else "disk"
		if HeroBattleCache.last_source != expect_src or not HeroBattleCache.last_is_art:
			fails += 1
			print("  FAIL: expected disk + art, got %s %s" % [HeroBattleCache.last_source, str(HeroBattleCache.last_is_art)])
		var at := sf.get_frame_texture("idle", 0) as AtlasTexture
		thumbs.append(at.get_image())
	# outfit colours: hoodie and coat in every outfitColor, checked and previewed in a second sheet
	var othumbs: Array = []
	for outfit in ["f_hoodie", "f_coat"]:
		for oc in AgentLookCompositor.list_for("outfitColor"):
			var ocid: String = str(oc.get("id", ""))
			var olook := {"body": "base", "outfit": outfit, "hair": "ponytail", "hairColor": "silver", "outfitColor": ocid}
			HeroBattleCache.clear_all()
			var osf: SpriteFrames = HeroBattleCache.get_frames(olook)
			var ook := osf != null and HeroBattleCache.last_is_art and osf.get_frame_count("idle") == 8
			print("%-9s %-9s source=%-6s art=%s ms=%d" % [outfit, ocid, HeroBattleCache.last_source, str(HeroBattleCache.last_is_art), HeroBattleCache.last_ms])
			if not ook:
				fails += 1
				continue
			othumbs.append((osf.get_frame_texture("idle", 0) as AtlasTexture).get_image())
	var w := 149 * 3
	var h := 133 * 3
	var osheet := Image.create(w * maxi(othumbs.size(), 1), h, false, Image.FORMAT_RGBA8)
	osheet.fill(Color(0.07, 0.07, 0.11, 1))
	for i in range(othumbs.size()):
		var oim: Image = othumbs[i]
		oim.convert(Image.FORMAT_RGBA8)
		oim.resize(w, h, Image.INTERPOLATE_NEAREST)
		osheet.blend_rect(oim, Rect2i(0, 0, w, h), Vector2i(i * w, 0))
	osheet.save_png("user://outfit_colour_preview.png")
	var sheet := Image.create(w * thumbs.size(), h, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.07, 0.07, 0.11, 1))
	for i in range(thumbs.size()):
		var im: Image = thumbs[i]
		im.convert(Image.FORMAT_RGBA8)
		im.resize(w, h, Image.INTERPOLATE_NEAREST)
		sheet.blend_rect(im, Rect2i(0, 0, w, h), Vector2i(i * w, 0))
	sheet.save_png("user://layered_hair_preview.png")
	print("preview: ", ProjectSettings.globalize_path("user://layered_hair_preview.png"))
	HeroBattleCache.clear_all()
	print("RESULT: %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails > 0 else 0)
