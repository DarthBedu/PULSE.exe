#!/data/data/com.termux/files/usr/bin/bash
# PULSE test TUI: checks the phone setup, services, bridge API and files.
# Run: ~/avatar/test_all.sh   (or: bash test_all.sh)

AVATAR_DIR="${AVATAR_DIR:-$HOME/avatar}"
REPORT="$AVATAR_DIR/test_report.txt"
SERVER=""     # home server address from settings.env (set in start.sh, option 9)
[ -f "$AVATAR_DIR/settings.env" ] && SERVER=$(grep '^SERVER=' "$AVATAR_DIR/settings.env" | cut -d'"' -f2)
HOST="${SERVER:-localhost}"
OLLAMA_URL="http://$HOST:11434/api/version"
BRIDGE="http://$HOST:5100"
PHONE_BRIDGE="http://localhost:5100"   # PHONE-ONLY: reminders and calendar
WEB_URL="http://localhost:8080"
TEST_NOTE="pulse-test-$(date +%s)"

if [ -t 1 ]; then G='\033[32m'; R='\033[31m'; Y='\033[33m'; B='\033[1m'; N='\033[0m'
else G=''; R=''; Y=''; B=''; N=''; fi

PASS=0; FAIL=0; WARN=0
RESULTS=()

rec() {   # rec STATUS NAME DETAIL
  local st="$1" name="$2" detail="$3"
  case "$st" in
    PASS) PASS=$((PASS+1)); printf "  ${G}PASS${N}  %-34s %s\n" "$name" "$detail" ;;
    FAIL) FAIL=$((FAIL+1)); printf "  ${R}FAIL${N}  %-34s %s\n" "$name" "$detail" ;;
    WARN) WARN=$((WARN+1)); printf "  ${Y}WARN${N}  %-34s %s\n" "$name" "$detail" ;;
  esac
  RESULTS+=("$st | $name | $detail")
}

http_code() { local m="GET"; [ "$1" = "-X" ] && { m="$2"; shift 2; }; curl -s -o /dev/null -m 6 -X "$m" -w "%{http_code}" "$1" 2>/dev/null; }
json_get() { python3 -c "import sys,json
try:
  d=json.load(sys.stdin); print(d$1)
except Exception as e: print('')" 2>/dev/null; }

# ---------- groups ----------
t_phone() {
  echo "${B}Phone and Termux${N}"
  [ -d "$HOME" ] && rec PASS "home folder" "$HOME" || rec FAIL "home folder" "missing"
  command -v python3 >/dev/null && rec PASS "python3" "$(python3 --version 2>&1)" || rec FAIL "python3" "run: pkg install python"
  command -v curl >/dev/null && rec PASS "curl" "installed" || rec FAIL "curl" "run: pkg install curl"
  if command -v ollama >/dev/null; then rec PASS "ollama binary" "$(ollama --version 2>/dev/null | head -1)"
  elif [ -n "$SERVER" ]; then rec WARN "ollama binary" "not on phone (chat uses home server $SERVER)"
  else rec FAIL "ollama binary" "run: pkg install ollama"; fi
  if [ -d "$HOME/storage/shared" ]; then rec PASS "phone storage access" "granted"
  else rec FAIL "phone storage access" "run: termux-setup-storage"; fi
  local free; free=$(df -k "$HOME" 2>/dev/null | tail -n 1 | awk '{print int($4/1024)}')
  if [ -n "$free" ] && [ "$free" -gt 2000 ]; then rec PASS "free storage" "${free} MB"
  elif [ -n "$free" ]; then rec WARN "free storage" "${free} MB (models need several GB)"
  else rec WARN "free storage" "could not read"; fi
  echo
}

t_files() {
  echo "${B}Files${N}"
  [ -d "$AVATAR_DIR" ] && rec PASS "avatar folder" "$AVATAR_DIR" || { rec FAIL "avatar folder" "missing: $AVATAR_DIR"; echo; return; }
  for f in pulse.html battlenet.html index.html bridge.py start.sh; do
    [ -f "$AVATAR_DIR/$f" ] && rec PASS "file $f" "found" || rec FAIL "file $f" "copy it into $AVATAR_DIR"
  done
  [ -f "$AVATAR_DIR/pulse_sheet.png" ] && rec PASS "file pulse_sheet.png" "found" || rec WARN "file pulse_sheet.png" "pet sprite missing"
  [ -f "$AVATAR_DIR/pulse_portrait.png" ] && rec PASS "file pulse_portrait.png" "found" || rec WARN "file pulse_portrait.png" "portrait missing"
  [ -f "$AVATAR_DIR/config.js" ] && rec PASS "config.js" "$(head -c 80 "$AVATAR_DIR/config.js")" || rec WARN "config.js" "missing, run start.sh once"
  if [ -f "$AVATAR_DIR/settings.env" ]; then rec PASS "settings.env" "$(grep -c . "$AVATAR_DIR/settings.env") lines"
  else rec WARN "settings.env" "not created yet, choose options in start.sh"; fi
  echo
}

t_services() {
  echo "${B}Services (start them with start.sh first)${N}"
  [ -n "$SERVER" ] && echo "  (home server: $SERVER)"
  local c; c=$(http_code "$OLLAMA_URL")
  [ "$c" = "200" ] && rec PASS "Ollama $HOST:11434" "running" || rec FAIL "Ollama $HOST:11434" "not running (code $c)"
  c=$(http_code "$BRIDGE/status")
  [ "$c" = "200" ] && rec PASS "Bridge $HOST:5100" "running" || rec FAIL "Bridge $HOST:5100" "not running (code $c), see ~/bridge.log"
  if [ -n "$SERVER" ]; then
    c=$(http_code "$PHONE_BRIDGE/status")
    [ "$c" = "200" ] && rec PASS "Phone bridge (reminders)" "running" || rec FAIL "Phone bridge (reminders)" "not running (code $c), see ~/bridge.log"
  fi
  c=$(http_code "$WEB_URL/pulse.html")
  [ "$c" = "200" ] && rec PASS "Web server :8080" "running" || rec FAIL "Web server :8080" "not running (code $c)"
  echo
}

t_models() {
  echo "${B}Chat model${N}"
  if [ -z "$SERVER" ] && ! command -v ollama >/dev/null; then rec FAIL "model list" "ollama missing"; echo; return; fi
  local model="qwen2.5:0.5b"
  [ -f "$AVATAR_DIR/settings.env" ] && model=$(grep '^MODEL=' "$AVATAR_DIR/settings.env" | cut -d'"' -f2)
  [ -z "$model" ] && model="qwen2.5:0.5b"
  local list
  if [ -n "$SERVER" ]; then   # models on the home server
    list=$(curl -s -m 6 "http://$SERVER:11434/api/tags" | python3 -c "import sys,json
try:
  [print(m['name']) for m in json.load(sys.stdin).get('models',[])]
except Exception: pass" 2>/dev/null)
  else list=$(ollama list 2>/dev/null | awk 'NR>1{print $1}'); fi
  if echo "$list" | grep -qx "$model"; then
    rec PASS "model installed" "$model"
  else rec FAIL "model installed" "$model not pulled. Run: ollama pull $model"; fi
  if [ "$(http_code "$OLLAMA_URL")" = "200" ]; then
    local reply
    reply=$(curl -s -m 60 "http://$HOST:11434/api/chat" -d "{\"model\":\"$model\",\"stream\":false,\"options\":{\"num_predict\":8},\"messages\":[{\"role\":\"user\",\"content\":\"Say hi\"}]}" | json_get "['message']['content']")
    [ -n "$reply" ] && rec PASS "model replies" "${reply:0:40}" || rec FAIL "model replies" "no reply within 60 s (phone may be low on memory)"
  else rec WARN "model replies" "skipped, Ollama is down"; fi
  echo
}

t_bridge() {
  echo "${B}Bridge API (memory, notes, web)${N}"
  if [ "$(http_code "$BRIDGE/status")" != "200" ]; then
    rec WARN "bridge tests" "skipped, bridge is down"; echo; return
  fi
  local st; st=$(curl -s -m 6 "$BRIDGE/status")
  local vault_ok; vault_ok=$(echo "$st" | json_get "['vault_ok']")
  local web; web=$(echo "$st" | json_get "['web']")
  [ "$vault_ok" = "True" ] && rec PASS "vault folder" "found" || rec WARN "vault folder" "not found, memory goes to ~/avatar/memory.md"
  [ "$web" = "False" ] && rec PASS "web search default" "OFF (correct)" || rec WARN "web search default" "is ON, should be OFF"

  local c; c=$(curl -s -o /dev/null -m 6 -w "%{http_code}" "$BRIDGE/search?q=test")
  [ "$c" = "403" ] && rec PASS "web blocked while OFF" "403 as expected" || rec WARN "web blocked while OFF" "returned $c (expected 403)"

  local r; r=$(curl -s -m 6 -X POST "$BRIDGE/memory" -H 'Content-Type: application/json' -d "{\"text\":\"$TEST_NOTE\"}")
  echo "$r" | grep -q '"ok": true' && rec PASS "memory save (POST)" "ok" || rec FAIL "memory save (POST)" "$r"
  r=$(curl -s -m 6 "$BRIDGE/memory")
  echo "$r" | grep -q "$TEST_NOTE" && rec PASS "memory read back (GET)" "test line found" || rec FAIL "memory read back (GET)" "test line not returned"

  r=$(curl -s -m 6 -X POST "$BRIDGE/note" -H 'Content-Type: application/json' -d "{\"title\":\"$TEST_NOTE\",\"text\":\"test body\"}")
  echo "$r" | grep -q '"ok": true' && rec PASS "note save (vault)" "ok" || rec WARN "note save (vault)" "$r"

  r=$(curl -s -m 6 "$BRIDGE/notes/search?q=test")
  echo "$r" | grep -q '"results"' && rec PASS "notes search" "responds" || rec WARN "notes search" "no results key (vault missing?)"

  echo
}

summary() {
  echo "${B}Summary${N}  pass $PASS   fail $FAIL   warn $WARN"
  {
    echo "PULSE test report  $(date)"
    echo "pass $PASS  fail $FAIL  warn $WARN"
    printf '%s\n' "${RESULTS[@]}"
  } > "$REPORT"
  echo "Report saved to $REPORT"
}

run_all() {
  PASS=0; FAIL=0; WARN=0; RESULTS=()
  t_phone; t_files; t_services; t_models; t_bridge
  summary
}

menu() {
  while true; do
    clear
    echo "${B}==============================${N}"
    echo "${B}       PULSE TEST TUI${N}"
    echo "${B}==============================${N}"
    echo " 1) Run all tests"
    echo " 2) Phone and Termux"
    echo " 3) Files"
    echo " 4) Services (ports)"
    echo " 5) Chat model"
    echo " 6) Bridge API (memory, notes, web)"
    echo " 7) Show last report"
    echo " 8) Show last logs"
    echo " 0) Quit"
    echo
    read -rp "Select: " c
    PASS=0; FAIL=0; WARN=0; RESULTS=()
    case "$c" in
      1) run_all; pause ;;
      2) t_phone; summary; pause ;;
      3) t_files; summary; pause ;;
      4) t_services; summary; pause ;;
      5) t_models; summary; pause ;;
      6) t_bridge; summary; pause ;;
      7) [ -f "$REPORT" ] && less "$REPORT" 2>/dev/null || cat "$REPORT" 2>/dev/null || echo "No report yet."; pause ;;
      8) for f in ~/ollama.log ~/bridge.log; do echo "== $f"; tail -n 15 "$f" 2>/dev/null || echo "(none)"; echo; done; pause ;;
      0) exit 0 ;;
    esac
  done
}
pause() { read -rp "Press Enter..." _; }

if [ "$1" = "--all" ]; then run_all; exit $([ $FAIL -eq 0 ] && echo 0 || echo 1); fi
menu
