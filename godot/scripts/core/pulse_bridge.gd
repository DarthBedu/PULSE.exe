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

# Local offline task store
var _local_todos: Array = [
	"Calibrate Tensor Grid 3x6 arena",
	"Defeat Boss LACUNA at 50% HP",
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
			active_model_name = "pulse-web (qwen)"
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

func _probe_daemon_5100() -> void:
	var req_daemon = HTTPRequest.new()
	req_daemon.timeout = 2.0
	add_child(req_daemon)
	req_daemon.request_completed.connect(func(_result, code, _headers, _body):
		if code == 200:
			chat_url = bridge_url + "/ollama/api/chat"
			active_model_name = "pulse-bridge:5100"
			llm_online = true
			is_online = true
			print("[PULSE Bridge] Bridge daemon 5100 online!")
			model_detected.emit(active_model_name, true)
			bridge_status_changed.emit(true)
		else:
			# Fully offline - seamless local simulation
			active_model_name = "LOCAL OFFLINE SIM"
			llm_online = false
			is_online = false
			print("[PULSE Bridge] All daemons offline. Active mode: LOCAL OFFLINE SIM.")
			model_detected.emit(active_model_name, false)
			bridge_status_changed.emit(false)
		req_daemon.queue_free()
	)
	var err = req_daemon.request(bridge_url + "/bridge/personas")
	if err != OK:
		req_daemon.queue_free()
		active_model_name = "LOCAL OFFLINE SIM"
		llm_online = false
		is_online = false
		model_detected.emit(active_model_name, false)
		bridge_status_changed.emit(false)

func check_health() -> void:
	probe_llm()

func send_chat_message(prompt: String, force_deep: bool = false) -> void:
	_last_prompt = prompt
	if not llm_online:
		# Immediately return local offline simulated dialogue with zero latency
		_on_offline_chat_reply(prompt)
		return

	var payload = {
		"model": active_model_name,
		"messages": [
			{"role": "user", "content": prompt}
		],
		"stream": false
	}
	if force_deep:
		payload["options"] = {"temperature": 0.35, "num_predict": 520}

	var json_body = JSON.stringify(payload)
	var headers = ["Content-Type: application/json"]
	var err = _http_chat.request(chat_url, headers, HTTPClient.METHOD_POST, json_body)
	if err != OK:
		_on_offline_chat_reply(prompt)

func _on_chat_response(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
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
		chat_completed.emit(reply.strip_edges())
	else:
		chat_completed.emit(text.strip_edges())

func _on_offline_chat_reply(prompt: String) -> void:
	var p = prompt.to_lower()
	var reply = ""

	if p.contains("hello") or p.contains("hi") or p.contains("hey"):
		reply = "[happy] Greetings, %s! Net Core is fully active. All battle systems and local to-dos are ready!" % Global.shown_operator_name()
	elif p.contains("status") or p.contains("health") or p.contains("pet"):
		reply = "[smug] PET Status: 100%% nominal. Level %d, %d/%d HP, %d Tokens. Ready for Tensor Grid combat!" % [Global.level, Global.hp, Global.max_hp, Global.tokens]
	elif p.contains("who are you") or p.contains("iris"):
		reply = "[happy] I am %s, your Personal Assistant and Cyber-PET navigator! I help organize your day and fight viruses on the Net." % Global.shown_agent_name()
	elif p.contains("battle") or p.contains("fight") or p.contains("virus"):
		reply = "[think] Tap the ⚔ BATTLE tab to fight Trojans, MOTHBALL, and Boss LACUNA in the 3x6 Tensor Grid!"
	elif p.contains("brief"):
		var pending_count := 0
		for td in Global.todos:
			if not bool(td.get("done", false)):
				pending_count += 1
		reply = "[happy] Morning Operator Briefing: All local systems operational. You have %d tasks pending in your vault. Keep up the great work today!" % pending_count
	elif p.contains("deep"):
		reply = "[think] Deep reasoning active: Tensor Grid parameters verified. Zero frame loss observed in GLES3 compatibility profile."
	else:
		reply = "[neutral] Operator log recorded: \"%s\". Battle systems and local vaults remain available!" % prompt

	chat_completed.emit(reply)

func fetch_todos(callback: Callable) -> void:
	var req = HTTPRequest.new()
	add_child(req)
	req.request_completed.connect(func(_res, code, _h, body):
		var todos = []
		if code == 200:
			var json = JSON.new()
			if json.parse(body.get_string_from_utf8()) == OK:
				var d = json.data
				if d.has("data") and d["data"].has("open"):
					todos = d["data"]["open"]
				elif d.has("open"):
					todos = d["open"]
		if todos.is_empty():
			todos = _local_todos.duplicate()
		callback.call(todos)
		req.queue_free()
	)
	req.request(bridge_url + "/bridge/todo")

func mark_todo_done(item_text: String, callback: Callable) -> void:
	var req = HTTPRequest.new()
	add_child(req)
	var payload = JSON.stringify({"action": "done", "text": item_text})
	var headers = ["Content-Type: application/json"]
	req.request_completed.connect(func(_res, code, _h, _b):
		var success = (code == 200)
		if not success:
			# Offline success fallback
			if _local_todos.has(item_text):
				_local_todos.erase(item_text)
			success = true

		if success:
			Global.award_tokens(10, "To-do completed: " + item_text)
		callback.call(success)
		req.queue_free()
	)
	req.request(bridge_url + "/bridge/todo", headers, HTTPClient.METHOD_POST, payload)
