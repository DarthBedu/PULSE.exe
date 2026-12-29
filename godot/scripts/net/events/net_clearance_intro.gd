extends Node
class_name NetClearanceIntro

## One-time event introducing Firewall Clearance and side-quest markers.
## Instantiated only while Global.p2["ch2_clearance_intro_seen"] is false.

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	if not is_instance_valid(self):
		return
	if DialogueManager.is_playing():
		return
	if StoryManager.get_chapter() == 2 and StoryManager.get_active_subchapter(2) == 3:
		return
	Global.p2["ch2_clearance_intro_seen"] = true
	SaveManager.save_game()
	DialogueManager.play_lines("ch2_clearance_intro", [
		{"who": "IRIS", "face": "neutral", "text": "By the way, before the Guild Handler signs anyone past the Quarantine Gate, they expect you to earn your keep on the street."},
		{
			"who": "IRIS",
			"face": "neutral",
			"text": "Folks around the plaza have errands piling up—and there's always more down the B1 stairwell or up on the 2F balcony.",
			"system_note": "TIP: Look for gold [!] markers to earn Clearance Points. Open QUESTS anytime to track objectives."
		}
	], func():
		if is_instance_valid(self):
			queue_free()
	)
