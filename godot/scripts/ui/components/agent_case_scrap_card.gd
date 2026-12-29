extends PanelContainer
class_name AgentCaseScrapCard

@onready var _title_lbl: Label = %TitleLbl
@onready var _body_lbl: Label = %BodyLbl


func setup(scrap_id: String, info: Dictionary) -> void:
	if _title_lbl:
		if not info.is_empty():
			_title_lbl.text = "[CH.%d] %s" % [int(info.get("ch", 1)), str(info.get("title", scrap_id))]
		else:
			_title_lbl.text = "SCRAP %s // RECOVERED" % scrap_id.to_upper()
	if _body_lbl:
		_body_lbl.text = str(info.get("text", "Recovered encrypted memory fragment."))
