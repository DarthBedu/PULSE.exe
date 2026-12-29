extends Node

## Over-The-Air (OTA) .pck hot-patch loader and boot-time updater.
## Registered as the first autoload so downloaded patches override base APK scripts/assets on boot,
## and boot-time update checks run with a loading screen to prevent black screens.

signal update_check_finished(has_update: bool)

const BASE_APK_BUILD: int = 70
const BASE_APK_VERSION: String = "1.69"
const DEFAULT_APK_URL: String = "https://drive.google.com/file/d/1aSlWZdoNxwv0KtyI-aKgDDJMrhmfAl5d/view?usp=drivesdk"
const PATCH_PCK_PATH: String = "user://pulse_patch.pck"
const PATCH_TMP_PATH: String = "user://pulse_patch.tmp"
const PATCH_META_PATH: String = "user://patch_meta.json"

var patch_active: bool = false
var installed_build: int = BASE_APK_BUILD
var installed_version: String = BASE_APK_VERSION
var installed_notes: String = ""

# Boot updater state
var _manifest_http: HTTPRequest = null
var _pck_http: HTTPRequest = null
var _loading_overlay: LoadingOverlay = null
var _pending_pck_url: String = ""
var _pending_ver_name: String = ""
var _pending_build_code: int = 0
var _pending_notes: String = ""
var _pending_size_bytes: int = 0
var _is_updating: bool = false

func _init() -> void:
	if OS.has_feature("editor"):
		return
	if "--review-playtest" in OS.get_cmdline_args() or "--review-playtest" in OS.get_cmdline_user_args():
		return
	_load_saved_patch_if_valid()

func _ready() -> void:
	if OS.has_feature("editor"):
		return
	if "--review-playtest" in OS.get_cmdline_args() or "--review-playtest" in OS.get_cmdline_user_args():
		return
	_setup_http_clients()
	# Check for update on every start
	call_deferred("check_and_apply_boot_update")

func _load_saved_patch_if_valid() -> void:
	if not FileAccess.file_exists(PATCH_PCK_PATH):
		return

	var meta_build: int = BASE_APK_BUILD
	var meta_ver: String = BASE_APK_VERSION
	var meta_notes: String = ""
	if FileAccess.file_exists(PATCH_META_PATH):
		var mf := FileAccess.open(PATCH_META_PATH, FileAccess.READ)
		if mf:
			var parsed = JSON.parse_string(mf.get_as_text())
			mf.close()
			if parsed is Dictionary:
				meta_build = int(parsed.get("build", BASE_APK_BUILD))
				meta_ver = str(parsed.get("version", BASE_APK_VERSION))
				meta_notes = str(parsed.get("notes", ""))

	if meta_build < BASE_APK_BUILD:
		clear_patch()
		return

	if not verify_pck_file(PATCH_PCK_PATH):
		clear_patch()
		return

	var ok := ProjectSettings.load_resource_pack(PATCH_PCK_PATH, true)
	if ok:
		patch_active = true
		installed_build = maxi(BASE_APK_BUILD, meta_build)
		installed_version = meta_ver
		installed_notes = meta_notes
		print("[PatchLoader] Loaded OTA patch v%s (Build %d)" % [installed_version, installed_build])

func get_installed_build() -> int:
	return maxi(BASE_APK_BUILD, installed_build)

func get_installed_version() -> String:
	return installed_version if patch_active else BASE_APK_VERSION

func is_patch_active() -> bool:
	return patch_active

func verify_pck_file(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var length := f.get_length()
	if length < 64:
		f.close()
		return false
	var hdr := f.get_buffer(4)
	f.close()
	return hdr.size() == 4 and hdr[0] == 0x47 and hdr[1] == 0x44 and hdr[2] == 0x50 and hdr[3] == 0x43

func commit_downloaded_patch(tmp_path: String, version_name: String, build_code: int, notes: String) -> bool:
	if not verify_pck_file(tmp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))
		return false

	var abs_pck := ProjectSettings.globalize_path(PATCH_PCK_PATH)
	var abs_tmp := ProjectSettings.globalize_path(tmp_path)
	if FileAccess.file_exists(PATCH_PCK_PATH):
		DirAccess.remove_absolute(abs_pck)
	var ren_err := DirAccess.rename_absolute(abs_tmp, abs_pck)
	if ren_err != OK:
		return false

	var mf := FileAccess.open(PATCH_META_PATH, FileAccess.WRITE)
	if mf:
		mf.store_string(JSON.stringify({
			"version": version_name,
			"build": build_code,
			"notes": notes
		}))
		mf.close()

	var ok := ProjectSettings.load_resource_pack(PATCH_PCK_PATH, true)
	if not ok:
		return false

	patch_active = true
	installed_build = maxi(BASE_APK_BUILD, build_code)
	installed_version = version_name
	installed_notes = notes
	return true

func clear_patch() -> void:
	for p in [PATCH_PCK_PATH, PATCH_TMP_PATH, PATCH_META_PATH]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	patch_active = false
	installed_build = BASE_APK_BUILD
	installed_version = BASE_APK_VERSION
	installed_notes = ""

# --- Boot-time Updater with Loading Screen ---

func _setup_http_clients() -> void:
	if _manifest_http == null:
		_manifest_http = HTTPRequest.new()
		_manifest_http.name = "BootManifestHttpRequest"
		_manifest_http.use_threads = true
		_manifest_http.max_redirects = 8
		_manifest_http.timeout = 3.0
		add_child(_manifest_http)
		_manifest_http.request_completed.connect(_on_manifest_completed)

	if _pck_http == null:
		_pck_http = HTTPRequest.new()
		_pck_http.name = "BootPckHttpRequest"
		_pck_http.use_threads = true
		_pck_http.max_redirects = 8
		_pck_http.timeout = 180.0
		add_child(_pck_http)
		_pck_http.request_completed.connect(_on_pck_download_completed)

func _process(_delta: float) -> void:
	if not _is_updating or _pck_http == null or _loading_overlay == null:
		return
	var dl: int = _pck_http.get_downloaded_bytes()
	var tot: int = _pck_http.get_body_size()
	if tot <= 0:
		tot = _pending_size_bytes
	if tot > 0:
		var pct: float = clampf(float(dl) / float(tot), 0.0, 1.0)
		_loading_overlay.set_progress(pct)
		_loading_overlay.set_status("Downloading update v%s... %d%% (%.1f / %.1f MB)" % [
			_pending_ver_name, int(pct * 100.0), float(dl) / 1048576.0, float(tot) / 1048576.0
		])
	elif dl > 0:
		_loading_overlay.set_status("Downloading update v%s... %.1f MB" % [_pending_ver_name, float(dl) / 1048576.0])

func check_and_apply_boot_update() -> void:
	if DisplayServer.get_name() == "headless" or "--review-playtest" in OS.get_cmdline_args() or "--review-playtest" in OS.get_cmdline_user_args() or Engine.has_meta("skip_ota"):
		_finish_boot_loading(false)
		return
	var manifest_url: String = Global.get_ota_manifest_url()
	_manifest_http.download_file = ""
	var err := _manifest_http.request(manifest_url)
	if err != OK:
		print("[PatchLoader] Failed to initiate manifest request: %d" % err)
		_finish_boot_loading(false)

func _on_manifest_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		print("[PatchLoader] Manifest check skipped (result %d / HTTP %d)" % [result, response_code])
		_finish_boot_loading(false)
		return

	var json = JSON.new()
	var parse_err = json.parse(body.get_string_from_utf8())
	if parse_err != OK or not (json.data is Dictionary):
		print("[PatchLoader] Invalid manifest JSON")
		_finish_boot_loading(false)
		return

	var manifest: Dictionary = json.data
	var remote_code: int = int(manifest.get("build", manifest.get("versionCode", 0)))
	var remote_name: String = str(manifest.get("version", manifest.get("versionName", "1.0")))
	var notes: String = str(manifest.get("notes", "")).strip_edges()
	var pck_url: String = str(manifest.get("pck_url", ""))
	var size_bytes: int = int(manifest.get("size", 0))
	var min_apk_build: int = int(manifest.get("min_apk_build", 1))
	var apk_url: String = str(manifest.get("apk_url", DEFAULT_APK_URL))

	_pending_pck_url = pck_url
	_pending_ver_name = remote_name
	_pending_build_code = remote_code
	_pending_notes = notes
	_pending_size_bytes = size_bytes

	if remote_code > get_installed_build() and _pending_pck_url != "":
		if BASE_APK_BUILD < min_apk_build:
			print("[PatchLoader] OTA v%s requires APK build >= %d (installed APK build %d); prompting APK download." % [remote_name, min_apk_build, BASE_APK_BUILD])
			_finish_boot_loading(false)
			_show_apk_update_prompt(remote_name, notes, apk_url)
			return
		print("[PatchLoader] New update found: v%s (Build %d) vs installed %d" % [remote_name, remote_code, get_installed_build()])
		_start_ota_download()
	else:
		print("[PatchLoader] System up to date (v%s • Build %d)" % [get_installed_version(), get_installed_build()])
		_finish_boot_loading(false)

func _start_ota_download() -> void:
	_is_updating = true
	if _loading_overlay == null:
		_loading_overlay = LoadingOverlay.show_screen(self, "UPDATING PULSE SYSTEM")
	if _loading_overlay:
		_loading_overlay.set_title("UPDATING PULSE SYSTEM")
		_loading_overlay.set_status("Starting download for patch v%s..." % _pending_ver_name)
		_loading_overlay.set_progress(0.0)

	_pck_http.download_file = PATCH_TMP_PATH
	var err := _pck_http.request(_pending_pck_url)
	if err != OK:
		print("[PatchLoader] Failed to start patch download (%d)" % err)
		_is_updating = false
		_finish_boot_loading(false)

func _on_pck_download_completed(result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_is_updating = false
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		print("[PatchLoader] Download failed (%d / HTTP %d)" % [result, response_code])
		if FileAccess.file_exists(PATCH_TMP_PATH):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(PATCH_TMP_PATH))
		_finish_boot_loading(false)
		return

	if _loading_overlay:
		_loading_overlay.set_status("Verifying and applying patch v%s..." % _pending_ver_name)
		_loading_overlay.set_progress(1.0)

	var ok := commit_downloaded_patch(PATCH_TMP_PATH, _pending_ver_name, _pending_build_code, _pending_notes)
	if not ok:
		print("[PatchLoader] Downloaded file was not a valid PULSE patch")
		_finish_boot_loading(false)
		return

	print("[PatchLoader] Update v%s (Build %d) applied! Restarting scene..." % [_pending_ver_name, _pending_build_code])
	if _loading_overlay:
		_loading_overlay.set_status("Update v%s applied! Rebooting shell..." % _pending_ver_name)

	await get_tree().create_timer(0.4).timeout
	_restart_main_scene()

func _restart_main_scene() -> void:
	if SaveManager and SaveManager.has_method("flush_save"):
		SaveManager.flush_save()
	get_tree().paused = false
	Engine.time_scale = 1.0
	var fresh_scene := ResourceLoader.load("res://scenes/main/main.tscn", "PackedScene", ResourceLoader.CACHE_MODE_REPLACE_DEEP) as PackedScene
	if fresh_scene == null:
		push_warning("[PatchLoader] Failed to reload main.tscn after OTA; clearing patch.")
		clear_patch()
		if _loading_overlay:
			_loading_overlay.close()
			_loading_overlay = null
		return
	get_tree().change_scene_to_packed(fresh_scene)
	# Dismiss loading screen after new scene paints
	await get_tree().create_timer(0.3).timeout
	if _loading_overlay:
		_loading_overlay.close()
		_loading_overlay = null

func _finish_boot_loading(has_update: bool) -> void:
	update_check_finished.emit(has_update)
	# Gracefully fade out loading screen
	if _loading_overlay:
		_loading_overlay.close()
		_loading_overlay = null

func _show_apk_update_prompt(ver_name: String, notes: String, apk_url: String) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 120
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.01, 0.02, 0.06, 0.82)
	layer.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(360, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.09, 0.18, 0.98)
	sb.border_color = Color(0.25, 0.9, 1.0, 0.95)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(16)
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)

	var title := Label.new()
	title.text = "▼ NEW APK UPDATE (v%s)" % ver_name
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(0.25, 0.92, 1.0))
	vb.add_child(title)

	var body := Label.new()
	body.text = "A new PULSE APK is required for this update.\n\n%s" % (notes if notes != "" else "Tap below to download the latest APK.")
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 14)
	vb.add_child(body)

	var dl_btn := Button.new()
	dl_btn.text = "▼ DOWNLOAD NEW APK"
	dl_btn.custom_minimum_size = Vector2(0, 52)
	dl_btn.pressed.connect(func():
		OS.shell_open(apk_url if apk_url != "" else DEFAULT_APK_URL)
	)
	vb.add_child(dl_btn)

	var later_btn := Button.new()
	later_btn.text = "LATER"
	later_btn.custom_minimum_size = Vector2(0, 44)
	later_btn.pressed.connect(func(): layer.queue_free())
	vb.add_child(later_btn)

	get_tree().root.add_child(layer)
