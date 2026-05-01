#!/bin/bash

# ============================================
#   🗄️  STORAGE MANAGER - Your Disk's Best Friend
#   Save your disk before it saves nothing 😅
# ============================================

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
RESET='\033[0m'

separator() {
    echo -e "${CYAN}══════════════════════════════════════════════${RESET}"
}

header() {
    echo ""
    separator
    echo -e "  ${BOLD}$1${RESET}"
    separator
}

pause() {
    echo ""
    read -p "  Press ENTER to continue..." _
    clear
}

# ── MENU ──────────────────────────────────────
show_menu() {
    clear
    echo ""
    separator
    echo -e "  ${BOLD}🗄️  STORAGE MANAGER${RESET}"
    echo -e "  Hello ${BOLD}$(whoami)${RESET}! Let's fix your disk situation 🔧"
    separator
    echo ""
    echo -e "  ${YELLOW}1)${RESET} 📊  Quick disk overview (how bad is it?)"
    echo -e "  ${YELLOW}2)${RESET} 🐘  Find large files & folders (> 2GB)"
    echo -e "  ${YELLOW}3)${RESET} 🐳  Docker cleanup (the usual suspect)"
    echo -e "  ${YELLOW}4)${RESET} 🦙  Check & remove Ollama models"
    echo -e "  ${YELLOW}5)${RESET} 🧹  Clean common junk (cache, pip, apt)"
    echo -e "  ${YELLOW}6)${RESET} 💾  Check & mount external drive"
    echo -e "  ${YELLOW}7)${RESET} 🔥  FULL CLEANUP (do everything above)"
    echo -e "  ${YELLOW}0)${RESET} 👋  Exit"
    echo ""
    read -p "  Choose an option: " choice
    handle_menu "$choice"
}

# ── 1. DISK OVERVIEW ──────────────────────────
disk_overview() {
    header "📊 Disk Overview — The Moment of Truth"

    echo ""
    echo -e "  ${BOLD}Overall disk usage:${RESET}"
    df -h | grep -v "tmpfs\|loop\|udev" | awk 'NR==1 || /\/$/ || /\/mnt/ || /\/datasets/ || /\/media/'

    echo ""
    echo -e "  ${BOLD}Top 10 largest folders in your home:${RESET}"
    du -h --max-depth=2 "$HOME" 2>/dev/null | sort -hr | head -10

    USAGE=$(df / | awk 'NR==2 {print $5}' | tr -d '%')
    echo ""
    if [ "$USAGE" -ge 95 ]; then
        echo -e "  ${RED}🚨 DANGER: Disk is ${USAGE}% full! Fix this NOW or things will break!${RESET}"
    elif [ "$USAGE" -ge 80 ]; then
        echo -e "  ${YELLOW}⚠️  WARNING: Disk is ${USAGE}% full. Time to clean up.${RESET}"
    else
        echo -e "  ${GREEN}✅ Disk is ${USAGE}% full. Looking good!${RESET}"
    fi
}

# ── 2. FIND LARGE FILES ───────────────────────
find_large_files() {
    header "🐘 Large Files & Folders (> 2GB)"

    SEARCH_DIR="${1:-$HOME}"
    echo -e "  Searching in: ${BOLD}$SEARCH_DIR${RESET}"
    echo -e "  ${YELLOW}(This may take a moment... go grab some coffee ☕)${RESET}"
    echo ""

    echo -e "  ${BOLD}📁 Large DIRECTORIES:${RESET}"
    du -h --max-depth=4 "$SEARCH_DIR" 2>/dev/null \
        | awk '$1 ~ /G/ && $1+0 >= 2' \
        | sort -hr \
        | head -20

    echo ""
    echo -e "  ${BOLD}📄 Large FILES:${RESET}"
    find "$SEARCH_DIR" -type f -size +2G -exec du -h {} + 2>/dev/null | sort -hr | head -20

    echo ""
    echo -e "  ${YELLOW}💡 Tip: To delete a file, run: rm /path/to/file${RESET}"
}

# ── 3. DOCKER CLEANUP ─────────────────────────
docker_cleanup() {
    header "🐳 Docker Cleanup — The 37GB Monster"

    if ! command -v docker &>/dev/null; then
        echo -e "  ${YELLOW}Docker is not installed here. Nothing to do!${RESET}"
        return
    fi

    echo -e "  ${BOLD}Current Docker disk usage:${RESET}"
    docker system df
    echo ""

    echo -e "  ${BOLD}Running containers:${RESET}"
    docker ps --format "  🟢 {{.Names}} ({{.Status}})"
    echo ""

    CONTAINERS=$(docker ps -aq)
    IMAGES=$(docker images -q)
    VOLUMES=$(docker volume ls -q)

    if [ -z "$CONTAINERS" ] && [ -z "$IMAGES" ] && [ -z "$VOLUMES" ]; then
        echo -e "  ${GREEN}✅ Docker is already clean! Nothing to remove.${RESET}"
        return
    fi

    echo -e "  ${RED}⚠️  This will STOP and REMOVE all containers, images, and volumes.${RESET}"
    echo -e "  ${YELLOW}Only do this if you don't need any of them running right now!${RESET}"
    echo ""
    read -p "  Are you sure? This is not reversible! (y/N): " confirm

    if [[ "$confirm" != "y" && "$confirm" != "Y" ]]; then
        echo -e "  ${GREEN}Smart choice. Nothing was deleted. 😌${RESET}"
        return
    fi

    echo ""
    echo -e "  🛑 Stopping containers..."
    docker stop $CONTAINERS 2>/dev/null && echo -e "  ${GREEN}✅ Stopped${RESET}" || echo -e "  Already stopped."

    echo -e "  🗑️  Removing containers..."
    docker rm $CONTAINERS 2>/dev/null && echo -e "  ${GREEN}✅ Removed${RESET}" || echo -e "  None to remove."

    echo -e "  🖼️  Removing images..."
    docker rmi $IMAGES 2>/dev/null && echo -e "  ${GREEN}✅ Removed${RESET}" || echo -e "  None to remove."

    echo -e "  📦 Removing volumes..."
    docker volume prune -f && echo -e "  ${GREEN}✅ Volumes pruned${RESET}"

    echo -e "  🧹 Final deep clean..."
    docker system prune -a -f --volumes

    echo ""
    echo -e "  ${GREEN}🎉 Docker is squeaky clean!${RESET}"
    echo -e "  ${BOLD}Disk after Docker cleanup:${RESET}"
    df -h /
}

# ── 4. OLLAMA CLEANUP ─────────────────────────
ollama_cleanup() {
    header "🦙 Ollama Models — Chunky But Deletable"

    if ! command -v ollama &>/dev/null; then
        echo -e "  ${YELLOW}Ollama is not installed here.${RESET}"
        OLLAMA_DIR="$HOME/.ollama"
        if [ -d "$OLLAMA_DIR" ]; then
            SIZE=$(du -sh "$OLLAMA_DIR" 2>/dev/null | cut -f1)
            echo -e "  But leftover files found at ${BOLD}$OLLAMA_DIR${RESET} (${RED}$SIZE${RESET})"
            read -p "  Delete leftover Ollama folder? (y/N): " confirm
            [[ "$confirm" == "y" || "$confirm" == "Y" ]] && rm -rf "$OLLAMA_DIR" && echo -e "  ${GREEN}✅ Deleted!${RESET}"
        fi
        return
    fi

    echo -e "  ${BOLD}Your Ollama models:${RESET}"
    ollama list
    echo ""

    OLLAMA_SIZE=$(du -sh ~/.ollama 2>/dev/null | cut -f1)
    echo -e "  Total Ollama size: ${RED}${BOLD}$OLLAMA_SIZE${RESET}"
    echo ""

    echo -e "  Options:"
    echo -e "  ${YELLOW}1)${RESET} Remove a specific model"
    echo -e "  ${YELLOW}2)${RESET} Remove ALL Ollama models (keep app)"
    echo -e "  ${YELLOW}3)${RESET} Wipe everything Ollama"
    echo -e "  ${YELLOW}0)${RESET} Skip"
    echo ""
    read -p "  Choose: " ollama_choice

    case $ollama_choice in
        1)
            read -p "  Model name to remove: " model_name
            ollama rm "$model_name" && echo -e "  ${GREEN}✅ Removed $model_name${RESET}"
            ;;
        2)
            rm -rf ~/.ollama/models
            echo -e "  ${GREEN}✅ All models removed!${RESET}"
            ;;
        3)
            rm -rf ~/.ollama
            echo -e "  ${GREEN}✅ Ollama completely wiped!${RESET}"
            ;;
        *)
            echo -e "  Skipping Ollama cleanup."
            ;;
    esac
}

# ── 5. GENERAL JUNK CLEANUP ───────────────────
clean_junk() {
    header "🧹 Cleaning Common Junk"

    echo -e "  ${BOLD}Checking cache sizes before cleanup:${RESET}"
    du -sh ~/.cache 2>/dev/null && echo "  ~/.cache"
    pip cache info 2>/dev/null | grep "Package cache" || true

    echo ""
    read -p "  Clean pip cache? (y/N): " c1
    [[ "$c1" == "y" || "$c1" == "Y" ]] && pip cache purge && echo -e "  ${GREEN}✅ pip cache cleared${RESET}"

    read -p "  Clean ~/.cache folder? (y/N): " c2
    [[ "$c2" == "y" || "$c2" == "Y" ]] && rm -rf ~/.cache/* && echo -e "  ${GREEN}✅ ~/.cache cleared${RESET}"

    read -p "  Clean apt cache? (needs sudo) (y/N): " c3
    [[ "$c3" == "y" || "$c3" == "Y" ]] && sudo apt clean && echo -e "  ${GREEN}✅ apt cache cleared${RESET}"

    read -p "  Empty trash? (y/N): " c4
    [[ "$c4" == "y" || "$c4" == "Y" ]] && rm -rf ~/.local/share/Trash/* && echo -e "  ${GREEN}✅ Trash emptied${RESET}"

    echo ""
    echo -e "  ${BOLD}Disk after cleanup:${RESET}"
    df -h /
}

# ── 6. EXTERNAL DRIVE ─────────────────────────
external_drive() {
    header "💾 External Drive Manager"

    echo -e "  ${BOLD}All connected drives:${RESET}"
    lsblk -o NAME,SIZE,TYPE,MOUNTPOINT | grep -v loop
    echo ""

    echo -e "  ${BOLD}Already mounted drives:${RESET}"
    df -h | grep -v "tmpfs\|loop\|udev\|efivarfs"
    echo ""

    echo -e "  Options:"
    echo -e "  ${YELLOW}1)${RESET} Mount a drive"
    echo -e "  ${YELLOW}2)${RESET} Unmount a drive"
    echo -e "  ${YELLOW}0)${RESET} Skip"
    echo ""
    read -p "  Choose: " ext_choice

    case $ext_choice in
        1)
            echo ""
            echo -e "  ${YELLOW}💡 Look at the lsblk output above and find your drive (e.g. sdb1, nvme0n1p3)${RESET}"
            read -p "  Enter device name (e.g. sdb1): " dev_name
            read -p "  Mount point (default: /mnt/external): " mount_pt
            mount_pt="${mount_pt:-/mnt/external}"
            sudo mkdir -p "$mount_pt"
            sudo mount "/dev/$dev_name" "$mount_pt"
            if mountpoint -q "$mount_pt"; then
                echo -e "  ${GREEN}✅ Mounted /dev/$dev_name at $mount_pt${RESET}"
                df -h "$mount_pt"
            else
                echo -e "  ${RED}❌ Mount failed. Check device name with lsblk.${RESET}"
            fi
            ;;
        2)
            read -p "  Mount point to unmount: " umount_pt
            sudo umount "$umount_pt" && echo -e "  ${GREEN}✅ Unmounted $umount_pt${RESET}"
            ;;
        *)
            echo "  Skipping."
            ;;
    esac
}

# ── 7. FULL CLEANUP ───────────────────────────
full_cleanup() {
    header "🔥 FULL CLEANUP MODE — Let's Nuke Some Bytes"
    echo -e "  ${YELLOW}Running everything one by one. Buckle up! 🚀${RESET}"
    pause

    disk_overview;    pause
    find_large_files; pause
    docker_cleanup;   pause
    ollama_cleanup;   pause
    clean_junk;       pause

    header "🎉 All Done! Here's your final disk status:"
    df -h | grep -v "tmpfs\|loop\|udev"
    echo ""
    echo -e "  ${GREEN}You're a storage hero now. 🦸${RESET}"
}

# ── ROUTER ────────────────────────────────────
handle_menu() {
    case "$1" in
        1) disk_overview;    pause; show_menu ;;
        2) find_large_files; pause; show_menu ;;
        3) docker_cleanup;   pause; show_menu ;;
        4) ollama_cleanup;   pause; show_menu ;;
        5) clean_junk;       pause; show_menu ;;
        6) external_drive;   pause; show_menu ;;
        7) full_cleanup ;;
        0) echo -e "\n  ${GREEN}👋 Goodbye! May your disk always have space.${RESET}\n"; exit 0 ;;
        *) echo -e "\n  ${RED}Invalid option. Try again!${RESET}"; sleep 1; show_menu ;;
    esac
}

# ── ENTRY POINT ───────────────────────────────
show_menu

