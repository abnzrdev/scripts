#!/usr/bin/env bash
# ============================================================
#  🤖  COPILOT PROXY LAUNCHER
#  Store in ~/scripts/copilot.sh
#  Usage: copilot
# ============================================================

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
BOLD='\033[1m'
DIM='\033[2m'
RESET='\033[0m'

PORT=4141
API_KEY="mysecretkey"
TOKEN_FILE="$HOME/.local/share/copilot-api/github_token"

print_banner() {
  echo -e "${CYAN}${BOLD}"
  echo "  ██████╗ ██████╗ ██████╗ ██╗██╗      ██████╗ ████████╗"
  echo " ██╔════╝██╔═══██╗██╔══██╗██║██║     ██╔═══██╗╚══██╔══╝"
  echo " ██║     ██║   ██║██████╔╝██║██║     ██║   ██║   ██║   "
  echo " ██║     ██║   ██║██╔═══╝ ██║██║     ██║   ██║   ██║   "
  echo " ╚██████╗╚██████╔╝██║     ██║███████╗╚██████╔╝   ██║   "
  echo "  ╚═════╝ ╚═════╝ ╚═╝     ╚═╝╚══════╝ ╚═════╝    ╚═╝   "
  echo -e "${RESET}${DIM}           🤖  GitHub Copilot Proxy Launcher${RESET}"
  echo -e "${DIM}  ──────────────────────────────────────────────────${RESET}"
  echo ""
}

info()    { echo -e "  ${CYAN}ℹ️  $1${RESET}"; }
success() { echo -e "  ${GREEN}✅ $1${RESET}"; }
warn()    { echo -e "  ${YELLOW}⚠️  $1${RESET}"; }
error()   { echo -e "  ${RED}❌ $1${RESET}"; exit 1; }
step()    { echo -e "\n  ${MAGENTA}${BOLD}▶ $1${RESET}"; }

confirm() {
  echo -e "  ${YELLOW}$1 [y/N]${RESET} \c"
  read -r ans
  [[ "$ans" =~ ^[Yy]$ ]]
}

check_node() {
  step "Checking Node.js..."
  if ! command -v node &>/dev/null; then
    error "Node.js not found. Install it: https://nodejs.org"
  fi
  success "Node.js found: $(node -v)"
}

check_npx() {
  step "Checking npx..."
  if ! command -v npx &>/dev/null; then
    error "npx not found. Update Node.js/npm."
  fi
  success "npx found: $(npx --version)"
}

check_auth() {
  step "Checking GitHub authentication..."
  if [[ ! -f "$TOKEN_FILE" ]]; then
    warn "No saved GitHub token found."
    echo ""
    echo -e "  ${DIM}A device code will appear — enter it at github.com/login/device${RESET}"
    echo ""
    info "Starting auth + proxy together (first-time setup)..."
    sleep 1
  else
    success "GitHub token found 🎉"
  fi
}

check_running() {
  step "Checking port $PORT..."
  if lsof -i ":$PORT" &>/dev/null 2>&1; then
    warn "Port $PORT already in use."
    if confirm "Kill existing process and restart?"; then
      PID=$(lsof -ti ":$PORT")
      kill -9 "$PID" && sleep 1
      success "Killed old process (PID $PID)"
    else
      info "Using existing proxy."
      print_usage
      exit 0
    fi
  else
    success "Port $PORT is free"
  fi
}

print_usage() {
  echo ""
  echo -e "  ${BOLD}📋 BrowserOS / App Config:${RESET}"
  echo -e "  ${DIM}┌────────────────┬──────────────────────────────┐${RESET}"
  echo -e "  ${DIM}│${RESET} Base URL        ${DIM}│${RESET} http://localhost:$PORT/v1       ${DIM}│${RESET}"
  echo -e "  ${DIM}│${RESET} API Key         ${DIM}│${RESET} $API_KEY                 ${DIM}│${RESET}"
  echo -e "  ${DIM}│${RESET} Model           ${DIM}│${RESET} gpt-5-mini                   ${DIM}│${RESET}"
  echo -e "  ${DIM}└────────────────┴──────────────────────────────┘${RESET}"
}

cleanup() {
  echo ""
  echo -e "\n  ${YELLOW}🛑 Stopping Copilot Proxy...${RESET}"
  kill "$PROXY_PID" 2>/dev/null || true
  success "Proxy stopped. Goodbye! 👋"
  exit 0
}
trap cleanup SIGINT SIGTERM

start_proxy() {
  step "Starting copilot-proxy-api on port $PORT..."
  echo ""
  COPILOT_API_KEY="$API_KEY" npx copilot-proxy-api@latest start --port "$PORT" &
  PROXY_PID=$!
  sleep 3

  if kill -0 "$PROXY_PID" 2>/dev/null; then
    echo ""
    echo -e "  ${GREEN}${BOLD}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
    echo -e "  ${GREEN}${BOLD}  🚀 Copilot Proxy is RUNNING!${RESET}"
    echo -e "  ${GREEN}${BOLD}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
    print_usage
    echo ""
    info "Press Ctrl+C to stop."
    wait "$PROXY_PID"
  else
    error "Proxy failed to start. Check output above."
  fi
}

print_banner
check_node
check_npx
check_auth
check_running
start_proxy


