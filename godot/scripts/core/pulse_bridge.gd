extends Node

## HTTP Client & Bridge Connector for local PULSE daemon (Android PhoneBridge / PC bridge.py / Ollama direct)
signal bridge_status_changed(online: bool)
signal model_detected(model_name: String, is_online: bool)
signal chat_chunk_received(chunk: String)
signal chat_completed(full_text: String)

var bridge_url: String = "http://127.0.0.1:5100"
var ollama_url: String = "http://127.0.0.1:11434"
var is_online: bool = false
var llm_online: bool = false
var active_model_name: String = "LOCAL OFFLINE SIM"
var chat_url: String = "http://127.0.0.1:11434/api/chat"

var _http_chat: HTTPRequest
var _http_api: HTTPRequest
var _last_prompt: String = ""
var _chat_history: Array = []
var _chat_in_flight: bool = false
var daemon_online: bool = false

# Local offline task store
var _local_todos: Array = [
	"Calibrate Tensor Grid 3x6 arena",
	"Defeat the Gatekeeper virus in the PULSE app",
	"Set up your chip loadout in CHIPS"
]

func _ready() -> void:
	_http_chat = HTTPRequest.new()
	_http_chat.name = "ChatRequest"
	_http_chat.timeout = 10.0
	add_child(_http_chat)
	_http_chat.request_completed.connect(_on_chat_response)

	_http_api = HTTPRequest.new()
	_http_api.name = "ApiRequest"
	_http_api.timeout = 5.0
	add_child(_http_api)

	# Start in offline mode by default so startup is instantaneous
	active_model_name = "LOCAL OFFLINE SIM"
	llm_online = false
	is_online = false

func probe_llm() -> void:
	# 1. First probe direct Ollama port 11434
	var req_ollama = HTTPRequest.new()
	req_ollama.timeout = 2.0
	add_child(req_ollama)
	req_ollama.request_completed.connect(func(_result, code, _headers, body):
		if code == 200:
			var json = JSON.new()
			if json.parse(body.get_string_from_utf8()) == OK and json.data.has("models"):
				var models = json.data["models"]
				var chosen_name = ""
				for m in models:
					var m_name = str(m.get("name", ""))
					if "qwen" in m_name.to_lower() or "pulse" in m_name.to_lower():
						chosen_name = m_name
						break
				if chosen_name.is_empty() and not models.is_empty():
					chosen_name = str(models[0].get("name", "qwen2.5:3b"))
				if chosen_name.is_empty():
					chosen_name = "qwen2.5:3b"

				active_model_name = chosen_name
				chat_url = ollama_url + "/api/chat"
				llm_online = true
				is_online = true
				print("[PULSE Bridge] Direct Ollama connected! Model: ", active_model_name)
				model_detected.emit(active_model_name, true)
				bridge_status_changed.emit(true)
				req_ollama.queue_free()
				_probe_daemon_5100(true)
				return

		# 2. If 11434 failed, try 8090/ollama or 5100
		req_ollama.queue_free()
		_probe_secondary_bridges()
	)
	var err = req_ollama.request(ollama_url + "/api/tags")
	if err != OK:
		req_ollama.queue_free()
		_probe_secondary_bridges()

func _probe_secondary_bridges() -> void:
	var req_sec = HTTPRequest.new()
	req_sec.timeout = 2.0
	add_child(req_sec)
	req_sec.request_completed.connect(func(_result, code, _headers, body):
		if code == 200:
			chat_url = "http://127.0.0.1:8090/ollama/api/chat"
			var parsed_model := "qwen2.5:1.5b"
			var j := JSON.new()
			if j.parse(body.get_string_from_utf8()) == OK and j.data is Dictionary and j.data.get("models") is Array and j.data["models"].size() > 0:
				parsed_model = str(j.data["models"][0].get("name", parsed_model))
			active_model_name = parsed_model
			llm_online = true
			is_online = true
			print("[PULSE Bridge] Secondary proxy connected at 8090!")
			model_detected.emit(active_model_name, true)
			bridge_status_changed.emit(true)
			req_sec.queue_free()
			return

		# Fallback to local daemon 5100
		req_sec.queue_free()
		_probe_daemon_5100()
	)
	var err = req_sec.request("http://127.0.0.1:8090/ollama/api/tags")
	if err != OK:
		req_sec.queue_free()
		_probe_daemon_5100()

func _probe_daemon_5100(llm_already_online: bool = false) -> void:
	var req_daemon = HTTPRequest.new()
	req_daemon.timeout = 2.0
	add_child(req_daemon)
	req_daemon.request_completed.connect(func(_result, code, _headers, _body):
		if code == 200:
			daemon_online = true
			print("[PULSE Bridge] Local daemon 5100 online (vault sync active).")
		else:
			daemon_online = false
		if not llm_already_online:
			active_model_name = "LOCAL OFFLINE SIM"
			llm_online = false
			is_online = false
			if not daemon_online:
				print("[PULSE Bridge] All daemons offline. Active mode: LOCAL OFFLINE SIM.")
			model_detected.emit(active_model_name, false)
			bridge_status_changed.emit(false)
		req_daemon.queue_free()
	)
	var err = req_daemon.request(bridge_url + "/status")
	if err != OK:
		req_daemon.queue_free()
		daemon_online = false
		if not llm_already_online:
			active_model_name = "LOCAL OFFLINE SIM"
			llm_online = false
			is_online = false
			model_detected.emit(active_model_name, false)
			bridge_status_changed.emit(false)

func _post_daemon(path: String, body_dict: Dictionary) -> void:
	if not daemon_online or DisplayServer.get_name() == "headless":
		return
	var req := HTTPRequest.new()
	req.timeout = 3.0
	add_child(req)
	req.request_completed.connect(func(_r, _c, _h, _b): req.queue_free())
	var headers := ["Content-Type: application/json"]
	var err := req.request(bridge_url + path, headers, HTTPClient.METHOD_POST, JSON.stringify(body_dict))
	if err != OK:
		req.queue_free()

func sync_todo(action: String, text: String) -> void:
	_post_daemon("/todo", {"action": action, "text": text})

func sync_reminder(text: String, time_str: String) -> void:
	_post_daemon("/remind", {
		"action": "add",
		"text": text,
		"time": time_str,
		"at": int(Time.get_unix_time_from_system() * 1000.0)
	})

func sync_day_log(text: String) -> void:
	_post_daemon("/log", {"text": text})

func sync_note(text: String) -> void:
	_post_daemon("/memory", {"text": text})

func check_health() -> void:
	probe_llm()

func send_chat_message(prompt: String, force_deep: bool = false) -> void:
	_last_prompt = prompt
	if not llm_online:
		# Immediately return local offline simulated dialogue with zero latency
		_on_offline_chat_reply(prompt)
		return

	if _chat_in_flight:
		_http_chat.cancel_request()
		_chat_in_flight = false

	var sys_prompt := "You are %s, a Cyber-PET AI companion for Operator %s. Keep replies concise (1-3 sentences) and optionally prefix with [happy], [smug], [think], [neutral], or [sad]." % [Global.shown_agent_name(), Global.shown_operator_name()]
	var msgs: Array = [{"role": "system", "content": sys_prompt}]
	for h in _chat_history:
		msgs.append(h)
	msgs.append({"role": "user", "content": prompt})

	var payload = {
		"model": active_model_name,
		"messages": msgs,
		"stream": false
	}
	if force_deep:
		payload["options"] = {"temperature": 0.35, "num_predict": 520}

	var json_body = JSON.stringify(payload)
	var headers = ["Content-Type: application/json"]
	_chat_in_flight = true
	var err = _http_chat.request(chat_url, headers, HTTPClient.METHOD_POST, json_body)
	if err != OK:
		_chat_in_flight = false
		_on_offline_chat_reply(prompt)

func _on_chat_response(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_chat_in_flight = false
	if response_code != 200:
		print("[PULSE Bridge] Chat HTTP code: ", response_code, " - Falling back to offline sim.")
		_on_offline_chat_reply(_last_prompt)
		return

	var text = body.get_string_from_utf8()
	var json = JSON.new()
	if json.parse(text) == OK:
		var data = json.data
		var reply = ""
		if data.has("message") and data["message"].has("content"):
			reply = data["message"]["content"]
		elif data.has("response"):
			reply = data["response"]
		else:
			reply = text
		var clean_reply: String = reply.strip_edges()
		_chat_history.append({"role": "user", "content": _last_prompt})
		_chat_history.append({"role": "assistant", "content": clean_reply})
		while _chat_history.size() > 8:
			_chat_history.pop_front()
		chat_completed.emit(clean_reply)
	else:
		chat_completed.emit(text.strip_edges())

func _on_offline_chat_reply(prompt: String) -> void:
	var p = prompt.to_lower()
	var reply = ""

	if p.contains("hello") or p.contains("hi") or p.contains("hey"):
		reply = "[happy] Greetings, %s! Net Core is fully active. All battle systems and local to-dos are ready!" % Global.shown_operator_name()
	elif p.contains("status") or p.contains("health") or p.contains("pet"):
		reply = "[smug] PET Status: 100%% nominal. Level %d, %d/%d HP, %d Tokens. Ready for Tensor Grid combat!" % [Global.level, Global.hp, Global.max_hp, Global.tokens]
	elif p.contains("who are you") or p.contains(Global.shown_agent_name().to_lower()) or p.contains("irene") or p.contains("sera") or p.contains("rook"):
		reply = "[happy] I am %s, your Personal Assistant and Cyber-PET navigator! I help organize your day and fight viruses on the Net." % Global.shown_agent_name()
	elif p.contains("battle") or p.contains("fight") or p.contains("virus"):
		reply = "[think] Tap the TENSOR GRID tab to fight viruses and run Daily Patrols in the 3x6 Tensor Grid!"
	elif p.contains("brief"):
		var pending_count := 0
		for td in Global.todos:
			if not bool(td.get("done", false)):
				pending_count += 1
		reply = "[happy] Morning Operator Briefing: All local systems operational. You have %d tasks pending in your vault. Keep up the great work today!" % pending_count
	elif p.contains("deep"):
		reply = "[think] Deep reasoning active: Tensor Grid parameters verified. Zero frame loss observed in GLES3 compatibility profile."
	else:
		reply = "[neutral] Copy that, %s: \"%s\". (Offline mode — use 'Note:' or 'Add to-do:' to save items to your vault!)" % [Global.shown_operator_name(), prompt]

	chat_completed.emit(reply)

func fetch_todos(callback: Callable) -> void:
	if not daemon_online or DisplayServer.get_name() == "headless":
		callback.call(_local_todos.duplicate())
		return
	var req := HTTPRequest.new()
	req.timeout = 3.0
	add_child(req)
	req.request_completed.connect(func(_res, code, _h, body):
		var todos: Array = []
		if code == 200:
			var json := JSON.new()
			if json.parse(body.get_string_from_utf8()) == OK and json.data is Dictionary:
				var d: Dictionary = json.data as Dictionary
				if d.has("data") and d["data"] is Dictionary and (d["data"] as Dictionary).has("open"):
					todos = (d["data"] as Dictionary)["open"]
				elif d.has("open"):
					todos = d["open"]
		if todos.is_empty():
			todos = _local_todos.duplicate()
		callback.call(todos)
		req.queue_free()
	)
	var err: int = req.request(bridge_url + "/todo")
	if err != OK:
		req.queue_free()
		callback.call(_local_todos.duplicate())

func mark_todo_done(item_text: String, callback: Callable) -> void:
	if not daemon_online or DisplayServer.get_name() == "headless":
		if _local_todos.has(item_text):
			_local_todos.erase(item_text)
		Global.award_tokens(10, "To-do completed: " + item_text)
		callback.call(true)
		return
	var req := HTTPRequest.new()
	req.timeout = 3.0
	add_child(req)
	var payload: String = JSON.stringify({"action": "done", "text": item_text})
	var headers: Array[String] = ["Content-Type: application/json"]
	req.request_completed.connect(func(_res, code, _h, _b):
		var success: bool = (code == 200)
		if not success:
			if _local_todos.has(item_text):
				_local_todos.erase(item_text)
			success = true
		if success:
			Global.award_tokens(10, "To-do completed: " + item_text)
		callback.call(success)
		req.queue_free()
	)
	var err: int = req.request(bridge_url + "/todo", headers, HTTPClient.METHOD_POST, payload)
	if err != OK:
		req.queue_free()
		if _local_todos.has(item_text):
			_local_todos.erase(item_text)
		Global.award_tokens(10, "To-do completed: " + item_text)
		callback.call(true)
