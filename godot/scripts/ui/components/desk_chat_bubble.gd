extends PanelContainer
class_name DeskChatBubble

## Chat message bubble for TalkTab.

@onready var _sender_lbl: Label = %SenderLabel
@onready var _text_lbl: Label = %TextLabel

func setup(sender: String, body_text: String, bg_color: Color, name_color: Color) -> void:
	var sender_lbl: Label = _sender_lbl if _sender_lbl != null else get_node_or_null("%SenderLabel") as Label
	var text_lbl: Label = _text_lbl if _text_lbl != null else get_node_or_null("%TextLabel") as Label
	if sender_lbl:
		sender_lbl.text = sender
		sender_lbl.modulate = name_color
	if text_lbl:
		text_lbl.text = body_text

	var base := ThemeKit.unwrap(get_theme_stylebox("panel"))
	var sb: StyleBoxFlat = (base.duplicate() as StyleBoxFlat) if base is StyleBoxFlat else StyleBoxFlat.new()
	sb.bg_color = bg_color
	add_theme_stylebox_override("panel", sb)
