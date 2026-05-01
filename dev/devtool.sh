#!/bin/bash

# ==============================================================================
#  🚀 ULTRA DEVTOOL + APP MANAGER v8.0 🚀
#  Batch Install | Deep Clean | GTD Todo | Pomodoro | GitClone | DevTools
# ==============================================================================

DOWNLOADS_DIR="$HOME/Downloads"
OPT_DIR="/opt"
APP_DIR="$HOME/Applications"
DESKTOP_DIR="$HOME/.local/share/applications"
ICON_DIR="$HOME/.local/share/icons"
TODO_DIR="$HOME/Documents/todo"
BACKUP_DIR="$HOME/Documents/backups"

mkdir -p "$APP_DIR" "$DESKTOP_DIR" "$ICON_DIR" "$TODO_DIR" "$BACKUP_DIR"

BOLD='\033[1m'; RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
BLUE='\033[0;34m'; CYAN='\033[0;36m'; MAGENTA='\033[0;35m'; NC='\033[0m'

GEMINI_API_KEY="${GEMINI_API_KEY:-}"

GITHUB_USER="${GITHUB_USER:-${GIT_USER:-}}"
GITHUB_TOKEN="${GITHUB_TOKEN:-${GIT_TOKEN:-}}"
CLONE_BASE="$HOME/Projects"
mkdir -p "$CLONE_BASE"

POMODORO_LOG="$TODO_DIR/pomodoro_log.csv"
POMODORO_WORK=25
POMODORO_SHORT=5
POMODORO_LONG=15
POMODORO_ROUNDS=4

# ==============================================================================
# DEPENDENCY
# ==============================================================================
open_install_terminal() {
    local PKG="$1"; local CMD="${2:-$1}"
    echo -e "${YELLOW}📦 '$CMD' not found. Opening installer for: $PKG${NC}"
    sleep 1
    local INSTALL_CMD="echo '📦 Installing $PKG...'; sudo apt update -qq && sudo apt install -y $PKG && echo '✅ Done!' || echo '❌ Failed.'; exec bash"
    if command -v gnome-terminal &>/dev/null; then
        gnome-terminal -- bash -c "$INSTALL_CMD" &
    elif command -v xfce4-terminal &>/dev/null; then
        xfce4-terminal -e "bash -c '$INSTALL_CMD'" &
    elif command -v xterm &>/dev/null; then
        xterm -e "bash -c '$INSTALL_CMD'" &
    elif command -v x-terminal-emulator &>/dev/null; then
        x-terminal-emulator -e "bash -c '$INSTALL_CMD'" &
    else
        sudo apt update -qq && sudo apt install -y "$PKG"; return $?
    fi
    echo -e "${CYAN}⏳ Waiting for '$CMD' (max 90s)...${NC}"
    local WAITED=0
    while ! command -v "$CMD" &>/dev/null; do
        sleep 3; WAITED=$((WAITED+3)); echo -ne "${CYAN}.${NC}"
        if [ $WAITED -ge 90 ]; then
            echo -e "\n${RED}❌ Timed out. Run: sudo apt install $PKG${NC}"; return 1
        fi
    done
    echo -e "\n${GREEN}✅ '$CMD' ready!${NC}"; sleep 1
}

check_dep() {
    local CMD="$1"; local PKG="${2:-$1}"
    if ! command -v "$CMD" &>/dev/null; then
        open_install_terminal "$PKG" "$CMD"; return $?
    fi
    return 0
}

# ==============================================================================
# HELPERS
# ==============================================================================
parse_range() {
    local INPUT="$1"; local NUMBERS=()
    IFS=',' read -ra PARTS <<< "$INPUT"
    for PART in "${PARTS[@]}"; do
        if [[ "$PART" =~ ^[0-9]+-[0-9]+$ ]]; then
            START="${PART%-*}"; END="${PART#*-}"
            for ((j=START; j<=END; j++)); do NUMBERS+=("$j"); done
        elif [[ "$PART" =~ ^[0-9]+$ ]]; then NUMBERS+=("$PART"); fi
    done
    echo "${NUMBERS[@]}" | tr ' ' '\n' | sort -n | uniq
}

cleanup() {
    local FILE="$1"
    read -p "🧹 Delete $(basename "$FILE") from Downloads? (y/N): " CONFIRM
    [[ "$CONFIRM" =~ ^[Yy]$ ]] && rm "$FILE" && echo -e "${GREEN}🗑️  Deleted.${NC}"
}

create_desktop_entry() {
    local NAME="$1"; local EXEC="$2"; local ICON="$3"
    cat > "$DESKTOP_DIR/$NAME.desktop" <<EOF
[Desktop Entry]
Name=$NAME
Exec=$EXEC
Icon=$ICON
Type=Application
Terminal=false
Categories=Utility;Development;
Comment=Installed via Ultra Installer
EOF
    chmod +x "$DESKTOP_DIR/$NAME.desktop"
    update-desktop-database "$DESKTOP_DIR" 2>/dev/null
    echo -e "${GREEN}✅ Added to Start Menu: $NAME${NC}"
}

# ==============================================================================
# GTD
# ==============================================================================
render_tasks() {
    local FILE="$1"; local line_num=1
    while IFS= read -r line; do
        if [[ "$line" == *"[DONE]"* ]];      then echo -e "  ${GREEN}[$line_num] ✅ $line${NC}"
        elif [[ "$line" == \[NEXT\]* ]];     then echo -e "  ${CYAN}[$line_num] 🎯 ${line#\[NEXT\] }${NC}"
        elif [[ "$line" == \[PROJECT\]* ]];  then echo -e "  ${BLUE}[$line_num] 📁 ${line#\[PROJECT\] }${NC}"
        elif [[ "$line" == \[SOMEDAY\]* ]];  then echo -e "  ${YELLOW}[$line_num] 🤔 ${line#\[SOMEDAY\] }${NC}"
        elif [[ "$line" == \[REVIEW\]* ]];   then echo -e "  ${MAGENTA}[$line_num] 📋 ${line#\[REVIEW\] }${NC}"
        elif [[ "$line" == \[INBOX\]* ]];    then echo -e "  ${NC}[$line_num] 📥 ${line#\[INBOX\] }${NC}"
        elif [[ "$line" == "!"* ]];          then echo -e "  ${RED}[$line_num] 🔴 ${line:1}${NC}"
        else echo -e "  ${NC}[$line_num] 📥 $line${NC}"; fi
        ((line_num++))
    done < "$FILE"
}

add_gtd_task() {
    local FILE="$1"
    echo -e "${CYAN}➕ Category:${NC}"
    echo -e "  [1] 📥 Inbox  [2] 🎯 Next  [3] 📁 Project  [4] 🤔 Someday  [5] 📋 Review  [q] Cancel"
    read -p "  > " CAT_PICK
    local PREFIX=""
    case "$CAT_PICK" in
        1|"") PREFIX="[INBOX]" ;; 2) PREFIX="[NEXT]" ;; 3) PREFIX="[PROJECT]" ;;
        4) PREFIX="[SOMEDAY]"  ;; 5) PREFIX="[REVIEW]" ;; q) return ;;
        *) PREFIX="[INBOX]" ;;
    esac
    echo -e "${CYAN}  Type tasks (q to finish):${NC}"
    while true; do
        read -p "  Task: " TASK
        [[ "$TASK" == "q" || "$TASK" == "Q" ]] && break
        [[ -z "$TASK" ]] && continue
        echo "$PREFIX $TASK" >> "$FILE"
        echo -e "  ${GREEN}✓ Added as $PREFIX${NC}"
    done
}

carryover_tasks() {
    local TODAY_FILE="$1"; local TODAY="$2"
    local PREV_FILE; PREV_FILE=$(ls -r "$TODO_DIR"/*.txt 2>/dev/null | grep -v "$TODAY" | head -n 1)
    [[ -z "$PREV_FILE" ]] && return
    local UNDONE=()
    while IFS= read -r line; do
        [[ "$line" == *"[DONE]"* || -z "$line" ]] && continue
        UNDONE+=("$line")
    done < "$PREV_FILE"
    [[ ${#UNDONE[@]} -eq 0 ]] && return
    clear
    echo -e "${YELLOW}📥 ${#UNDONE[@]} undone tasks from ${BOLD}$(basename "$PREV_FILE")${NC}${YELLOW}:${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    for j in "${!UNDONE[@]}"; do echo -e "  ${BOLD}[$((j+1))]${NC} ${UNDONE[$j]}"; done
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "  [a] Add ALL  [p] Pick  [s] Skip  [q] Ignore"
    read -p "> " CARRY_CHOICE
    case "$CARRY_CHOICE" in
        a) for task in "${UNDONE[@]}"; do echo "$task" >> "$TODAY_FILE"; done
           echo -e "${GREEN}✅ All carried over!${NC}" ;;
        p) read -p "Pick (e.g. 1-3,5): " PICKS
           for IDX in $(parse_range "$PICKS"); do
               local TI=$((IDX-1))
               if [[ -n "${UNDONE[$TI]:-}" ]]; then
                   echo "${UNDONE[$TI]}" >> "$TODAY_FILE"
                   echo -e "  ${GREEN}✓ ${UNDONE[$TI]}${NC}"
               fi
           done; echo -e "${GREEN}✅ Selected tasks carried!${NC}" ;;
        s) return ;;
        *) echo -e "${YELLOW}Skipped.${NC}"; sleep 0.5; return ;;
    esac
    echo ""
    read -p "🗑️  Delete undone from $(basename "$PREV_FILE")? (y/N): " DEL_OLD
    if [[ "$DEL_OLD" =~ ^[Yy]$ ]]; then
        local TMP; TMP=$(mktemp)
        while IFS= read -r line; do
            [[ "$line" == *"[DONE]"* ]] && echo "$line" >> "$TMP"
        done < "$PREV_FILE"
        mv "$TMP" "$PREV_FILE"
        echo -e "${GREEN}✅ Old file cleaned.${NC}"
    fi
    sleep 1
}

filter_by_category() {
    local FILE="$1"; clear
    echo -e "${CYAN}🔎 Filter:${NC}"
    echo -e "  [1] 📥 Inbox  [2] 🎯 Next  [3] 📁 Project  [4] 🤔 Someday  [5] 📋 Review  [6] ✅ Done"
    read -p "> " F
    local TAG=""
    case "$F" in
        1) TAG="INBOX" ;; 2) TAG="NEXT" ;; 3) TAG="PROJECT" ;;
        4) TAG="SOMEDAY" ;; 5) TAG="REVIEW" ;; 6) TAG="DONE" ;; *) return ;;
    esac
    clear; echo -e "${CYAN}[$TAG] tasks:${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    local found=0
    while IFS= read -r line; do
        [[ "$line" == *"[$TAG]"* ]] && echo -e "  $line" && found=1
    done < "$FILE"
    [[ $found -eq 0 ]] && echo -e "  ${YELLOW}No tasks in this category.${NC}"
    echo ""; read -p "Press Enter..."
}

# ==============================================================================
# GEMINI
# ==============================================================================
gemini_tag_tasks() {
    local FILE="$1"
    check_dep "curl" "curl" || return 1
    check_dep "python3" "python3" || return 1
    local TASKS; TASKS=$(cat "$FILE")
    if [[ -z "$GEMINI_API_KEY" ]]; then
        read -p "🤖 Gemini API Key: " GEMINI_API_KEY; export GEMINI_API_KEY
    fi
    echo -e "${CYAN}🤖 Asking Gemini to tag tasks...${NC}"
    local PROMPT="You are a task organizer. For each task below, add a tag like [work], [personal], [health], [learning], [urgent], [social] at the end. Keep the task text the same. Return only the tagged tasks, one per line, no extra text.

Tasks:
$TASKS"
    local RESPONSE; RESPONSE=$(curl -s \
        "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=$GEMINI_API_KEY" \
        -H 'Content-Type: application/json' \
        -d "{\"contents\":[{\"parts\":[{\"text\":$(echo "$PROMPT" | python3 -c 'import json,sys; print(json.dumps(sys.stdin.read()))')}]}]}" 2>/dev/null)
    local TAGGED; TAGGED=$(echo "$RESPONSE" | python3 -c "
import json,sys
try:
    d=json.load(sys.stdin)
    print(d['candidates'][0]['content']['parts'][0]['text'].strip())
except: print('')
" 2>/dev/null)
    if [[ -z "$TAGGED" ]]; then echo -e "${RED}❌ Gemini failed.${NC}"; return 1; fi
    echo "$TAGGED" > "$FILE"
    echo -e "${GREEN}✅ Tasks tagged!${NC}"; sleep 1
}

# ==============================================================================
# GOOGLE CALENDAR
# ==============================================================================
send_to_gcal() {
    local FILE="$1"; local TODAY="$2"
    check_dep "gcalcli" "gcalcli" || return 1
    echo -e "${CYAN}📅 Sending to Google Calendar...${NC}"
    read -p "Start time (HH:MM, default 09:00): " START_TIME
    START_TIME="${START_TIME:-09:00}"
    local count=0
    while IFS= read -r line; do
        [[ "$line" == *"[DONE]"* || -z "$line" ]] && continue
        local TITLE; TITLE=$(echo "$line" | sed 's/\[.*\]//g' | sed 's/^!//' | xargs)
        gcalcli add --title "$TITLE" --when "$TODAY $START_TIME" --duration 30 \
            --calendar "primary" --allday --noprompt 2>/dev/null && ((count++)) || true
    done < "$FILE"
    echo -e "${GREEN}✅ $count tasks sent to GCal!${NC}"; read -p "Press Enter..."
}

# ==============================================================================
# 🍅 POMODORO
# ==============================================================================
pomodoro_init_log() {
    if [ ! -f "$POMODORO_LOG" ]; then
        echo "date,time,task,type,duration_min,completed,interrupted" > "$POMODORO_LOG"
    fi
}

pomodoro_save() {
    local TASK="$1"; local TYPE="$2"; local DURATION="$3"
    local COMPLETED="$4"; local INTERRUPTED="$5"
    echo "$(date +%Y-%m-%d),$(date +%H:%M),\"$TASK\",$TYPE,$DURATION,$COMPLETED,$INTERRUPTED" >> "$POMODORO_LOG"
}

# ── ASCII big digit renderer ──────────────────────────────────────────────────
print_ascii_time() {
    local MINS=$1; local SECS=$2
    local DISPLAY; printf -v DISPLAY "%02d:%02d" "$MINS" "$SECS"

    local D0=("█████" "█   █" "█   █" "█   █" "█████")
    local D1=("  █  " "  █  " "  █  " "  █  " "  █  ")
    local D2=("█████" "    █" "█████" "█    " "█████")
    local D3=("█████" "    █" "█████" "    █" "█████")
    local D4=("█   █" "█   █" "█████" "    █" "    █")
    local D5=("█████" "█    " "█████" "    █" "█████")
    local D6=("█████" "█    " "█████" "█   █" "█████")
    local D7=("█████" "    █" "    █" "    █" "    █")
    local D8=("█████" "█   █" "█████" "█   █" "█████")
    local D9=("█████" "█   █" "█████" "    █" "█████")
    local DC=("     " "  █  " "     " "  █  " "     ")

    local ROWS=("" "" "" "" "")
    local i
    for (( i=0; i<${#DISPLAY}; i++ )); do
        local CHAR="${DISPLAY:$i:1}"
        local CHAR_ROWS
        mapfile -t CHAR_ROWS < <(
            case "$CHAR" in
                0) printf '%s\n' "${D0[@]}" ;; 1) printf '%s\n' "${D1[@]}" ;;
                2) printf '%s\n' "${D2[@]}" ;; 3) printf '%s\n' "${D3[@]}" ;;
                4) printf '%s\n' "${D4[@]}" ;; 5) printf '%s\n' "${D5[@]}" ;;
                6) printf '%s\n' "${D6[@]}" ;; 7) printf '%s\n' "${D7[@]}" ;;
                8) printf '%s\n' "${D8[@]}" ;; 9) printf '%s\n' "${D9[@]}" ;;
                :) printf '%s\n' "${DC[@]}" ;;
            esac
        )
        for row in 0 1 2 3 4; do
            ROWS[$row]+="  ${CHAR_ROWS[$row]}"
        done
    done

    echo ""
    for row in 0 1 2 3 4; do
        echo -e "    ${BOLD}${ROWS[$row]}${NC}"
    done
    echo ""
}

# ── Countdown with ASCII clock ────────────────────────────────────────────────
pomodoro_countdown() {
    local TOTAL_SECS=$1; local LABEL="$2"; local COLOR="$3"
    local START_TIME=$TOTAL_SECS; local INTERRUPTED=false
    if [ -t 0 ]; then old_stty=$(stty -g); stty -echo -icanon min 0 time 0; fi

    while [ $TOTAL_SECS -gt 0 ]; do
        local MINS=$(( TOTAL_SECS / 60 ))
        local SECS=$(( TOTAL_SECS % 60 ))
        local ELAPSED=$(( START_TIME - TOTAL_SECS ))
        local PCT=$(( ELAPSED * 100 / START_TIME ))
        local FILLED=$(( PCT * 30 / 100 ))
        local EMPTY=$(( 30 - FILLED ))
        local BAR_COLOR="$GREEN"
        [[ $PCT -ge 75 ]] && BAR_COLOR="$YELLOW"
        [[ $PCT -ge 90 ]] && BAR_COLOR="$RED"
        local PB=""
        for ((x=0; x<FILLED; x++)); do PB+="█"; done
        for ((x=0; x<EMPTY;  x++)); do PB+="░"; done

        clear
        echo -e "\n  ${COLOR}${BOLD}${LABEL}${NC}\n"
        print_ascii_time "$MINS" "$SECS"
        echo -e "  ${BAR_COLOR}[${PB}]${NC}  ${BOLD}${PCT}%${NC}"
        echo -e "\n  ${YELLOW}p = pause   q = quit${NC}"

        KEY=$(dd bs=1 count=1 2>/dev/null)
        if [[ "$KEY" == "q" ]]; then
            INTERRUPTED=true; break
        elif [[ "$KEY" == "p" ]]; then
            clear
            echo -e "\n  ${YELLOW}${BOLD}⏸  PAUSED — press any key to resume...${NC}\n"
            print_ascii_time "$MINS" "$SECS"
            if [ -t 0 ]; then stty "$old_stty"; fi
            read -s -n1
            if [ -t 0 ]; then stty -echo -icanon min 0 time 0; fi
        fi

        sleep 1
        ((TOTAL_SECS--))
    done

    if [ -t 0 ]; then stty "$old_stty"; fi
    echo ""
    $INTERRUPTED && echo "INTERRUPTED" || echo "DONE"
}

pomodoro_notify() {
    local TITLE="$1"; local MSG="$2"
    command -v notify-send &>/dev/null && \
        notify-send -u normal -t 5000 "$TITLE" "$MSG" 2>/dev/null || true
    command -v paplay &>/dev/null && \
        paplay /usr/share/sounds/freedesktop/stereo/complete.oga 2>/dev/null &
    echo -e "\a"
}

pomodoro_stats() {
    clear
    echo -e "${CYAN}${BOLD}📊 Pomodoro Stats${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    if [ ! -f "$POMODORO_LOG" ] || [ "$(wc -l < "$POMODORO_LOG")" -le 1 ]; then
        echo -e "  ${YELLOW}No sessions logged yet.${NC}"; read -p "Press Enter..."; return
    fi
    local TODAY; TODAY=$(date +%Y-%m-%d)
    echo -e "\n  ${BOLD}📅 Today ($TODAY):${NC}"
    local TW; TW=$(grep "^$TODAY" "$POMODORO_LOG" | grep ",work," | grep ",yes," | wc -l)
    local TM; TM=$(grep "^$TODAY" "$POMODORO_LOG" | grep ",work," | grep ",yes," | \
        awk -F',' '{s+=$5} END {print s+0}')
    local TI; TI=$(grep "^$TODAY" "$POMODORO_LOG" | grep ",work," | grep ",no," | wc -l)
    echo -e "  🍅 Completed: ${GREEN}${BOLD}$TW${NC}  ⏱️  Focus: ${GREEN}${BOLD}${TM}m${NC}  💥 Interrupted: ${RED}$TI${NC}"
    echo -e "\n  ${BOLD}📆 This Week:${NC}"
    local WS; WS=$(date -d "last monday" +%Y-%m-%d 2>/dev/null || date +%Y-%m-%d)
    local WW; WW=$(awk -F',' -v d="$WS" '$1>=d && $4=="work" && $6=="yes"' "$POMODORO_LOG" | wc -l)
    local WM; WM=$(awk -F',' -v d="$WS" '$1>=d && $4=="work" && $6=="yes" {s+=$5} END {print s+0}' \
        "$POMODORO_LOG")
    echo -e "  🍅 Total: ${GREEN}${BOLD}$WW${NC}  ⏱️  Focus: ${GREEN}${BOLD}${WM}m${NC}"
    echo -e "\n  ${BOLD}🏆 Top tasks (all time):${NC}"
    tail -n +2 "$POMODORO_LOG" | grep ",work," | grep ",yes," | \
        awk -F',' '{gsub(/"/, "", $3); print $3}' | sort | uniq -c | sort -rn | head -n 5 | \
        while read -r COUNT TASK; do echo -e "    ${CYAN}${COUNT}x${NC} $TASK"; done
    echo -e "\n  ${BOLD}📋 Last 5 sessions:${NC}"
    tail -n +2 "$POMODORO_LOG" | tail -n 5 | while IFS= read -r line; do echo -e "  $line"; done
    echo -e "\n  ${YELLOW}💡 Full log: $POMODORO_LOG${NC}"; echo ""
    read -p "Press Enter..."
}

pomodoro_settings() {
    clear
    echo -e "${CYAN}${BOLD}⚙️  Pomodoro Settings${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "  🍅 Work: ${GREEN}${POMODORO_WORK}m${NC}  ☕ Short: ${GREEN}${POMODORO_SHORT}m${NC}  🛌 Long: ${GREEN}${POMODORO_LONG}m${NC}  🔄 Rounds: ${GREEN}${POMODORO_ROUNDS}${NC}"
    echo ""
    read -p "  Work  (min) [${POMODORO_WORK}]:  " W
    read -p "  Short (min) [${POMODORO_SHORT}]:  " S
    read -p "  Long  (min) [${POMODORO_LONG}]:  " L
    read -p "  Rounds      [${POMODORO_ROUNDS}]:  " R
    [[ -n "$W" && "$W" =~ ^[0-9]+$ ]] && POMODORO_WORK=$W
    [[ -n "$S" && "$S" =~ ^[0-9]+$ ]] && POMODORO_SHORT=$S
    [[ -n "$L" && "$L" =~ ^[0-9]+$ ]] && POMODORO_LONG=$L
    [[ -n "$R" && "$R" =~ ^[0-9]+$ ]] && POMODORO_ROUNDS=$R
    echo -e "${GREEN}✅ Settings updated!${NC}"; sleep 1
}

pomodoro_run() {
    local TASK="$1"; local ROUND=1; local SESSION_POMODOROS=0
    pomodoro_init_log

    while true; do
        clear
        echo -e "${RED}\n   🍅  POMODORO TIMER\n  ====================\n${NC}"
        echo -e "  ${BOLD}Task:${NC}  ${CYAN}$TASK${NC}"
        echo -e "  ${BOLD}Round:${NC} $ROUND/$POMODORO_ROUNDS  |  ${BOLD}Today:${NC} ${GREEN}$SESSION_POMODOROS 🍅${NC}"
        echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
        echo ""
        read -p "  Enter to start round $ROUND, q to quit: " SK
        [[ "$SK" == "q" ]] && break

        clear
        echo -e "\n  ${RED}${BOLD}🍅 FOCUS — Round $ROUND${NC}\n  ${CYAN}$TASK${NC}\n"
        RESULT=$(pomodoro_countdown $(( POMODORO_WORK * 60 )) "🍅 Work $ROUND/$POMODORO_ROUNDS" "$RED")

        if [[ "$RESULT" == "INTERRUPTED" ]]; then
            echo -e "\n  ${RED}⚠️  Interrupted.${NC}"
            pomodoro_save "$TASK" "work" "$POMODORO_WORK" "no" "yes"
            pomodoro_notify "⚠️ Interrupted" "Session for '$TASK' interrupted."
            read -p "  Continue? (y/N): " CONT
            [[ ! "$CONT" =~ ^[Yy]$ ]] && break
        else
            ((SESSION_POMODOROS++))
            pomodoro_save "$TASK" "work" "$POMODORO_WORK" "yes" "no"
            pomodoro_notify "🍅 Done!" "Round $ROUND complete — take a break!"
            echo -e "\n  ${GREEN}${BOLD}✅ Round $ROUND done! +1 🍅${NC}"

            if (( ROUND % POMODORO_ROUNDS == 0 )); then
                echo -e "\n  ${MAGENTA}${BOLD}🛌 Long break — ${POMODORO_LONG}m${NC}\n"; sleep 1
                BR=$(pomodoro_countdown $(( POMODORO_LONG * 60 )) "🛌 Long Break" "$MAGENTA")
                pomodoro_save "$TASK" "long_break" "$POMODORO_LONG" \
                    "$([[ $BR == DONE ]] && echo yes || echo no)" \
                    "$([[ $BR == INTERRUPTED ]] && echo yes || echo no)"
                pomodoro_notify "☕ Break Over!" "Back to: $TASK"
                ROUND=1
            else
                echo -e "\n  ${GREEN}${BOLD}☕ Short break — ${POMODORO_SHORT}m${NC}\n"; sleep 1
                BR=$(pomodoro_countdown $(( POMODORO_SHORT * 60 )) "☕ Short Break" "$GREEN")
                pomodoro_save "$TASK" "short_break" "$POMODORO_SHORT" \
                    "$([[ $BR == DONE ]] && echo yes || echo no)" \
                    "$([[ $BR == INTERRUPTED ]] && echo yes || echo no)"
                pomodoro_notify "☕ Break Over!" "Round $((ROUND+1)) — back to: $TASK"
                ((ROUND++))
            fi
        fi
    done

    echo -e "\n  ${BOLD}Session done! Total 🍅: ${GREEN}$SESSION_POMODOROS${NC}"
    read -p "  Press Enter..."
}

pomodoro_menu() {
    local TODAY; TODAY=$(date +%Y-%m-%d)
    local TODO_FILE="$TODO_DIR/$TODAY.txt"

    while true; do
        clear
        echo -e "${RED}\n   🍅  POMODORO FOCUS TIMER\n  ==========================\n${NC}"
        echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
        echo -e "  ${CYAN}${BOLD}🎯 Next Actions (today):${NC}"
        declare -a NEXT_TASKS; i=1
        if [ -f "$TODO_FILE" ]; then
            while IFS= read -r line; do
                if [[ "$line" == \[NEXT\]* && "$line" != *"[DONE]"* ]]; then
                    CLEAN="${line#\[NEXT\] }"; NEXT_TASKS[i]="$CLEAN"
                    echo -e "    ${BOLD}[$i]${NC} ${CYAN}$CLEAN${NC}"; ((i++))
                fi
            done < "$TODO_FILE"
        fi
        [[ ${#NEXT_TASKS[@]} -eq 0 ]] && echo -e "    ${YELLOW}No [NEXT] tasks today.${NC}"
        echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
        echo -e "  [1-${#NEXT_TASKS[@]}] 🍅 Start timer  [c] ✏️  Custom task"
        echo -e "  [s] 📊 Stats        [x] ⚙️  Settings   [q] 🔙 Back"
        echo ""; read -p "> " PC
        case "$PC" in
            [0-9]*) [[ -n "${NEXT_TASKS[$PC]:-}" ]] && pomodoro_run "${NEXT_TASKS[$PC]}" \
                        || { echo -e "${RED}Invalid.${NC}"; sleep 0.5; } ;;
            c) read -p "  Task name: " CT; [[ -n "$CT" ]] && pomodoro_run "$CT" ;;
            s) pomodoro_stats ;;
            x) pomodoro_settings ;;
            q) return ;;
            *) echo -e "${RED}Invalid.${NC}"; sleep 0.5 ;;
        esac
    done
}

# ==============================================================================
# 🐙 GITCLONE LAUNCHER
# ==============================================================================
gitclone_launcher() {
    check_dep "curl" "curl" || return
    check_dep "git" "git" || return
    check_dep "python3" "python3" || return

    if [[ -z "$GITHUB_USER" ]]; then
        read -p "👤 GitHub username: " GITHUB_USER
    fi

    echo -e "${CYAN}🔍 Fetching repos for ${BOLD}$GITHUB_USER${NC}${CYAN}...${NC}"

    local RESPONSE
    if [[ -n "$GITHUB_TOKEN" ]]; then
        RESPONSE=$(curl -s \
            -H "Authorization: token $GITHUB_TOKEN" \
            -H "Accept: application/vnd.github+json" \
            "https://api.github.com/user/repos?per_page=100&sort=updated&type=all")
    else
        RESPONSE=$(curl -s \
            -H "Accept: application/vnd.github+json" \
            "https://api.github.com/users/$GITHUB_USER/repos?per_page=100&sort=updated")
    fi

    local REPOS
    REPOS=$(echo "$RESPONSE" | python3 -c "
import json, sys
try:
    data = json.load(sys.stdin)
    for r in data:
        priv = '🔒' if r.get('private') else '🌐'
        lang = r.get('language') or '—'
        updated = r.get('updated_at', '')[:10]
        print(f\"{r['name']}|{r['ssh_url']}|{priv}|{lang}|{updated}\")
except Exception as e:
    print('ERROR:' + str(e))
" 2>/dev/null)

    if [[ -z "$REPOS" || "$REPOS" == ERROR* ]]; then
        echo -e "${RED}❌ Failed to fetch repos. Check username/token.${NC}"
        echo -e "   $REPOS"; read -p "Press Enter..."; return
    fi

    clear
    echo -e "${CYAN}"
    cat << "EOF"
   🐙  GITCLONE LAUNCHER
  ========================
   Clone any repo via SSH
EOF
    echo -e "${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    printf "  ${BOLD}%-4s %-3s %-35s %-12s %s${NC}\n" "NUM" "VIS" "REPO" "LANG" "UPDATED"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

    local i=1
    declare -a REPO_NAMES
    declare -a REPO_URLS
    while IFS='|' read -r NAME URL PRIV LANG UPDATED; do
        REPO_NAMES[i]="$NAME"; REPO_URLS[i]="$URL"
        printf "  ${BOLD}[%d]${NC} %-3s %-35s %-12s %s\n" "$i" "$PRIV" "$NAME" "$LANG" "$UPDATED"
        ((i++))
    done <<< "$REPOS"

    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo ""
    echo -e "  ${BOLD}[n]${NC}  ➕ Create new repo on GitHub"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo ""
    read -p "👉 Pick a repo number, [n] new repo, or [q] quit: " PICK

    # ── Create new repo ────────────────────────────────────────────────────────
    if [[ "$PICK" == "n" ]]; then
        if [[ -z "$GITHUB_TOKEN" ]]; then
            echo -e "${YELLOW}⚠️  Creating repos requires a GitHub token.${NC}"
            read -p "Enter token (or press Enter to open browser): " GITHUB_TOKEN
            if [[ -z "$GITHUB_TOKEN" ]]; then
                xdg-open "https://github.com/new" 2>/dev/null &
                echo -e "${GREEN}✅ Opened github.com/new in browser.${NC}"
                read -p "Press Enter after creating repo..."; return
            fi
            export GITHUB_TOKEN
        fi

        echo ""
        read -p "📛 Repo name: " NEW_REPO_NAME
        [[ -z "$NEW_REPO_NAME" ]] && echo -e "${RED}Cancelled.${NC}" && return

        read -p "📝 Description (optional): " NEW_REPO_DESC

        echo -e "  [1] 🌐 Public  [2] 🔒 Private"
        read -p "  Visibility [1]: " VIS_PICK
        local PRIVATE="false"
        [[ "$VIS_PICK" == "2" ]] && PRIVATE="true"

        read -p "📄 Add README? (Y/n): " ADD_README
        local AUTO_INIT="true"
        [[ "$ADD_README" =~ ^[Nn]$ ]] && AUTO_INIT="false"

        echo -e "${CYAN}🚀 Creating ${BOLD}$NEW_REPO_NAME${NC}${CYAN} on GitHub...${NC}"

        local CREATE_RESPONSE
        CREATE_RESPONSE=$(curl -s \
            -H "Authorization: token $GITHUB_TOKEN" \
            -H "Accept: application/vnd.github+json" \
            -X POST https://api.github.com/user/repos \
            -d "{
                \"name\": \"$NEW_REPO_NAME\",
                \"description\": \"$NEW_REPO_DESC\",
                \"private\": $PRIVATE,
                \"auto_init\": $AUTO_INIT
            }")

        local NEW_SSH_URL
        NEW_SSH_URL=$(echo "$CREATE_RESPONSE" | python3 -c "
import json, sys
try:
    d = json.load(sys.stdin)
    if 'ssh_url' in d:
        print(d['ssh_url'])
    elif 'errors' in d or 'message' in d:
        print('ERROR:' + d.get('message', str(d.get('errors',''))))
    else:
        print('ERROR:unknown')
except:
    print('ERROR:parse failed')
" 2>/dev/null)

        if [[ "$NEW_SSH_URL" == ERROR* ]]; then
            echo -e "${RED}❌ Failed: ${NEW_SSH_URL#ERROR:}${NC}"
            read -p "Press Enter..."; return
        fi

        echo -e "${GREEN}✅ Repo created: $NEW_SSH_URL${NC}"
        local DEST="$CLONE_BASE/$NEW_REPO_NAME"
        echo -e "${CYAN}📦 Cloning to $DEST...${NC}"
        git clone "$NEW_SSH_URL" "$DEST"

        echo -e "\n${GREEN}✅ Ready: ${BOLD}$DEST${NC}\n"
        echo -e "  [1] 💻 VS Code  [2] 🖥️  Terminal  [3] 🚀 Both  [q] Done"
        read -p "> " OPEN_CHOICE
        case "$OPEN_CHOICE" in
            1) check_dep "code" "code" && code "$DEST"; echo -e "${GREEN}🚀 Opened in VS Code!${NC}" ;;
            2) echo "cd \"$DEST\"" > /tmp/gitclone_cd.sh ;;
            3) check_dep "code" "code" && code "$DEST"; echo "cd \"$DEST\"" > /tmp/gitclone_cd.sh ;;
            *) echo -e "${GREEN}✅ Project at: $DEST${NC}" ;;
        esac
        read -p "Press Enter..."; return
    fi

    # ── Normal pick ────────────────────────────────────────────────────────────
    [[ "$PICK" == "q" ]] && return
    if [[ -z "${REPO_NAMES[$PICK]:-}" ]]; then
        echo -e "${RED}❌ Invalid.${NC}"; sleep 1; return
    fi

    local REPO_NAME="${REPO_NAMES[$PICK]}"
    local REPO_URL="${REPO_URLS[$PICK]}"
    local DEST="$CLONE_BASE/$REPO_NAME"

    if [ -d "$DEST" ]; then
        echo -e "${YELLOW}⚠️  Already exists at $DEST${NC}"
        echo -e "  [1] 🔄 Pull + open  [2] 📂 Just open  [3] 🗑️  Delete + re-clone  [q] Cancel"
        read -p "> " ACTION
        case "$ACTION" in
            1) echo -e "${CYAN}🔄 Pulling...${NC}"; git -C "$DEST" pull ;;
            2) ;;
            3) echo -e "${RED}🔥 Deleting...${NC}"; rm -rf "$DEST"
               echo -e "${CYAN}📦 Cloning...${NC}"; git clone "$REPO_URL" "$DEST" ;;
            *) return ;;
        esac
    else
        echo -e "${CYAN}📦 Cloning ${BOLD}$REPO_NAME${NC}${CYAN} via SSH...${NC}"
        git clone "$REPO_URL" "$DEST"
        if [ $? -ne 0 ]; then
            echo -e "${RED}❌ Clone failed. Run: ssh -T git@github.com${NC}"
            read -p "Press Enter..."; return
        fi
    fi

    echo -e "\n${GREEN}✅ Ready: ${BOLD}$DEST${NC}\n"
    echo -e "  [1] 💻 VS Code  [2] 🖥️  Terminal  [3] 🚀 Both  [q] Done"
    read -p "> " OPEN_CHOICE
    case "$OPEN_CHOICE" in
        1) check_dep "code" "code" && code "$DEST"; echo -e "${GREEN}🚀 Opened in VS Code!${NC}" ;;
        2) echo "cd \"$DEST\"" > /tmp/gitclone_cd.sh ;;
        3) check_dep "code" "code" && code "$DEST"; echo "cd \"$DEST\"" > /tmp/gitclone_cd.sh ;;
        *) echo -e "${GREEN}✅ Project at: $DEST${NC}" ;;
    esac
    read -p "Press Enter..."
}

# ==============================================================================
# TODO MANAGER (GTD)
# ==============================================================================
todo_manager() {
    TODAY=$(date +%Y-%m-%d)
    TODO_FILE="$TODO_DIR/$TODAY.txt"
    touch "$TODO_FILE"
    [ ! -s "$TODO_FILE" ] && carryover_tasks "$TODO_FILE" "$TODAY"

    while true; do
        clear
        echo -e "${CYAN}📝 GTD TODO — ${TODAY}${NC}"
        echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
        echo -e "  ${CYAN}🎯 Next${NC}  ${BLUE}📁 Project${NC}  ${YELLOW}🤔 Someday${NC}  ${MAGENTA}📋 Review${NC}  📥 Inbox"
        echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
        if [ -s "$TODO_FILE" ]; then render_tasks "$TODO_FILE"
        else echo -e "  ${YELLOW}(No tasks — press 'a' to add)${NC}"; fi
        echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
        echo -e "  [a] ➕ Add    [d] 🗑️  Delete  [c] ✅ Done  [m] 🔄 Move"
        echo -e "  [f] 🔎 Filter [r] 📥 Carryover           [v] 📅 Past"
        echo -e "  [g] 🤖 Gemini [s] 📅 GCal    [p] 🍅 Pomodoro"
        echo -e "  [q] 🔙 Back"
        echo ""; read -p "> " CHOICE

        case "$CHOICE" in
            a) add_gtd_task "$TODO_FILE" ;;
            d) read -p "Delete (e.g. 1-3,5): " INPUT
               for IDX in $(parse_range "$INPUT" | sort -rn); do
                   sed -i "${IDX}d" "$TODO_FILE"
               done
               echo -e "${GREEN}✅ Deleted!${NC}"; sleep 0.5 ;;
            c) read -p "Mark done (e.g. 1-3,5): " INPUT
               for IDX in $(parse_range "$INPUT" | sort -n); do
                   LINE=$(sed -n "${IDX}p" "$TODO_FILE")
                   if [[ "$LINE" != *"[DONE]"* ]]; then
                       CLEAN=$(echo "$LINE" | sed 's/^\[.*\] //' | sed 's/$/ [DONE]/')
                       sed -i "${IDX}s/.*/$CLEAN/" "$TODO_FILE"
                   fi
               done; echo -e "${GREEN}✅ Done!${NC}"; sleep 0.5 ;;
            m) read -p "Move task #: " TN
               LINE=$(sed -n "${TN}p" "$TODO_FILE")
               CLEAN=$(echo "$LINE" | sed 's/^\[.*\] //')
               echo -e "  [1] 📥 Inbox  [2] 🎯 Next  [3] 📁 Project  [4] 🤔 Someday  [5] 📋 Review"
               read -p "  New category: " NC_PICK
               local NP=""
               case "$NC_PICK" in
                   1) NP="[INBOX]" ;; 2) NP="[NEXT]" ;; 3) NP="[PROJECT]" ;;
                   4) NP="[SOMEDAY]" ;; 5) NP="[REVIEW]" ;; *) continue ;;
               esac
               sed -i "${TN}s/.*/$NP $CLEAN/" "$TODO_FILE"
               echo -e "${GREEN}✅ Moved to $NP${NC}"; sleep 0.5 ;;
            f) filter_by_category "$TODO_FILE" ;;
            r) carryover_tasks "$TODO_FILE" "$TODAY" ;;
            g) gemini_tag_tasks "$TODO_FILE" ;;
            s) send_to_gcal "$TODO_FILE" "$TODAY" ;;
            p) pomodoro_menu ;;
            v)
                clear; echo -e "${CYAN}📅 Past Todos:${NC}"
                echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
                local pi=1; declare -a PAST_FILES
                while IFS= read -r f; do
                    PAST_FILES[pi]="$f"
                    local TOTAL; TOTAL=$(wc -l < "$f")
                    local DONE_COUNT; DONE_COUNT=$(grep -c "\[DONE\]" "$f" 2>/dev/null || echo 0)
                    echo -e "  ${BOLD}[$pi]${NC} $(basename "$f")  ${GREEN}${DONE_COUNT} done${NC}/$TOTAL"
                    ((pi++))
                done < <(ls -r "$TODO_DIR"/*.txt 2>/dev/null | grep -v "$TODAY")
                if [ ${#PAST_FILES[@]} -eq 0 ]; then
                    echo -e "  ${YELLOW}No past files.${NC}"; sleep 1; continue
                fi
                read -p "Select (q to cancel): " PICK
                [[ "$PICK" == "q" ]] && continue
                if [[ -n "${PAST_FILES[$PICK]:-}" ]]; then
                    clear
                    echo -e "${CYAN}📅 $(basename "${PAST_FILES[$PICK]}")${NC}"
                    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
                    render_tasks "${PAST_FILES[$PICK]}"; echo ""
                    read -p "Press Enter..."
                fi ;;
            q) return ;;
            *) echo -e "${RED}Invalid.${NC}"; sleep 0.5 ;;
        esac
    done
}

# ==============================================================================
# INSTALL
# ==============================================================================
install_files() {
    check_dep "curl" "curl" || true
    check_dep "unzip" "unzip" || true
    echo -e "${YELLOW}🔍 Scanning ${DOWNLOADS_DIR}...${NC}"
    local i=1; declare -a FILES
    while IFS= read -r file; do
        FILES[i]="$file"; FILENAME=$(basename "$file")
        if [[ "$FILENAME" == *.deb ]];        then COLOR=$GREEN; ICON="📦"
        elif [[ "$FILENAME" == *.tar.gz ]];   then COLOR=$RED;   ICON="🗜️"
        elif [[ "$FILENAME" == *.AppImage ]]; then COLOR=$BLUE;  ICON="🚀"
        else COLOR=$NC; ICON="📄"; fi
        printf "${BOLD}[%d]${NC} ${COLOR}%s %-30s${NC}\n" "$i" "$ICON" "$FILENAME"
        ((i++))
    done < <(find "$DOWNLOADS_DIR" -maxdepth 1 -type f \
        \( -name "*.deb" -o -name "*.tar.gz" -o -name "*.tgz" \
           -o -name "*.AppImage" -o -name "*.sh" -o -name "*.zip" \) \
        -printf "%T@ %p\n" | sort -rn | head -n 15 | cut -d' ' -f2-)
    if [ ${#FILES[@]} -eq 0 ]; then echo -e "${RED}👻 No files found.${NC}"; return; fi
    echo ""; read -p "👉 Select (e.g. 1-3,5): " SELECTION
    for INDEX in $(parse_range "$SELECTION"); do
        [[ -z "${FILES[$INDEX]}" ]] && continue
        FILE_PATH="${FILES[$INDEX]}"; FILENAME=$(basename "$FILE_PATH")
        APP_NAME="${FILENAME%.*}"; APP_NAME="${APP_NAME%.tar}"
        echo -e "\n${BLUE}🎯 Processing: $FILENAME${NC}"
        case "$FILENAME" in
            *.deb)
                sudo dpkg -i "$FILE_PATH" || sudo apt-get install -f -y
                cleanup "$FILE_PATH" ;;
            *.tar.gz|*.tgz)
                DEST="$OPT_DIR/$APP_NAME"; sudo mkdir -p "$DEST"
                sudo tar -xvf "$FILE_PATH" -C "$DEST" --strip-components=1 > /dev/null
                BIN=$(find "$DEST" -maxdepth 2 -type f -executable | grep -v "\.so" | grep -v "\.sh" | sort | head -n 1)
                [ -z "$BIN" ] && BIN=$(find "$DEST" -maxdepth 2 -type f -name "*.sh" | head -n 1)
                if [ -n "$BIN" ]; then
                    sudo ln -sf "$BIN" "/usr/local/bin/$APP_NAME"
                    ICON_FILE=$(find "$DEST" -maxdepth 3 -type f \
                        \( -name "*.png" -o -name "*.svg" -o -name "*.ico" \) | head -n 1)
                    [ -n "$ICON_FILE" ] && cp "$ICON_FILE" "$ICON_DIR/$APP_NAME.${ICON_FILE##*.}" \
                        && ICON_NAME="$APP_NAME" || ICON_NAME="utilities-terminal"
                    create_desktop_entry "$APP_NAME" "$BIN" "$ICON_NAME"
                fi
                cleanup "$FILE_PATH" ;;
            *.AppImage)
                cp "$FILE_PATH" "$APP_DIR/$FILENAME"; chmod +x "$APP_DIR/$FILENAME"
                create_desktop_entry "$APP_NAME" "$APP_DIR/$FILENAME" "application-x-executable"
                cleanup "$FILE_PATH" ;;
            *.sh) chmod +x "$FILE_PATH"; "$FILE_PATH" ;;
            *.zip)
                check_dep "unzip" "unzip" || continue
                unzip "$FILE_PATH" -d "${FILE_PATH%.*}"; cleanup "$FILE_PATH" ;;
        esac
    done
}

# ==============================================================================
# UNINSTALL
# ==============================================================================
uninstall_app() {
    echo -e "${RED}🗑️  UNINSTALL MODE${NC}"; echo -e "${YELLOW}Scanning...${NC}"
    local i=1; declare -a APPS; declare -a PATHS
    while IFS= read -r app; do
        APPS[i]="$(basename "$app")"; PATHS[i]="$app"
        printf "${BOLD}[%d]${NC} ${RED}%-10s${NC} %s\n" "$i" "OPT" "${APPS[i]}"; ((i++))
    done < <(find "$OPT_DIR" -maxdepth 1 -mindepth 1 -type d | sort)
    while IFS= read -r app; do
        APPS[i]="$(basename "$app")"; PATHS[i]="$app"
        printf "${BOLD}[%d]${NC} ${BLUE}%-10s${NC} %s\n" "$i" "USER" "${APPS[i]}"; ((i++))
    done < <(find "$APP_DIR" -maxdepth 1 -type f -executable | sort)
    [ ${#APPS[@]} -eq 0 ] && echo -e "${RED}👻 No apps found.${NC}" && return
    echo ""; read -p "👉 Select (e.g. 1-3,5): " SELECTION
    for INDEX in $(parse_range "$SELECTION"); do
        [[ -z "${APPS[$INDEX]}" ]] && continue
        APP_NAME="${APPS[$INDEX]}"; APP_PATH="${PATHS[$INDEX]}"
        echo -e "${RED}🔥 Uninstalling: $APP_NAME...${NC}"
        sudo rm -rf "$APP_PATH"
        rm -f "$DESKTOP_DIR/$APP_NAME.desktop"
        [ -f "/usr/local/bin/$APP_NAME" ] && sudo rm "/usr/local/bin/$APP_NAME"
        echo -e "${GREEN}✅ Removed.${NC}"
    done
}

# ==============================================================================
# DEEP CLEAN
# ==============================================================================
deep_clean_app() {
    clear; echo -e "${RED}\n   🧹  DEEP CLEAN MODE\n  ==========================\n${NC}"
    echo -e "${CYAN}Scanning...${NC}"; echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    local i=1
    declare -a DC_APPS; declare -a DC_PATHS; declare -a DC_TYPES
    while IFS= read -r app; do
        DC_APPS[i]="$(basename "$app")"; DC_PATHS[i]="$app"; DC_TYPES[i]="opt"
        printf "  ${BOLD}[%d]${NC} ${RED}%-12s${NC} %s\n" "$i" "[/opt]" "$(basename "$app")"; ((i++))
    done < <(find "$OPT_DIR" -maxdepth 1 -mindepth 1 -type d | sort)
    while IFS= read -r app; do
        DC_APPS[i]="$(basename "${app%.AppImage}")"; DC_PATHS[i]="$app"; DC_TYPES[i]="appimage"
        printf "  ${BOLD}[%d]${NC} ${BLUE}%-12s${NC} %s\n" "$i" "[AppImage]" "$(basename "$app")"; ((i++))
    done < <(find "$APP_DIR" -maxdepth 1 -type f -name "*.AppImage" | sort)
    while IFS= read -r pkg; do
        DC_APPS[i]="$pkg"; DC_PATHS[i]="$pkg"; DC_TYPES[i]="deb"
        printf "  ${BOLD}[%d]${NC} ${YELLOW}%-12s${NC} %s\n" "$i" "[apt/deb]" "$pkg"; ((i++))
    done < <(apt-mark showmanual 2>/dev/null | \
        grep -Ev "^(base|bash|coreutils|grep|sed|awk|curl|wget|git|python3|ubuntu|linux|gcc|make|apt|dpkg|systemd|sudo|tar|gzip|vim|nano)" | sort)
    if [ ${#DC_APPS[@]} -eq 0 ]; then
        echo -e "${RED}👻 Nothing found.${NC}"; read -p "Press Enter..."; return
    fi
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"; echo ""
    read -p "👉 Select (e.g. 1-3,5, q to cancel): " SELECTION
    [[ "$SELECTION" == "q" ]] && return
    for INDEX in $(parse_range "$SELECTION"); do
        [[ -z "${DC_APPS[$INDEX]:-}" ]] && continue
        APP_NAME="${DC_APPS[$INDEX]}"; APP_PATH="${DC_PATHS[$INDEX]}"; APP_TYPE="${DC_TYPES[$INDEX]}"
        clear; echo -e "${RED}⚠️  Deep cleaning: ${BOLD}$APP_NAME${NC}${RED} ($APP_TYPE)${NC}"
        read -p "Confirm? (y/N): " CONFIRM; [[ ! "$CONFIRM" =~ ^[Yy]$ ]] && continue
        echo -e "${RED}🔥 Nuking $APP_NAME...${NC}"
        case "$APP_TYPE" in
            opt)
                sudo rm -rf "$APP_PATH"; sudo rm -f "/usr/local/bin/$APP_NAME"
                rm -f "$DESKTOP_DIR/$APP_NAME.desktop" 2>/dev/null || true
                rm -rf "$HOME/.config/$APP_NAME" "$HOME/.local/share/$APP_NAME" \
                       "$HOME/.local/state/$APP_NAME" "$HOME/.cache/$APP_NAME" 2>/dev/null || true
                sed -i "/$APP_NAME/d" ~/.bashrc 2>/dev/null || true
                echo -e "${GREEN}✅ $APP_NAME removed.${NC}" ;;
            appimage)
                rm -f "$APP_PATH"; rm -f "$DESKTOP_DIR/$APP_NAME.desktop" 2>/dev/null || true
                rm -rf "$HOME/.config/$APP_NAME" "$HOME/.local/share/$APP_NAME" \
                       "$HOME/.cache/$APP_NAME" 2>/dev/null || true
                echo -e "${GREEN}✅ $APP_NAME removed.${NC}" ;;
            deb)
                sudo apt remove --purge "$APP_NAME" -y 2>/dev/null || true
                sudo apt autoremove -y 2>/dev/null || true
                rm -rf "$HOME/.config/$APP_NAME" "$HOME/.local/share/$APP_NAME" \
                       "$HOME/.cache/$APP_NAME" 2>/dev/null || true
                echo -e "${GREEN}✅ $APP_NAME purged.${NC}" ;;
        esac
        echo ""
        echo -e "${BOLD}Reinstall $APP_NAME?${NC}"
        echo -e "  [1] 📦 From Downloads  [2] 🔗 Browser search  [3] 📦 apt install  [q] Skip"
        read -p "> " RC
        case "$RC" in
            1) FOUND=$(find "$DOWNLOADS_DIR" -maxdepth 1 -type f -name "*$APP_NAME*" 2>/dev/null | head -n 1)
               if [[ -n "$FOUND" ]]; then
                   case "$FOUND" in
                       *.deb) sudo dpkg -i "$FOUND" || sudo apt-get install -f -y ;;
                       *.tar.gz|*.tgz)
                           DEST="$OPT_DIR/$APP_NAME"; sudo mkdir -p "$DEST"
                           sudo tar -xvf "$FOUND" -C "$DEST" --strip-components=1 > /dev/null
                           BIN=$(find "$DEST" -maxdepth 2 -type f -executable | grep -v "\.so" | sort | head -n 1)
                           [ -n "$BIN" ] && sudo ln -sf "$BIN" "/usr/local/bin/$APP_NAME" && \
                               create_desktop_entry "$APP_NAME" "$BIN" "utilities-terminal"
                           grep -q "$APP_NAME" ~/.bashrc || \
                               echo "export PATH=\"\$PATH:$DEST/bin\"" >> ~/.bashrc ;;
                       *.AppImage)
                           FNAME=$(basename "$FOUND")
                           cp "$FOUND" "$APP_DIR/$FNAME"; chmod +x "$APP_DIR/$FNAME"
                           create_desktop_entry "$APP_NAME" "$APP_DIR/$FNAME" "application-x-executable" ;;
                   esac
                   cleanup "$FOUND"; echo -e "${GREEN}✅ Reinstalled!${NC}"
               else echo -e "${RED}❌ No file found for '$APP_NAME' in Downloads.${NC}"; fi ;;
            2) xdg-open "https://www.google.com/search?q=${APP_NAME}+download+linux" 2>/dev/null &
               echo -e "${GREEN}✅ Browser opened.${NC}" ;;
            3) sudo apt update -qq && sudo apt install "$APP_NAME" -y && \
               echo -e "${GREEN}✅ Installed!${NC}" || echo -e "${RED}❌ apt failed.${NC}" ;;
            *) echo -e "${YELLOW}Skipped.${NC}" ;;
        esac
        echo ""; read -p "Press Enter..."
    done
    echo -e "\n${BOLD}✨ Deep Clean Complete!${NC}"; read -p "Press Enter..."
}

# ==============================================================================
# DEV TOOLS
# ==============================================================================
port_check() {
    clear; check_dep "lsof" "lsof" || return
    echo -e "${CYAN}🕵️  Open Ports:${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    sudo lsof -i -P -n 2>/dev/null | grep LISTEN | awk '{print $1, $2, $9}' | column -t
    echo ""; read -p "Press Enter..."
}

ssh_manager() {
    clear; echo -e "${CYAN}🔑 SSH Manager${NC}"
    check_dep "ssh" "openssh-client" || return
    if [ ! -f ~/.ssh/config ]; then
        echo -e "${RED}No ~/.ssh/config found.${NC}"; read -p "Press Enter..."; return
    fi
    hosts=($(grep -E "^Host " ~/.ssh/config | awk '{print $2}'))
    for i in "${!hosts[@]}"; do
        echo -e "  ${BOLD}[$((i+1))]${NC} ${GREEN}${hosts[$i]}${NC}"
    done
    read -p "Connect (1-${#hosts[@]}) or q: " NUM
    [[ "$NUM" == "q" ]] && return
    [[ "$NUM" =~ ^[0-9]+$ ]] && [ "$NUM" -le "${#hosts[@]}" ] && ssh "${hosts[$((NUM-1))]}"
}

docker_nuke() {
    check_dep "docker" "docker.io" || return
    echo -e "${RED}🐳 DOCKER NUKE${NC}"
    read -p "Sure? (y/N): " C; [[ ! "$C" =~ ^[Yy]$ ]] && return
    docker stop $(docker ps -aq) 2>/dev/null || true
    docker rm $(docker ps -aq) 2>/dev/null || true
    docker system prune -f
    echo -e "${GREEN}✅ Docker cleaned!${NC}"; read -p "Press Enter..."
}

project_init() {
    check_dep "git" "git" || return
    read -p "Project Name: " NAME
    read -p "Type (react/nextjs/node/python/basic): " TYPE
    mkdir -p "$NAME" && cd "$NAME" || return
    case "$TYPE" in
        react)  check_dep "npx" "nodejs npm" && npx create-react-app . ;;
        nextjs) check_dep "npx" "nodejs npm" && npx create-next-app . ;;
        node)   check_dep "npm" "nodejs npm" && npm init -y && echo "console.log('Hello');" > index.js ;;
        python) check_dep "python3" "python3" && python3 -m venv venv && echo "print('Hello')" > main.py ;;
        *)      echo "# $NAME" > README.md ;;
    esac
    git init
    echo -e "${GREEN}✅ $NAME created!${NC}"; read -p "Press Enter..."
}

system_update() {
    echo -e "${CYAN}🔄 Updating...${NC}"
    sudo apt update && sudo apt upgrade -y && sudo apt autoremove -y
    sudo snap refresh 2>/dev/null || true
    echo -e "${GREEN}✅ Done!${NC}"; read -p "Press Enter..."
}

backup_work() {
    check_dep "tar" "tar" || return
    BACKUP_FILE="$BACKUP_DIR/$(basename "$PWD")_$(date +%Y%m%d_%H%M).tar.gz"
    tar --exclude='node_modules' --exclude='.git' --exclude='__pycache__' -czf "$BACKUP_FILE" .
    echo -e "${GREEN}✅ Backup: $BACKUP_FILE${NC}"; read -p "Press Enter..."
}

find_big_files() {
    du -ah . 2>/dev/null | sort -rh | head -n 20; read -p "Press Enter..."
}

serve_this() {
    check_dep "python3" "python3" || return
    echo -e "${GREEN}🌐 Serving http://localhost:8000${NC}"
    python3 -m http.server 8000
}

screenshot_upload() {
    check_dep "gnome-screenshot" "gnome-screenshot" || return
    check_dep "curl" "curl" || return
    check_dep "xclip" "xclip" || return
    FILE="/tmp/screenshot_$(date +%s).png"
    gnome-screenshot -a -f "$FILE" 2>/dev/null || true
    URL=$(curl -s -F "file=@$FILE" https://0x0.st)
    echo "$URL" | xclip -selection clipboard 2>/dev/null || true
    echo -e "${GREEN}✅ URL: $URL (copied)${NC}"; read -p "Press Enter..."
}

# ==============================================================================
# DIRECT ALIASES
# ==============================================================================
if [[ "${1:-}" == "todo" ]]; then todo_manager; exit 0; fi
if [[ "${1:-}" == "gcl"  ]]; then gitclone_launcher; exit 0; fi

# ==============================================================================
# MAIN MENU
# ==============================================================================
while true; do
    clear
    echo -e "${CYAN}"
    cat << "EOF"
   🚀  ULTRA DEVTOOL + APP MANAGER v8  🚀
  ==========================================
   📦 Install | 🗑️ Uninstall | 🧹 Deep Clean
   🤖 Gemini  | 📅 GCal     | 🍅 Pomodoro
   🐙 GitClone| 🛠️ DevTools
EOF
    echo -e "${NC}"
    echo -e "  ── 📦 APP MANAGER ──────────────────────"
    echo -e "  ${BOLD}[1]${NC}  📦 Batch Install"
    echo -e "  ${BOLD}[2]${NC}  🗑️  Batch Uninstall"
    echo -e "  ${BOLD}[3]${NC}  🧹 Deep Clean + Reinstall"
    echo ""
    echo -e "  ── 🛠️  DEV TOOLS ───────────────────────"
    echo -e "  ${BOLD}[4]${NC}  🕵️  Port Check"
    echo -e "  ${BOLD}[5]${NC}  📝 GTD Todo + AI + Calendar"
    echo -e "  ${BOLD}[6]${NC}  🍅 Pomodoro Focus Timer"
    echo -e "  ${BOLD}[7]${NC}  🐙 GitClone Launcher"
    echo -e "  ${BOLD}[8]${NC}  🔑 SSH Manager"
    echo -e "  ${BOLD}[9]${NC}  🐳 Docker Nuke"
    echo -e "  ${BOLD}[10]${NC} 🚀 Project Init"
    echo -e "  ${BOLD}[11]${NC} 🔄 System Update"
    echo -e "  ${BOLD}[12]${NC} 📂 Backup Folder"
    echo -e "  ${BOLD}[13]${NC} 🔎 Find Big Files"
    echo -e "  ${BOLD}[14]${NC} 🌐 Serve This Folder"
    echo -e "  ${BOLD}[15]${NC} 📸 Screenshot Upload"
    echo ""
    echo -e "  ${BOLD}[q]${NC}  👋 Quit"
    echo ""
    read -p "> " OPTION

    case "$OPTION" in
        1)  install_files ;;
        2)  uninstall_app ;;
        3)  deep_clean_app ;;
        4)  port_check ;;
        5)  todo_manager ;;
        6)  pomodoro_menu ;;
        7)  gitclone_launcher ;;
        8)  ssh_manager ;;
        9)  docker_nuke ;;
        10) project_init ;;
        11) system_update ;;
        12) backup_work ;;
        13) find_big_files ;;
        14) serve_this ;;
        15) screenshot_upload ;;
        q)  echo -e "👋 Bye!"; exit 0 ;;
        *)  echo -e "${RED}Invalid.${NC}"; sleep 0.5 ;;
    esac
done
 
