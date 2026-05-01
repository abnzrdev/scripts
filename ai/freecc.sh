#!/usr/bin/env bash
set -Eeuo pipefail

APP_DIR="${FCC_APP_DIR:-$HOME/apps/free-claude-code}"
REPO_URL="https://github.com/Alishahryar1/free-claude-code.git"
ENV_FILE="$APP_DIR/.env"
PORT="${FCC_PORT:-8082}"
HOST="${FCC_HOST:-127.0.0.1}"
TOKEN_DEFAULT="freecc"
MODEL_DEFAULT="nvidia_nim/z-ai/glm4.7"
MODEL_OPUS_DEFAULT="nvidia_nim/qwen/qwen3-coder-480b-a35b-instruct"
MODEL_SONNET_DEFAULT="nvidia_nim/z-ai/glm4.7"
MODEL_HAIKU_DEFAULT="nvidia_nim/stepfun-ai/step-3.5-flash"
LOG_FILE="/tmp/free-claude-code.log"
PID_FILE="/tmp/free-claude-code.pid"
APP_LOG_FILE="$APP_DIR/server.log"

info() { printf "\n\033[1;34m==>\033[0m %s\n" "$*"; }
ok() { printf "\033[1;32mOK:\033[0m %s\n" "$*"; }
warn() { printf "\033[1;33mWARN:\033[0m %s\n" "$*"; }
fail() { printf "\033[1;31mERROR:\033[0m %s\n" "$*" >&2; exit 1; }
has_cmd() { command -v "$1" >/dev/null 2>&1; }

usage() {
  cat <<EOF
Usage: freecc [command]

Commands:
  run        Start proxy if needed, then launch Claude Code (default)
  start      Start only the Free Claude Code proxy
  stop       Stop the proxy process
  restart    Restart the proxy process
  status     Show proxy status
  doctor     Print safe debug info for troubleshooting
  logs       Follow proxy logs
  setup      Install/update clone and prepare .env
  telegram   Configure Telegram bot variables in .env, then start proxy
  ollama     Switch MODEL to an Ollama model, then start proxy
  nvidia     Switch MODEL to NVIDIA NIM, then start proxy
  model      Set MODEL to any provider/model/name value, then start proxy
  env        Print .env path

Environment:
  FCC_PORT=8083 freecc run

Examples:
  freecc ollama llama3.1
  freecc nvidia nvidia_nim/z-ai/glm4.7
  freecc model open_router/meta-llama/llama-3.3-70b-instruct:free
EOF
}

require_cmd() {
  has_cmd "$1" || fail "Missing command '$1'. Install it and rerun: freecc setup"
}

env_value() {
  local key="$1"
  [ -f "$ENV_FILE" ] || return 0
  awk -F= -v key="$key" '
    $1 == key { value = substr($0, index($0, "=") + 1) }
    END {
      gsub(/^"/, "", value)
      gsub(/"$/, "", value)
      print value
    }
  ' "$ENV_FILE"
}

escape_sed() {
  printf '%s' "$1" | sed -e 's/[\/&|]/\\&/g'
}

set_env() {
  local key="$1"
  local value="$2"
  local escaped
  escaped="$(escape_sed "$value")"
  touch "$ENV_FILE"
  if grep -qE "^${key}=" "$ENV_FILE"; then
    sed -i "s|^${key}=.*|${key}=\"${escaped}\"|" "$ENV_FILE"
  else
    printf '%s="%s"\n' "$key" "$value" >> "$ENV_FILE"
  fi
}

delete_env() {
  local key="$1"
  [ -f "$ENV_FILE" ] && sed -i "/^${key}=/d" "$ENV_FILE"
}

ensure_checkout() {
  export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$HOME/.npm-global/bin:$PATH"

  require_cmd git
  require_cmd uv
  require_cmd npm

  if ! has_cmd claude; then
    info "Installing Claude Code CLI"
    npm install -g @anthropic-ai/claude-code || sudo npm install -g @anthropic-ai/claude-code
  fi

  mkdir -p "$(dirname "$APP_DIR")"
  if [ -d "$APP_DIR/.git" ]; then
    info "Updating free-claude-code"
    git -C "$APP_DIR" pull --ff-only
  else
    info "Cloning free-claude-code"
    git clone "$REPO_URL" "$APP_DIR"
  fi

  cd "$APP_DIR"
  info "Installing project dependencies"
  uv sync --python 3.14
}

prepare_env() {
  cd "$APP_DIR"
  [ -f "$ENV_FILE" ] || cp .env.example "$ENV_FILE" 2>/dev/null || touch "$ENV_FILE"

  delete_env ENABLE_THINKING
  delete_env NIM_ENABLE_THINKING

  local key model token
  key="$(env_value NVIDIA_NIM_API_KEY)"
  model="$(env_value MODEL)"
  token="$(env_value ANTHROPIC_AUTH_TOKEN)"

  if [[ -z "$key" && "$model" == nvapi-* ]]; then
    warn "MODEL contained an NVIDIA API key; moving it to NVIDIA_NIM_API_KEY."
    key="$model"
    model="$MODEL_DEFAULT"
  fi

  if [ -z "$model" ] || [[ "$model" == nvapi-* ]]; then
    model="$MODEL_DEFAULT"
  fi

  token="${token:-$TOKEN_DEFAULT}"

  if [[ "$model" == nvidia_nim/* ]] && { [ -z "$key" ] || [ "$key" = "nvapi-your-key-here" ]; }; then
    read -rsp "Paste your NVIDIA NIM API key: " key
    echo
    [ -n "$key" ] || fail "NVIDIA NIM API key is required for nvidia_nim models."
  fi

  set_env NVIDIA_NIM_API_KEY "$key"
  set_env MODEL "$model"
  set_env MODEL_OPUS "${MODEL_OPUS:-$(env_value MODEL_OPUS)}"
  set_env MODEL_SONNET "${MODEL_SONNET:-$(env_value MODEL_SONNET)}"
  set_env MODEL_HAIKU "${MODEL_HAIKU:-$(env_value MODEL_HAIKU)}"
  set_env ENABLE_MODEL_THINKING "${ENABLE_MODEL_THINKING:-$(env_value ENABLE_MODEL_THINKING)}"
  set_env ENABLE_OPUS_THINKING "$(env_value ENABLE_OPUS_THINKING)"
  set_env ENABLE_SONNET_THINKING "$(env_value ENABLE_SONNET_THINKING)"
  set_env ENABLE_HAIKU_THINKING "$(env_value ENABLE_HAIKU_THINKING)"
  set_env ANTHROPIC_AUTH_TOKEN "$token"
  set_env OLLAMA_BASE_URL "${OLLAMA_BASE_URL:-$(env_value OLLAMA_BASE_URL)}"
  set_env MESSAGING_PLATFORM "${MESSAGING_PLATFORM:-$(env_value MESSAGING_PLATFORM)}"
  set_env TELEGRAM_BOT_TOKEN "$(env_value TELEGRAM_BOT_TOKEN)"
  set_env ALLOWED_TELEGRAM_USER_ID "$(env_value ALLOWED_TELEGRAM_USER_ID)"
  set_env CLAUDE_WORKSPACE "${CLAUDE_WORKSPACE:-$(env_value CLAUDE_WORKSPACE)}"
  set_env ALLOWED_DIR "${ALLOWED_DIR:-$(env_value ALLOWED_DIR)}"

  if [ -z "$(env_value ENABLE_MODEL_THINKING)" ]; then
    set_env ENABLE_MODEL_THINKING "true"
  fi
  if [ -z "$(env_value MODEL_OPUS)" ]; then
    set_env MODEL_OPUS "$MODEL_OPUS_DEFAULT"
  fi
  if [ -z "$(env_value MODEL_SONNET)" ]; then
    set_env MODEL_SONNET "$MODEL_SONNET_DEFAULT"
  fi
  if [ -z "$(env_value MODEL_HAIKU)" ]; then
    set_env MODEL_HAIKU "$MODEL_HAIKU_DEFAULT"
  fi
  if [ -z "$(env_value OLLAMA_BASE_URL)" ]; then
    set_env OLLAMA_BASE_URL "http://localhost:11434"
  fi
  if [ -z "$(env_value MESSAGING_PLATFORM)" ]; then
    set_env MESSAGING_PLATFORM "discord"
  fi
  if [ -z "$(env_value CLAUDE_WORKSPACE)" ]; then
    set_env CLAUDE_WORKSPACE "./agent_workspace"
  fi

  chmod 600 "$ENV_FILE"
  ok "Config saved to $ENV_FILE"
}

setup_all() {
  ensure_checkout
  prepare_env
}

proxy_pid() {
  if [ -f "$PID_FILE" ]; then
    local pid
    pid="$(cat "$PID_FILE" 2>/dev/null || true)"
    if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
      printf '%s\n' "$pid"
      return 0
    fi
  fi
  return 1
}

stop_proxy() {
  local pid
  if pid="$(proxy_pid)"; then
    info "Stopping proxy PID $pid"
    kill "$pid" || true
    sleep 1
  fi
  pkill -f "$APP_DIR.*uvicorn.*server:app" 2>/dev/null || true
  rm -f "$PID_FILE"
}

restart_proxy() {
  stop_proxy
  start_proxy
}

start_proxy() {
  export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$HOME/.npm-global/bin:$PATH"
  require_cmd uv
  require_cmd curl
  require_cmd lsof

  [ -d "$APP_DIR" ] || setup_all
  prepare_env

  local token
  token="$(env_value ANTHROPIC_AUTH_TOKEN)"

  if proxy_pid >/dev/null && curl -fsS -H "Authorization: Bearer $token" "http://localhost:$PORT/v1/models" >/dev/null 2>&1; then
    ok "Proxy already running on http://localhost:$PORT"
    return 0
  fi

  stop_proxy

  if lsof -i :"$PORT" >/dev/null 2>&1; then
    lsof -i :"$PORT" || true
    fail "Port $PORT is busy. Try: FCC_PORT=8083 freecc start"
  fi

  cd "$APP_DIR"
  info "Starting proxy on http://$HOST:$PORT"
  : > "$LOG_FILE"
  ANTHROPIC_AUTH_TOKEN="$token" \
  ANTHROPIC_API_KEY="$token" \
  ANTHROPIC_BASE_URL="http://localhost:$PORT" \
  nohup uv run --python 3.14 python -m uvicorn server:app --host "$HOST" --port "$PORT" \
    > "$LOG_FILE" 2>&1 &
  echo $! > "$PID_FILE"

  local pid
  pid="$(cat "$PID_FILE")"
  for _ in {1..30}; do
    if ! kill -0 "$pid" 2>/dev/null; then
      cat "$LOG_FILE" || true
      fail "Proxy start failed."
    fi
    if curl -fsS -H "Authorization: Bearer $token" "http://localhost:$PORT/v1/models" >/dev/null 2>&1; then
      ok "Proxy is running. Logs: $LOG_FILE"
      return 0
    fi
    sleep 1
  done

  cat "$LOG_FILE" || true
  fail "Proxy did not respond on port $PORT."
}

run_claude() {
  require_cmd claude
  start_proxy
  export ANTHROPIC_BASE_URL="http://localhost:$PORT"
  export ANTHROPIC_AUTH_TOKEN
  ANTHROPIC_AUTH_TOKEN="$(env_value ANTHROPIC_AUTH_TOKEN)"
  export ANTHROPIC_API_KEY="$ANTHROPIC_AUTH_TOKEN"

  info "Launching Claude Code through Free Claude Code"
  claude
}

configure_telegram() {
  [ -d "$APP_DIR" ] || setup_all
  prepare_env

  local token user_id workspace allowed_dir
  token="$(env_value TELEGRAM_BOT_TOKEN)"
  user_id="$(env_value ALLOWED_TELEGRAM_USER_ID)"
  workspace="$(env_value CLAUDE_WORKSPACE)"
  allowed_dir="$(env_value ALLOWED_DIR)"

  read -rsp "Telegram bot token [keep existing if blank]: " new_token
  echo
  token="${new_token:-$token}"
  [ -n "$token" ] || fail "Telegram bot token is required. Create one with @BotFather."

  read -rp "Allowed Telegram user ID [${user_id:-required}]: " new_user_id
  user_id="${new_user_id:-$user_id}"
  [ -n "$user_id" ] || fail "Allowed Telegram user ID is required. Get it from @userinfobot."

  read -rp "Claude workspace [${workspace:-./agent_workspace}]: " new_workspace
  workspace="${new_workspace:-${workspace:-./agent_workspace}}"

  read -rp "Allowed directory [${allowed_dir:-$HOME}]: " new_allowed_dir
  allowed_dir="${new_allowed_dir:-${allowed_dir:-$HOME}}"

  set_env MESSAGING_PLATFORM "telegram"
  set_env TELEGRAM_BOT_TOKEN "$token"
  set_env ALLOWED_TELEGRAM_USER_ID "$user_id"
  set_env CLAUDE_WORKSPACE "$workspace"
  set_env ALLOWED_DIR "$allowed_dir"
  chmod 600 "$ENV_FILE"
  ok "Telegram config saved."

  restart_proxy
}

set_model() {
  local model="${1:-}"
  [ -n "$model" ] || fail "Usage: freecc model provider_prefix/model/name"
  [ -d "$APP_DIR" ] || setup_all
  cd "$APP_DIR"
  [ -f "$ENV_FILE" ] || cp .env.example "$ENV_FILE" 2>/dev/null || touch "$ENV_FILE"
  set_env MODEL "$model"
  ok "MODEL set to $model"
  restart_proxy
}

configure_ollama() {
  local model="${1:-}"
  [ -d "$APP_DIR" ] || setup_all
  cd "$APP_DIR"
  [ -f "$ENV_FILE" ] || cp .env.example "$ENV_FILE" 2>/dev/null || touch "$ENV_FILE"

  if [ -z "$model" ]; then
    if has_cmd ollama; then
      ollama list || true
    fi
    read -rp "Ollama model name, without prefix [llama3.1]: " model
    model="${model:-llama3.1}"
  fi

  set_env MODEL "ollama/$model"
  set_env OLLAMA_BASE_URL "${OLLAMA_BASE_URL:-$(env_value OLLAMA_BASE_URL)}"
  if [ -z "$(env_value OLLAMA_BASE_URL)" ]; then
    set_env OLLAMA_BASE_URL "http://localhost:11434"
  fi
  ok "MODEL set to ollama/$model"
  restart_proxy
}

configure_nvidia() {
  local model="${1:-$MODEL_DEFAULT}"
  [ -d "$APP_DIR" ] || setup_all
  cd "$APP_DIR"
  [ -f "$ENV_FILE" ] || cp .env.example "$ENV_FILE" 2>/dev/null || touch "$ENV_FILE"
  set_env MODEL "$model"
  prepare_env
  restart_proxy
}

show_status() {
  local pid token
  token="$(env_value ANTHROPIC_AUTH_TOKEN)"
  if pid="$(proxy_pid)"; then
    echo "Proxy PID: $pid"
    if curl -fsS -H "Authorization: Bearer $token" "http://localhost:$PORT/v1/models" >/dev/null 2>&1; then
      echo "HTTP: ok on http://localhost:$PORT"
    else
      echo "HTTP: process exists but probe failed"
    fi
  else
    echo "Proxy: stopped"
  fi
  echo "Env: $ENV_FILE"
}

doctor() {
  echo "Free Claude Code doctor"
  echo "======================="
  echo "Script: $0"
  echo "App:    $APP_DIR"
  echo "Env:    $ENV_FILE"
  echo "Port:   $PORT"
  echo

  for cmd in git uv npm claude curl lsof; do
    if has_cmd "$cmd"; then
      printf 'OK   %-8s %s\n' "$cmd" "$(command -v "$cmd")"
    else
      printf 'MISS %-8s not found\n' "$cmd"
    fi
  done

  echo
  if [ -f "$ENV_FILE" ]; then
    local model platform key token telegram allowed
    model="$(env_value MODEL)"
    platform="$(env_value MESSAGING_PLATFORM)"
    key="$(env_value NVIDIA_NIM_API_KEY)"
    token="$(env_value ANTHROPIC_AUTH_TOKEN)"
    telegram="$(env_value TELEGRAM_BOT_TOKEN)"
    allowed="$(env_value ALLOWED_TELEGRAM_USER_ID)"

    echo "MODEL=$model"
    echo "MESSAGING_PLATFORM=${platform:-unset}"
    echo "NVIDIA_NIM_API_KEY length=${#key}"
    echo "ANTHROPIC_AUTH_TOKEN length=${#token}"
    echo "TELEGRAM_BOT_TOKEN length=${#telegram}"
    echo "ALLOWED_TELEGRAM_USER_ID=${allowed:-unset}"
  else
    echo "No .env file found yet. Run: freecc setup"
  fi

  echo
  show_status

  echo
  if has_cmd lsof; then
    echo "Port owner:"
    lsof -i :"$PORT" 2>/dev/null || echo "No process is listening on $PORT"
  fi

  echo
  echo "Last launcher log lines:"
  if [ -f "$LOG_FILE" ]; then
    tail -n 20 "$LOG_FILE"
  else
    echo "No launcher log file yet."
  fi

  echo
  echo "Last app log lines:"
  if [ -f "$APP_LOG_FILE" ]; then
    tail -n 30 "$APP_LOG_FILE"
  else
    echo "No app log file yet."
  fi
}

cmd="${1:-run}"
case "$cmd" in
  run|claude) run_claude ;;
  start) start_proxy ;;
  stop) stop_proxy ;;
  restart) restart_proxy ;;
  status) show_status ;;
  doctor) doctor ;;
  logs) touch "$LOG_FILE" "$APP_LOG_FILE"; tail -f "$LOG_FILE" "$APP_LOG_FILE" ;;
  setup) setup_all ;;
  telegram) configure_telegram ;;
  ollama) configure_ollama "${2:-}" ;;
  nvidia) configure_nvidia "${2:-$MODEL_DEFAULT}" ;;
  model) set_model "${2:-}" ;;
  env) echo "$ENV_FILE" ;;
  -h|--help|help) usage ;;
  *) usage; fail "Unknown command: $cmd" ;;
esac
