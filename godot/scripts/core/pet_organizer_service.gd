extends RefCounted
class_name PetOrganizerService

## Daily quests, to-dos, reminders, day logs, notes, and Cyber-PET fuel engine
## extracted from Global to keep Global focused on core state.

const DAILY_QUEST_POOL: Array[Dictionary] = [
	{"id": "dq_battle_1", "kind": "battle_win", "text": "Clear 1 Cyber-Battle", "target": 1, "weight": 34},
	{"id": "dq_battle_2", "kind": "battle_win", "text": "Clear 2 Cyber-Battles", "target": 2, "weight": 40},
	{"id": "dq_chat_1", "kind": "ai_chat", "text": "Chat with your Agent in TALK", "target": 1, "weight": 26},
	{"id": "dq_snack_1", "kind": "pet_snack", "text": "Feed your Agent a Desk Snack", "target": 1, "weight": 26},
	{"id": "dq_prompt_5", "kind": "prompt_cast", "text": "Cast 5 Prompts in battle", "target": 5, "weight": 34},
]

static func consume_daily_reward_slot(g: Node, kind: String) -> bool:
	var day: String = g.today_key()
	if str(g.p2.get("reward_cap_day", "")) != day:
		g.p2["reward_cap_day"] = day
		g.p2["reward_cap_counts"] = {}
	var counts: Dictionary = g.p2.get("reward_cap_counts", {})
	var cap: int = 3 if kind == "note" else 4
	var used: int = int(counts.get(kind, 0))
	if used >= cap:
		return false
	counts[kind] = used + 1
	g.p2["reward_cap_counts"] = counts
	return true

static func ensure_daily_quests(g: Node) -> void:
	var day: String = g.today_key()
	var prev_sync_day: String = str(g.p2.get("last_synapse_day", ""))
	if prev_sync_day != day:
		if prev_sync_day != "" and float(g.sync_rate) > 65.0:
			g.sync_rate = 65.0
			g.pet_sync_changed.emit(g.sync_rate)
		g.p2["last_synapse_day"] = day
	var has_quests: bool = (not g.todos.is_empty() and g.todos[0] is Dictionary and g.todos[0].has("kind"))
	if str(g.p2.get("daily_quest_day", "")) == day and has_quests:
		return
	var pool: Array[Dictionary] = DAILY_QUEST_POOL.duplicate(true)
	pool.shuffle()
	var picked: Array = []
	for i in range(mini(3, pool.size())):
		var q: Dictionary = pool[i]
		picked.append({
			"id": q["id"],
			"kind": q["kind"],
			"text": q["text"],
			"progress": 0,
			"target": int(q["target"]),
			"weight": int(q["weight"]),
			"done": false,
			"rewarded": false,
			"created_at": Time.get_unix_time_from_system()
		})
	# Preserve any incomplete personal to-dos across daily mission resets.
	var personal: Array = []
	for existing in g.todos:
		if existing is Dictionary and not (existing as Dictionary).has("kind") and not bool((existing as Dictionary).get("done", false)):
			personal.append(existing)
	g.todos = picked + personal
	g.p2["daily_quest_day"] = day
	g.todo_list_updated.emit()
	recalculate_fuel(g)
	SaveManager.save_game()

static func record_quest_progress(g: Node, kind: String, amount: int = 1) -> void:
	if amount <= 0:
		return
	ensure_daily_quests(g)
	var norm_kind: String = "pet_snack" if kind == "snack" else kind
	var changed: bool = false
	for t in g.todos:
		if not (t is Dictionary) or bool(t.get("done", false)) or str(t.get("kind", "")) != norm_kind:
			continue
		var tgt: int = maxi(1, int(t.get("target", 1)))
		var cur: int = mini(tgt, int(t.get("progress", 0)) + amount)
		t["progress"] = cur
		changed = true
		if cur >= tgt:
			t["done"] = true
			if not bool(t.get("rewarded", false)):
				t["rewarded"] = true
				g.boost_sync(12.0)
				g.add_exp(65)
				g.award_tokens(25, "Daily Quest")
				g.add_compute_charge(1)
				g.totals["todos_done"] = int(g.totals.get("todos_done", 0)) + 1
	if changed:
		recalculate_fuel(g)
		g.todo_list_updated.emit()
		SaveManager.save_game()

static func add_todo(g: Node, text: String, weight: int = 34) -> void:
	var item = {
		"id": str(Time.get_unix_time_from_system()) + "_" + str(randi() % 1000),
		"text": text,
		"weight": clampi(weight, 10, 100),
		"done": false,
		"rewarded": false,
		"created_at": Time.get_unix_time_from_system()
	}
	g.todos.append(item)
	recalculate_fuel(g)
	g.todo_list_updated.emit()
	SaveManager.save_game()

static func toggle_todo(g: Node, id_or_idx) -> void:
	if id_or_idx is int:
		var idx := int(id_or_idx)
		if idx >= 0 and idx < g.todos.size():
			id_or_idx = str(g.todos[idx].get("id", ""))
		else:
			return
	var id := str(id_or_idx)
	for t in g.todos:
		if t.get("id") == id:
			t["done"] = not bool(t.get("done", false))
			if t["done"] and not bool(t.get("rewarded", false)):
				t["rewarded"] = true
				if t.has("kind"):
					g.boost_sync(12.0)
					g.add_exp(65)
					g.award_tokens(25, "Daily Quest")
				elif consume_daily_reward_slot(g, "todo"):
					g.boost_sync(8.0)
					g.add_exp(25)
					g.award_tokens(15, "Task Complete")
				g.add_compute_charge(1)
				g.totals["todos_done"] = int(g.totals.get("todos_done", 0)) + 1
			recalculate_fuel(g)
			g.todo_list_updated.emit()
			SaveManager.save_game()
			return

static func add_reminder(g: Node, title: String, due_ts = 0) -> void:
	g.reminders.append({
		"id": str(Time.get_unix_time_from_system()) + "_" + str(randi() % 1000),
		"title": title,
		"due_ts": due_ts,
		"fired": false
	})
	g.boost_sync(0.5)
	if consume_daily_reward_slot(g, "reminder"):
		g.add_exp(5)
		g.award_tokens(5, "Reminder Logged")
	SaveManager.save_game()

static func add_day_log(g: Node, mood_or_summary: String, summary: String = "") -> void:
	var mood := mood_or_summary if summary != "" else "neutral"
	var body := summary if summary != "" else mood_or_summary
	var entry = {
		"ts": Time.get_unix_time_from_system(),
		"mood": mood,
		"summary": body
	}
	g.day_logs.append(entry)
	if g.day_logs.size() > 60:
		g.day_logs.pop_front()
	g.boost_sync(1.0)
	if consume_daily_reward_slot(g, "day_log"):
		g.add_exp(5)
		g.award_tokens(5, "Day Log")
	SaveManager.save_game()

static func add_note(g: Node, title_or_body: String, body: String = "") -> void:
	var title := title_or_body if body != "" else "Note"
	var text := body if body != "" else title_or_body
	g.notes.append({
		"ts": Time.get_unix_time_from_system(),
		"title": title,
		"body": text
	})
	if consume_daily_reward_slot(g, "note"):
		g.add_exp(4)
	SaveManager.save_game()

static func recalculate_fuel(g: Node) -> void:
	if g.todos.is_empty():
		g.p2["day_bar_scan"] = 0.0
		g.fuel_changed.emit(0.0)
		return
	var total_weight: float = 0.0
	var done_weight: float = 0.0
	for t in g.todos:
		var w := float(t.get("weight", 25))
		total_weight += w
		if bool(t.get("done", false)):
			done_weight += w
	var val: float = clampf((done_weight / maxf(1.0, total_weight)) * 100.0, 0.0, 100.0)
	g.p2["day_bar_scan"] = val
	g.fuel_changed.emit(val)
