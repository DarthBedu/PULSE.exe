extends Node

## Global TutorialManager autoload — centralizes one-time tutorial flags,
## spotlight/highlight requests, and DialogueManager-backed tutorial sequences.

signal tutorial_started(tutorial_id: String)
signal tutorial_completed(tutorial_id: String)
signal highlight_requested(target_name: String, hint: String)
signal highlight_cleared()

func is_done(flag_id: String) -> bool:
	return StoryManager.has_seen(flag_id)

func mark_done(flag_id: String) -> void:
	StoryManager.mark_seen(flag_id)
	tutorial_completed.emit(flag_id)

func reset(flag_id: String) -> void:
	Global.p2.erase(flag_id)
	SaveManager.save_game()

func run_once(flag_id: String, dialogue_id: String, on_finished: Callable = Callable()) -> bool:
	if is_done(flag_id):
		return false
	tutorial_started.emit(flag_id)
	return DialogueManager.play(dialogue_id, func():
		mark_done(flag_id)
		if on_finished.is_valid():
			on_finished.call()
	)

func highlight(target_name: String, hint: String = "") -> void:
	highlight_requested.emit(target_name, hint)

func clear_highlight() -> void:
	highlight_cleared.emit()
