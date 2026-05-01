#!/usr/bin/env bash
# ============================================================================
# 🌐 SSH Menu & Alias Helper
# ----------------------------------------------------------------------------
# Use this on YOUR LOCAL MACHINE.
#
# Features:
#   - Lets you pick which server to SSH into (Prod vs DGX, etc.)
#   - Asks for password only when needed
#   - Creates convenient shell aliases:
#       sshprod → connect to production server
#       sshdgx  → connect to DGX Spark
#   - Shows friendly error messages if connection fails
#
# You can reuse this for any servers, just edit the HOST/USER values below.
# ============================================================================

set -euo pipefail

BOLD='\033[1m'; RESET='\033[0m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; RED='\033[0;31m'

say()  { echo -e "${CYAN}${BOLD}▶${RESET} $1"; }
ok()   { echo -e "${GREEN}✅${RESET} $1"; }
warn() { echo -e "${YELLOW}⚠️  ${RESET}$1"; }
err()  { echo -e "${RED}❌${RESET} $1"; }

# ── Configure your servers here ──────────────────────────────
PROD_USER="administrator"
PROD_HOST="89.218.178.215"
PROD_PORT="22"

DGX_USER="ubuntu"
DGX_HOST="192.168.8.226"
DGX_PORT="2203"

clear 2>/dev/null || true

echo -e "${BOLD}SSH Menu & Alias Helper 🌐${RESET}"
echo    "--------------------------------"
echo    "Pick a server to connect. This script can also create handy aliases:"
echo    "  sshprod → production server"
echo    "  sshdgx  → DGX Spark"
echo ""

# ── Offer to create aliases once ─────────────────────────────
if ! grep -q "sshprod" "${HOME}/.bashrc" 2>/dev/null && \
   ! grep -q "sshdgx"  "${HOME}/.bashrc" 2>/dev/null; then
  read -r -p "Create shell aliases sshprod and sshdgx in ~/.bashrc? [Y/n]: " ADD_ALIAS
  if [[ ! "${ADD_ALIAS:-Y}" =~ ^[Nn]$ ]]; then
    {
      echo ""
      echo "# Added by ssh-menu.sh (SSH helper)"
      echo "alias sshprod='ssh ${PROD_USER}@${PROD_HOST} -p ${PROD_PORT}'"
      echo "alias sshdgx='ssh ${DGX_USER}@${DGX_HOST} -p ${DGX_PORT}'"
    } >> "${HOME}/.bashrc"
    ok "Aliases added to ~/.bashrc ✅"
    echo "  • Use: sshprod   → production"
    echo "  • Use: sshdgx    → DGX Spark"
    echo "Open a new terminal or run:  source ~/.bashrc"
  else
    warn "Skipping alias creation."
  fi
fi

echo ""
echo -e "${BOLD}Which server do you want to connect to?${RESET}"
echo "  1) Production   (${PROD_USER}@${PROD_HOST}:${PROD_PORT})"
echo "  2) DGX Spark    (${DGX_USER}@${DGX_HOST}:${DGX_PORT})"
echo "  3) Exit"
echo ""

read -r -p "Enter choice [1-3]: " CHOICE
echo ""

case "$CHOICE" in
  1)
    say "Connecting to PRODUCTION server… 🔐"
    TARGET_USER="$PROD_USER"
    TARGET_HOST="$PROD_HOST"
    TARGET_PORT="$PROD_PORT"
    ;;
  2)
    say "Connecting to DGX Spark… 🧠"
    TARGET_USER="$DGX_USER"
    TARGET_HOST="$DGX_HOST"
    TARGET_PORT="$DGX_PORT"
    ;;
  3)
    say "Goodbye 👋"
    exit 0
    ;;
  *)
    err "Invalid choice. Please run the script again and choose 1–3."
    exit 1
    ;;
esac

echo ""
say "If password is required, your terminal will ask for it now."
say "If it hangs or fails, read the message carefully."

# Try to connect and capture errors
set +e
ssh -p "$TARGET_PORT" "${TARGET_USER}@${TARGET_HOST}"
SSH_EXIT=$?
set -e

echo ""
if [ "$SSH_EXIT" -eq 0 ]; then
  ok "SSH session ended normally ✅"
  exit 0
fi

# Friendly error explanations
case "$SSH_EXIT" in
  255)
    err "SSH failed (code 255).
Possible reasons:
  • Wrong IP/hostname (${TARGET_HOST})
  • Server is offline or blocked by firewall
  • SSH port (${TARGET_PORT}) is closed
  • Username (${TARGET_USER}) is incorrect
Try:
  - Ping the server:   ping ${TARGET_HOST}
  - Check port:        nc -vz ${TARGET_HOST} ${TARGET_PORT}  (if nc is installed)
  - Verify credentials with your provider."
    ;;
  5)
    err "SSH authentication failed (code 5).
Possible reasons:
  • Wrong password
  • Wrong SSH key or key not added on server
  • User (${TARGET_USER}) not allowed to login

Try:
  - Re-type your password carefully
  - If using keys, ensure your PUBLIC key is in ~/.ssh/authorized_keys on server
  - Check server's /var/log/auth.log (if you have access)."
    ;;
  *)
    err "SSH exited with code ${SSH_EXIT}.
Please read the SSH error message above for more details."
    ;;
esac
#!/usr/bin/env bash
# ============================================================================
# 🌐 SSH Menu & Alias Helper
# ----------------------------------------------------------------------------
# Use this on YOUR LOCAL MACHINE.
#
# Features:
#   - Lets you pick which server to SSH into (Prod vs DGX, etc.)
#   - Asks for password only when needed
#   - Creates convenient shell aliases:
#       sshprod → connect to production server
#       sshdgx  → connect to DGX Spark
#   - Shows friendly error messages if connection fails
#
# You can reuse this for any servers, just edit the HOST/USER values below.
# ============================================================================

set -euo pipefail

BOLD='\033[1m'; RESET='\033[0m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; RED='\033[0;31m'

say()  { echo -e "${CYAN}${BOLD}▶${RESET} $1"; }
ok()   { echo -e "${GREEN}✅${RESET} $1"; }
warn() { echo -e "${YELLOW}⚠️  ${RESET}$1"; }
err()  { echo -e "${RED}❌${RESET} $1"; }

# ── Configure your servers here ──────────────────────────────
PROD_USER="administrator"
PROD_HOST="89.218.178.215"
PROD_PORT="22"

DGX_USER="ubuntu"
DGX_HOST="192.168.8.226"
DGX_PORT="2203"

clear 2>/dev/null || true

echo -e "${BOLD}SSH Menu & Alias Helper 🌐${RESET}"
echo    "--------------------------------"
echo    "Pick a server to connect. This script can also create handy aliases:"
echo    "  sshprod → production server"
echo    "  sshdgx  → DGX Spark"
echo ""

# ── Offer to create aliases once ─────────────────────────────
if ! grep -q "sshprod" "${HOME}/.bashrc" 2>/dev/null && \
   ! grep -q "sshdgx"  "${HOME}/.bashrc" 2>/dev/null; then
  read -r -p "Create shell aliases sshprod and sshdgx in ~/.bashrc? [Y/n]: " ADD_ALIAS
  if [[ ! "${ADD_ALIAS:-Y}" =~ ^[Nn]$ ]]; then
    {
      echo ""
      echo "# Added by ssh-menu.sh (SSH helper)"
      echo "alias sshprod='ssh ${PROD_USER}@${PROD_HOST} -p ${PROD_PORT}'"
      echo "alias sshdgx='ssh ${DGX_USER}@${DGX_HOST} -p ${DGX_PORT}'"
    } >> "${HOME}/.bashrc"
    ok "Aliases added to ~/.bashrc ✅"
    echo "  • Use: sshprod   → production"
    echo "  • Use: sshdgx    → DGX Spark"
    echo "Open a new terminal or run:  source ~/.bashrc"
  else
    warn "Skipping alias creation."
  fi
fi

echo ""
echo -e "${BOLD}Which server do you want to connect to?${RESET}"
echo "  1) Production   (${PROD_USER}@${PROD_HOST}:${PROD_PORT})"
echo "  2) DGX Spark    (${DGX_USER}@${DGX_HOST}:${DGX_PORT})"
echo "  3) Exit"
echo ""

read -r -p "Enter choice [1-3]: " CHOICE
echo ""

case "$CHOICE" in
  1)
    say "Connecting to PRODUCTION server… 🔐"
    TARGET_USER="$PROD_USER"
    TARGET_HOST="$PROD_HOST"
    TARGET_PORT="$PROD_PORT"
    ;;
  2)
    say "Connecting to DGX Spark… 🧠"
    TARGET_USER="$DGX_USER"
    TARGET_HOST="$DGX_HOST"
    TARGET_PORT="$DGX_PORT"
    ;;
  3)
    say "Goodbye 👋"
    exit 0
    ;;
  *)
    err "Invalid choice. Please run the script again and choose 1–3."
    exit 1
    ;;
esac

echo ""
say "If password is required, your terminal will ask for it now."
say "If it hangs or fails, read the message carefully."

# Try to connect and capture errors
set +e
ssh -p "$TARGET_PORT" "${TARGET_USER}@${TARGET_HOST}"
SSH_EXIT=$?
set -e

echo ""
if [ "$SSH_EXIT" -eq 0 ]; then
  ok "SSH session ended normally ✅"
  exit 0
fi

# Friendly error explanations
case "$SSH_EXIT" in
  255)
    err "SSH failed (code 255).
Possible reasons:
  • Wrong IP/hostname (${TARGET_HOST})
  • Server is offline or blocked by firewall
  • SSH port (${TARGET_PORT}) is closed
  • Username (${TARGET_USER}) is incorrect
Try:
  - Ping the server:   ping ${TARGET_HOST}
  - Check port:        nc -vz ${TARGET_HOST} ${TARGET_PORT}  (if nc is installed)
  - Verify credentials with your provider."
    ;;
  5)
    err "SSH authentication failed (code 5).
Possible reasons:
  • Wrong password
  • Wrong SSH key or key not added on server
  • User (${TARGET_USER}) not allowed to login

Try:
  - Re-type your password carefully
  - If using keys, ensure your PUBLIC key is in ~/.ssh/authorized_keys on server
  - Check server's /var/log/auth.log (if you have access)."
    ;;
  *)
    err "SSH exited with code ${SSH_EXIT}.
Please read the SSH error message above for more details."
    ;;
esac

