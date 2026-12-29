extends PanelContainer
class_name ModalSectorCard

## Reusable expandable sector banner card for SectorNavOverlay.

signal toggled(sector_id: String)

@onready var _banner_btn: Button = %BannerBtn
@onready var _sil_frame: PanelContainer = %SilFrame
@onready var _sil_tex: TextureRect = %SilTex
@onready var _name_lbl: Label = %NameLabel
@onready var _rank_lbl: Label = %RankLabel
@onready var _chev_lbl: Label = %ChevronLabel
@onready var _details_margin: MarginContainer = %DetailsMargin
@onready var _enemy_lbl: Label = %EnemyLabel
@onready var _jack_btn: Button = %JackBtn

var _sector_id: String = ""


func _ready() -> void:
	if _banner_btn:
		_banner_btn.pressed.connect(func(): toggled.emit(_sector_id))


func setup(
	sec: Dictionary,
	is_open: bool,
	sil_tex: Texture2D,
	best_rank: Variant,
	is_locked: bool,
	fc_claimed: bool,
	fc_info: Dictionary,
	s_bounty_claimed: bool,
	weakness_badge: String
) -> void:
	_sector_id = str(sec.get("id", ""))
	var accent: Color = sec.get("color", Color(0.15, 0.9, 0.8))
	var best_str := str(best_rank)
	var is_cleared := (best_str != "--" and best_str != "")

	var card_base := ThemeKit.unwrap(get_theme_stylebox("panel"))
	if card_base is StyleBoxFlat:
		var sb := card_base.duplicate() as StyleBoxFlat
		sb.bg_color = Color(0.07, 0.10, 0.17, 0.98) if is_open else Color(0.05, 0.07, 0.13, 0.96)
		sb.border_color = accent if is_open else Color(accent.r, accent.g, accent.b, 0.65)
		add_theme_stylebox_override("panel", sb)

	if _sil_frame:
		var sf_base := ThemeKit.unwrap(_sil_frame.get_theme_stylebox("panel"))
		if sf_base is StyleBoxFlat:
			var sfsb := sf_base.duplicate() as StyleBoxFlat
			sfsb.bg_color = accent.lerp(Color(0.02, 0.04, 0.08), 0.72 if is_cleared else 0.78)
			sfsb.border_color = Color(accent.r, accent.g, accent.b, 0.85)
			_sil_frame.add_theme_stylebox_override("panel", sfsb)

	if _sil_tex:
		_sil_tex.texture = sil_tex
		if is_cleared:
			_sil_tex.modulate = Color.WHITE
		else:
			_sil_tex.modulate = Color(0.18, 0.24, 0.34, 0.96) if is_open else Color(0.04, 0.06, 0.11, 0.96)

	var req_ch := int(sec.get("req_chapter", 1))
	if _name_lbl:
		_name_lbl.text = ("⊘ " + str(sec.get("name", ""))) if is_locked else str(sec.get("name", ""))
		_name_lbl.add_theme_color_override("font_color", Color(0.55, 0.60, 0.68) if is_locked else accent)

	if _rank_lbl:
		if is_locked:
			_rank_lbl.text = "LOCKED  •  CLEAR SECTOR %d FIRST" % (req_ch - 1)
		elif not fc_claimed and not fc_info.is_empty():
			_rank_lbl.text = "◆ %s  •  RANK %s" % [str(fc_info.get("label", "")), best_str]
		else:
			_rank_lbl.text = "%s  •  RANK %s" % [str(sec.get("subtitle", "")), best_str]
		_rank_lbl.add_theme_color_override(
			"font_color",
			Color(0.55, 0.60, 0.68) if is_locked else (Color(1.0, 0.88, 0.32) if best_str == "S" else Color(0.70, 0.78, 0.88))
		)

	if _chev_lbl:
		_chev_lbl.text = "▴" if is_open else "▾"
		_chev_lbl.add_theme_color_override("font_color", accent)

	if _details_margin:
		_details_margin.visible = is_open

	if is_open:
		if _enemy_lbl:
			var enemies_str := str(sec.get("enemies", ""))
			_enemy_lbl.text = ("HOSTILES: %s\nWEAKNESS: %s" % [enemies_str, weakness_badge]) if weakness_badge != "" else ("HOSTILES: %s" % enemies_str)
			if not fc_info.is_empty():
				if not fc_claimed:
					_enemy_lbl.text += "\n★ FIRST CLEAR: %s" % str(fc_info.get("label", ""))
				else:
					_enemy_lbl.text += "\n✓ FIRST-CLEAR BOUNTY CLAIMED"
				if not s_bounty_claimed:
					_enemy_lbl.text += "\n◆ S-RANK MASTERY: +%d Tk" % Global.SECTOR_S_RANK_BOUNTY_TOKENS

		if _jack_btn:
			for st in ["normal", "hover", "pressed"]:
				var j_base := ThemeKit.unwrap(_jack_btn.get_theme_stylebox(st))
				if j_base is StyleBoxFlat:
					var jsb := j_base.duplicate() as StyleBoxFlat
					if st == "normal":
						jsb.border_color = accent
					else:
						jsb.bg_color = accent.lerp(Color.BLACK, 0.5)
					_jack_btn.add_theme_stylebox_override(st, jsb)
