#!/usr/bin/env bash
set -euo pipefail

BOLD='\033[1m'
DIM='\033[2m'
BLUE='\033[0;34m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
RESET='\033[0m'

section() {
  printf '\n%b%s%b\n' "$BOLD" "$1" "$RESET"
}

cmd() {
  printf '  %b%-18s%b %s\n' "$GREEN" "$1" "$RESET" "$2"
}

printf '%b\n' "${CYAN}${BOLD}🧭 Custom Terminal Help${RESET}"
printf '%b\n' "${DIM}Your personal aliases from ~/.bashrc and ~/.zshrc.${RESET}"

section "🤖 AI / Claude"
cmd "freecc" "Start Free Claude Code proxy, then launch Claude Code"
cmd "fcc" "Short alias for freecc"
cmd "ccode" "Same as freecc, kept for your old habit"
cmd "freecc start" "Start only the proxy on port 8082"
cmd "freecc status" "Show proxy status"
cmd "freecc doctor" "Safe debug report to paste into chat"
cmd "freecc logs" "Watch proxy logs"
cmd "freecc telegram" "Set Telegram bot token/user ID in .env"
cmd "freecc-telegram" "Shortcut for freecc telegram"
cmd "freecc-nvidia" "Switch back to NVIDIA NIM model"
cmd "freecc-ollama" "Switch to local Ollama model"
cmd "copilot" "Start your GitHub Copilot proxy helper"

section "🛠️ Development"
cmd "devtool" "Open your dev/app/todo manager"
cmd "todo" "Open devtool directly in todo mode"
cmd "install" "Open app installer manager"

section "🧹 System"
cmd "storage" "Storage cleanup and Ollama cleanup menu"
cmd "dclean" "Docker deep clean helper"

section "🌐 Network / SSH"
cmd "sshmenu" "Interactive SSH menu"
cmd "sshprod" "Connect to production server"
cmd "sshdgx" "Connect to DGX server"
cmd "sshlocal" "Connect to local machine alias"
cmd "sshhome" "Connect to home server alias"
cmd "tunnel" "Start reverse proxy tunnel to DGX"

section "🖥️ Desktop"
cmd "ayugram" "Open Ayugram with reason logging"

section "📌 Useful Next Commands"
cmd "freecc doctor" "Run this and paste output if Claude proxy fails"
cmd "freecc telegram" "Run this when you have @BotFather token and your Telegram user ID"
cmd "source ~/.bashrc" "Reload aliases in Bash"
cmd "source ~/.zshrc" "Reload aliases in Zsh"

printf '\n%b\n' "${YELLOW}Note:${RESET} this custom ${BOLD}help${RESET} alias replaces the shell builtin name in interactive terminals."
printf '%b\n' "${DIM}For Bash's original help builtin, run: builtin help${RESET}"
