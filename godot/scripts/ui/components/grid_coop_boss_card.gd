extends PanelContainer
class_name GridCoopBossCard

@onready var _name_lbl: Label = %NameLbl
@onready var _tag_lbl: Label = %TagLbl


func setup(boss_name: String, tag: String, note: String) -> void:
	_name_lbl.text = boss_name
	_tag_lbl.text = "%s\n%s" % [tag, note]
