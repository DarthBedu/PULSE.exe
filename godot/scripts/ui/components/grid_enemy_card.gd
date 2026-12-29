extends PanelContainer
class_name GridEnemyCard

signal toggled(virus_id: String)

@onready var _banner_btn: Button = %BannerBtn
@onready var _icon_box: PanelContainer = %IconBox
@onready var _icon_rect: TextureRect = %IconRect
@onready var _name_lbl: Label = %NameLbl
@onready var _prog_lbl: Label = %ProgLbl
@onready var _chev_lbl: Label = %ChevLbl
@onready var _details_margin: MarginContainer = %DetailsMargin
@onready var _stats_lbl: Label = %StatsLbl
@onready var _stage_frame: PanelContainer = %StageFrame
@onready var _demo_stage: Control = %DemoStage

var _virus_id: String = ""


func _ready() -> void:
	_banner_btn.pressed.connect(func(): toggled.emit(_virus_id))


func setup(vid: String, v: Dictionary, intel: Dictionary, tex: Texture2D, skill_summary: String, is_open: bool) -> Control:
	_virus_id = vid
	var is_boss: bool = bool(v.get("boss", false))
	var seen: bool = bool(intel.get("seen", false))
	var defeated: bool = bool(intel.get("defeated", false))
	var hit_ok: bool = bool(intel.get("hit", false)) or defeated
	var dmg_ok: bool = bool(intel.get("damaged_by", false)) or defeated
	var skl_ok: bool = bool(intel.get("skill_seen", false)) or defeated

	var accent: Color = Color(1.0, 0.42, 0.55) if is_boss else Color(0.22, 0.85, 1.0)
	if defeated:
		accent = Color(1.0, 0.85, 0.28) if is_boss else Color(0.32, 1.0, 0.65)

	var card_base := ThemeKit.unwrap(get_theme_stylebox("panel"))
	var sb: StyleBoxFlat = card_base.duplicate() if card_base is StyleBoxFlat else StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.09, 0.16, 0.98) if is_open else Color(0.04, 0.06, 0.12, 0.96)
	sb.border_color = accent if (seen or defeated) else Color(0.28, 0.34, 0.44, 0.7)
	add_theme_stylebox_override("panel", sb)

	var icon_base := ThemeKit.unwrap(_icon_box.get_theme_stylebox("panel"))
	var isb: StyleBoxFlat = icon_base.duplicate() if icon_base is StyleBoxFlat else StyleBoxFlat.new()
	isb.border_color = accent if defeated else Color(0.35, 0.45, 0.58, 0.7)
	_icon_box.add_theme_stylebox_override("panel", isb)

	_icon_rect.texture = tex
	_icon_rect.modulate = v.get("tint", Color.WHITE) if defeated else Color(0.22, 0.30, 0.44, 0.95)

	var habitat: String = EnemyManager.get_habitat_hint(vid) if EnemyManager.has_method("get_habitat_hint") else ""
	var display_name := str(v.get("name", vid)).to_upper() if (seen or defeated) else "???  [UNIDENTIFIED]"
	if is_boss:
		display_name = "★ " + display_name
	_name_lbl.text = display_name
	_name_lbl.add_theme_color_override("font_color", accent if (seen or defeated) else Color(0.55, 0.62, 0.72))

	_prog_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if defeated:
		_prog_lbl.text = "★ 100%% ANALYZED  •  DEFEATED ×%d" % maxi(1, int(intel.get("defeats", 1)))
		_prog_lbl.add_theme_color_override("font_color", Color(0.42, 1.0, 0.68))
	elif not seen:
		_prog_lbl.text = "SEEN IN: %s" % habitat if habitat != "" else "SCAN: ?HP  ?DMG  ?SKILL"
		_prog_lbl.add_theme_color_override("font_color", Color(0.62, 0.76, 0.92))
	else:
		var pips: Array[String] = [
			"✓HP" if hit_ok else "?HP",
			"✓DMG" if dmg_ok else "?DMG",
			"✓SKILL" if skl_ok else "?SKILL"
		]
		var scan_str := "SCAN: " + "  ".join(pips)
		_prog_lbl.text = ("%s  •  %s" % [scan_str, habitat]) if habitat != "" else scan_str
		_prog_lbl.add_theme_color_override("font_color", Color(0.68, 0.78, 0.88))

	_chev_lbl.text = "▴" if is_open else "▾"
	_chev_lbl.add_theme_color_override("font_color", accent)

	_details_margin.visible = is_open
	if not is_open:
		return null

	var hp_txt := "%d HP  •  %s" % [int(v.get("hp", 40)), "◇ ARMORED" if bool(v.get("armor", false)) else "NO ARMOR"] if hit_ok else "???  (Land a hit in battle to scan HP & Armor)"
	var el_s := str(v.get("element", "")).to_upper()
	var wk_s := str(v.get("weak", "")).to_upper()
	var rs_s := str(v.get("resist", "")).to_upper()
	var aff_txt := ("ATK: %s  |  WEAK: %s  |  RESIST: %s" % [el_s if el_s != "" else "NONE", wk_s if wk_s != "" else "NONE", rs_s if rs_s != "" else "NONE"]) if hit_ok else "???  (Hit enemy to scan affinities)"
	var dmg_txt := "%d DMG per hit  (Interval %.1fs)" % [int(v.get("dmg", 10)), float(v.get("fire", 2.4))] if dmg_ok else "???  (Take a hit from this enemy to log damage)"
	var skl_txt := skill_summary if skl_ok else "???  (Witness its attack/skill or defeat it to unlock)"
	var hab_line := ("HABITAT:  %s\n" % habitat) if habitat != "" else ""
	_stats_lbl.text = "%sHP / ARMOR:  %s\nAFFINITY:  %s\nATTACK DMG:  %s\nSKILLS:  %s" % [hab_line, hp_txt, aff_txt, dmg_txt, skl_txt]

	var stage_base := ThemeKit.unwrap(_stage_frame.get_theme_stylebox("panel"))
	var sfsb: StyleBoxFlat = stage_base.duplicate() if stage_base is StyleBoxFlat else StyleBoxFlat.new()
	sfsb.border_color = Color(accent.r, accent.g, accent.b, 0.75)
	_stage_frame.add_theme_stylebox_override("panel", sfsb)
	return _demo_stage
