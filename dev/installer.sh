#!/bin/bash

# ==============================================================================
#  🚀 ULTRA APP MANAGER v5.0 🚀
#  Batch Install/Uninstall with Ranges (1-3) & Lists (1,3,5)! 📦✨
# ==============================================================================

DOWNLOADS_DIR="$HOME/Downloads"
OPT_DIR="/opt"
APP_DIR="$HOME/Applications"
DESKTOP_DIR="$HOME/.local/share/applications"
ICON_DIR="$HOME/.local/share/icons"

mkdir -p "$APP_DIR" "$DESKTOP_DIR" "$ICON_DIR"

BOLD='\033[1m'; GREEN='\033[0;32m'; BLUE='\033[0;34m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; CYAN='\033[0;36m'; NC='\033[0m'

clear
echo -e "${CYAN}"
cat << "EOF"
   ✨   ULTRA APP MANAGER v5   ✨
  ==============================
   📦 Batch Install  🗑️ Batch Uninstall  🧹 Deep Clean
EOF
echo -e "${NC}"

# --- Helper: Parse Range (1-3,5 -> 1 2 3 5) ---
parse_range() {
    local INPUT="$1"
    local NUMBERS=()
    IFS=',' read -ra PARTS <<< "$INPUT"
    for PART in "${PARTS[@]}"; do
        if [[ "$PART" =~ ^[0-9]+-[0-9]+$ ]]; then
            START="${PART%-*}"
            END="${PART#*-}"
            for ((j=START; j<=END; j++)); do NUMBERS+=("$j"); done
        elif [[ "$PART" =~ ^[0-9]+$ ]]; then
            NUMBERS+=("$PART")
        fi
    done
    echo "${NUMBERS[@]}" | tr ' ' '\n' | sort -n | uniq
}

# --- Helper: Cleanup ---
cleanup() {
    local FILE="$1"
    read -p "🧹 Delete $(basename "$FILE") from Downloads? (y/N): " CONFIRM
    if [[ "$CONFIRM" =~ ^[Yy]$ ]]; then rm "$FILE"; echo -e "${GREEN}🗑️  Deleted.${NC}"; fi
}

# --- Helper: Create Desktop Entry ---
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

# --- Uninstall Logic ---
uninstall_app() {
    echo -e "${RED}🗑️  UNINSTALL MODE${NC}"
    echo -e "${YELLOW}Scanning installed apps...${NC}"

    i=1
    declare -a APPS; declare -a PATHS
    while IFS= read -r app; do
        APPS[i]="$(basename "$app")"; PATHS[i]="$app"
        printf "${BOLD}[%d]${NC} ${RED}%-10s${NC} %s\n" "$i" "OPT" "${APPS[i]}"
        ((i++))
    done < <(find "$OPT_DIR" -maxdepth 1 -mindepth 1 -type d | sort)

    while IFS= read -r app; do
        APPS[i]="$(basename "$app")"; PATHS[i]="$app"
        printf "${BOLD}[%d]${NC} ${BLUE}%-10s${NC} %s\n" "$i" "USER" "${APPS[i]}"
        ((i++))
    done < <(find "$APP_DIR" -maxdepth 1 -type f \( -executable -o -name "*.tar.zst" \) | sort)

    if [ ${#APPS[@]} -eq 0 ]; then echo -e "${RED}👻 No managed apps found.${NC}"; return; fi

    echo ""
    read -p "👉 Select apps to uninstall (e.g. 1-3,5): " SELECTION
    SELECTED_INDEXES=$(parse_range "$SELECTION")

    for INDEX in $SELECTED_INDEXES; do
        if [[ -z "${APPS[$INDEX]}" ]]; then continue; fi
        APP_NAME="${APPS[$INDEX]}"; APP_PATH="${PATHS[$INDEX]}"

        echo -e "${RED}🔥 Uninstalling: $APP_NAME...${NC}"
        sudo rm -rf "$APP_PATH"
        rm -f "$DESKTOP_DIR/$APP_NAME.desktop"
        if [ -f "/usr/local/bin/$APP_NAME" ]; then sudo rm "/usr/local/bin/$APP_NAME"; fi
        echo -e "${GREEN}✅ Removed.${NC}"
    done
}

# --- Install Logic ---
install_files() {
    echo -e "${YELLOW}🔍 Scanning ${DOWNLOADS_DIR}...${NC}"
    i=1
    declare -a FILES
    while IFS= read -r file; do
        FILES[i]="$file"
        FILENAME=$(basename "$file")
        if [[ "$FILENAME" == *.deb ]]; then COLOR=$GREEN; ICON="📦"
        elif [[ "$FILENAME" == *.tar.gz ]]; then COLOR=$RED; ICON="🗜️"
        elif [[ "$FILENAME" == *.tar.zst ]]; then COLOR=$YELLOW; ICON="🗜️"
        elif [[ "$FILENAME" == *.AppImage ]]; then COLOR=$BLUE; ICON="🚀"
        else COLOR=$NC; ICON="📄"; fi
        printf "${BOLD}[%d]${NC} ${COLOR}%s %-30s${NC}\n" "$i" "$ICON" "$FILENAME"
        ((i++))
    done < <(find "$DOWNLOADS_DIR" -maxdepth 1 -type f \( -name "*.deb" -o -name "*.tar.gz" -o -name "*.tgz" -o -name "*.tar.zst" -o -name "*.AppImage" -o -name "*.sh" -o -name "*.zip" \) -printf "%T@ %p\n" | sort -rn | head -n 15 | cut -d' ' -f2-)

    if [ ${#FILES[@]} -eq 0 ]; then echo -e "${RED}👻 No files found.${NC}"; return; fi

    echo ""
    read -p "👉 Select files to install (e.g. 1-3,5): " SELECTION
    SELECTED_INDEXES=$(parse_range "$SELECTION")

    for INDEX in $SELECTED_INDEXES; do
        if [[ -z "${FILES[$INDEX]}" ]]; then continue; fi
        FILE_PATH="${FILES[$INDEX]}"
        FILENAME=$(basename "$FILE_PATH")
        APP_NAME="${FILENAME%.*}"; APP_NAME="${APP_NAME%.tar}"; APP_NAME="${APP_NAME%.zst}"

        echo -e "\n${BLUE}🎯 Processing: $FILENAME${NC}"

        case "$FILENAME" in
            *.deb)
                sudo dpkg -i "$FILE_PATH" || sudo apt-get install -f -y
                cleanup "$FILE_PATH"
                ;;
            *.tar.gz|*.tgz)
                DEST="$OPT_DIR/$APP_NAME"
                sudo mkdir -p "$DEST"
                sudo tar -xvf "$FILE_PATH" -C "$DEST" --strip-components=1 > /dev/null

                BIN=$(find "$DEST" -maxdepth 2 -type f -executable | grep -v "\.so" | grep -v "\.sh" | sort | head -n 1)
                if [ -z "$BIN" ]; then BIN=$(find "$DEST" -maxdepth 2 -type f -name "*.sh" | head -n 1); fi

                if [ -n "$BIN" ]; then
                    sudo ln -sf "$BIN" "/usr/local/bin/$APP_NAME"
                    ICON_FILE=$(find "$DEST" -maxdepth 3 -type f \( -name "*.png" -o -name "*.svg" -o -name "*.ico" \) | head -n 1)
                    if [ -n "$ICON_FILE" ]; then cp "$ICON_FILE" "$ICON_DIR/$APP_NAME.${ICON_FILE##*.}"; ICON_NAME="$APP_NAME"; else ICON_NAME="utilities-terminal"; fi
                    create_desktop_entry "$APP_NAME" "$BIN" "$ICON_NAME"
                fi
                cleanup "$FILE_PATH"
                ;;
            *.tar.zst)
                DEST="$OPT_DIR/$APP_NAME"
                sudo mkdir -p "$DEST"
                # zstd must be installed; fall back with a helpful error
                if ! command -v zstd &>/dev/null; then
                    echo -e "${RED}❌ 'zstd' not found. Installing...${NC}"
                    sudo apt-get install -y zstd
                fi
                sudo tar --use-compress-program=unzstd -xvf "$FILE_PATH" -C "$DEST" --strip-components=1 > /dev/null

                BIN=$(find "$DEST" -maxdepth 2 -type f -executable | grep -v "\.so" | grep -v "\.sh" | sort | head -n 1)
                if [ -z "$BIN" ]; then BIN=$(find "$DEST" -maxdepth 2 -type f -name "*.sh" | head -n 1); fi

                if [ -n "$BIN" ]; then
                    sudo ln -sf "$BIN" "/usr/local/bin/$APP_NAME"
                    ICON_FILE=$(find "$DEST" -maxdepth 3 -type f \( -name "*.png" -o -name "*.svg" -o -name "*.ico" \) | head -n 1)
                    if [ -n "$ICON_FILE" ]; then cp "$ICON_FILE" "$ICON_DIR/$APP_NAME.${ICON_FILE##*.}"; ICON_NAME="$APP_NAME"; else ICON_NAME="utilities-terminal"; fi
                    create_desktop_entry "$APP_NAME" "$BIN" "$ICON_NAME"
                fi
                cleanup "$FILE_PATH"
                ;;
            *.AppImage)
                cp "$FILE_PATH" "$APP_DIR/$FILENAME"
                chmod +x "$APP_DIR/$FILENAME"
                create_desktop_entry "$APP_NAME" "$APP_DIR/$FILENAME" "application-x-executable"
                cleanup "$FILE_PATH"
                ;;
            *.sh) chmod +x "$FILE_PATH"; "$FILE_PATH" ;;
            *.zip) unzip "$FILE_PATH" -d "${FILE_PATH%.*}"; cleanup "$FILE_PATH" ;;
        esac
    done
}

# ==============================================================================
# 🧹 DEEP CLEAN + REINSTALL
# ==============================================================================
deep_clean_app() {
    clear
    echo -e "${RED}"
    cat << "EOF"
   🧹  DEEP CLEAN MODE  🧹
  ==========================
   Full nuke + fresh install
EOF
    echo -e "${NC}"

    echo -e "${BOLD}What do you want to deep clean?${NC}"
    echo -e "  [1] 🔵 Neovim (full nuke + reinstall from GitHub)"
    echo -e "  [2] 📦 App from /opt (manual, chosen by you)"
    echo -e "  [3] 🚀 AppImage from ~/Applications"
    echo -e "  [q] 🔙 Back"
    echo ""
    read -p "> " DC_CHOICE
    [[ "$DC_CHOICE" == "q" ]] && return

    # ==================================================================
    # [1] NEOVIM DEEP CLEAN
    # ==================================================================
    if [[ "$DC_CHOICE" == "1" ]]; then
        clear
        echo -e "${RED}⚠️  This will COMPLETELY remove Neovim + all config/plugins.${NC}"
        echo -e "${YELLOW}Folders that will be deleted:${NC}"
        echo -e "  🗑️  ~/.config/nvim"
        echo -e "  🗑️  ~/.local/share/nvim"
        echo -e "  🗑️  ~/.local/state/nvim"
        echo -e "  🗑️  ~/.cache/nvim"
        echo -e "  🗑️  /opt/nvim-linux-x86_64 (if installed from tarball)"
        echo ""
        read -p "Are you sure? (y/N): " CONFIRM
        [[ ! "$CONFIRM" =~ ^[Yy]$ ]] && echo "Cancelled." && return

        echo -e "${RED}🔥 Nuking Neovim...${NC}"

        sudo apt remove --purge neovim -y 2>/dev/null || true
        sudo snap remove nvim 2>/dev/null || true
        sudo rm -f /usr/local/bin/nvim 2>/dev/null || true
        sudo rm -f /usr/bin/nvim 2>/dev/null || true
        sudo rm -rf /opt/nvim-linux-x86_64 2>/dev/null || true
        sudo rm -rf /usr/local/share/nvim 2>/dev/null || true

        rm -rf ~/.config/nvim 2>/dev/null || true
        rm -rf ~/.local/share/nvim 2>/dev/null || true
        rm -rf ~/.local/state/nvim 2>/dev/null || true
        rm -rf ~/.cache/nvim 2>/dev/null || true

        echo -e "${GREEN}✅ Neovim completely removed.${NC}"

        if grep -q "nvim-linux" ~/.bashrc 2>/dev/null; then
            sed -i '/nvim-linux/d' ~/.bashrc
            echo -e "${GREEN}✅ Removed old nvim PATH from ~/.bashrc${NC}"
        fi

        echo ""
        echo -e "${BOLD}Reinstall Neovim now?${NC}"
        echo -e "  [1] ⚡ Latest stable tarball from GitHub ${GREEN}[Recommended]${NC}"
        echo -e "  [2] 📦 apt install neovim (older version)"
        echo -e "  [3] 🔗 Open GitHub releases in browser (manual pick)"
        echo -e "  [q] Skip reinstall"
        read -p "> " REINSTALL_CHOICE

        case "$REINSTALL_CHOICE" in
            1)
                echo -e "${CYAN}⬇️  Downloading latest Neovim from GitHub...${NC}"
                NVIM_URL="https://github.com/neovim/neovim/releases/latest/download/nvim-linux-x86_64.tar.gz"
                NVIM_TAR="/tmp/nvim-linux-x86_64.tar.gz"

                curl -L --progress-bar "$NVIM_URL" -o "$NVIM_TAR"

                echo -e "${CYAN}📦 Extracting to /opt...${NC}"
                sudo rm -rf /opt/nvim-linux-x86_64
                sudo tar -C /opt -xzf "$NVIM_TAR"
                rm "$NVIM_TAR"

                if ! grep -q "nvim-linux-x86_64" ~/.bashrc; then
                    echo 'export PATH="$PATH:/opt/nvim-linux-x86_64/bin"' >> ~/.bashrc
                    echo -e "${GREEN}✅ Added nvim to PATH in ~/.bashrc${NC}"
                fi

                export PATH="$PATH:/opt/nvim-linux-x86_64/bin"

                echo -e "${GREEN}✅ Neovim installed!${NC}"
                echo -e "   Version: $(nvim --version 2>/dev/null | head -n 1 || echo 'Restart terminal to verify')"
                echo -e "${YELLOW}💡 Run: source ~/.bashrc  to refresh PATH${NC}"
                ;;
            2)
                echo -e "${CYAN}📦 Installing via apt...${NC}"
                sudo apt update -qq
                sudo apt install neovim -y
                echo -e "${GREEN}✅ Neovim installed: $(nvim --version | head -n 1)${NC}"
                ;;
            3)
                NVIM_RELEASES="https://github.com/neovim/neovim/releases"
                echo -e "${CYAN}🔗 Opening Neovim releases page...${NC}"
                echo -e "   URL: ${YELLOW}$NVIM_RELEASES${NC}"
                xdg-open "$NVIM_RELEASES" 2>/dev/null &
                echo -e "${GREEN}✅ Browser opened (or copy the URL above).${NC}"
                ;;
            q|*) echo -e "${YELLOW}Skipped reinstall.${NC}" ;;
        esac

    # ==================================================================
    # [2] DEEP CLEAN /opt APP
    # ==================================================================
    elif [[ "$DC_CHOICE" == "2" ]]; then
        clear
        echo -e "${CYAN}📦 Apps in /opt:${NC}"
        echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
        i=1
        declare -a OPT_APPS
        while IFS= read -r app; do
            OPT_APPS[i]="$app"
            echo -e "  ${BOLD}[$i]${NC} $(basename "$app")"
            ((i++))
        done < <(find /opt -maxdepth 1 -mindepth 1 -type d | sort)

        if [ ${#OPT_APPS[@]} -eq 0 ]; then
            echo -e "${RED}No apps found in /opt.${NC}"
            read -p "Press Enter..."; return
        fi

        read -p "Select app to deep clean (q to cancel): " PICK
        [[ "$PICK" == "q" ]] && return
        [[ -z "${OPT_APPS[$PICK]:-}" ]] && echo -e "${RED}Invalid.${NC}" && return

        APP_PATH="${OPT_APPS[$PICK]}"
        APP_NAME=$(basename "$APP_PATH")

        echo -e "${RED}🔥 Deep cleaning $APP_NAME...${NC}"
        sudo rm -rf "$APP_PATH"
        rm -f "$DESKTOP_DIR/$APP_NAME.desktop" 2>/dev/null || true
        sudo rm -f "/usr/local/bin/$APP_NAME" 2>/dev/null || true
        echo -e "${GREEN}✅ $APP_NAME removed from /opt, menu, and PATH.${NC}"

        echo ""
        echo -e "${YELLOW}💡 To reinstall, drop the file in Downloads and use option [1] Batch Install.${NC}"
        read -p "Press Enter..."

    # ==================================================================
    # [3] DEEP CLEAN AppImage
    # ==================================================================
    elif [[ "$DC_CHOICE" == "3" ]]; then
        clear
        echo -e "${CYAN}🚀 AppImages in ~/Applications:${NC}"
        echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
        i=1
        declare -a APPIMAGES
        while IFS= read -r app; do
            APPIMAGES[i]="$app"
            echo -e "  ${BOLD}[$i]${NC} $(basename "$app")"
            ((i++))
        done < <(find "$APP_DIR" -maxdepth 1 -type f -name "*.AppImage" | sort)

        if [ ${#APPIMAGES[@]} -eq 0 ]; then
            echo -e "${RED}No AppImages found.${NC}"
            read -p "Press Enter..."; return
        fi

        read -p "Select AppImage to remove (q to cancel): " PICK
        [[ "$PICK" == "q" ]] && return
        [[ -z "${APPIMAGES[$PICK]:-}" ]] && echo -e "${RED}Invalid.${NC}" && return

        APP_PATH="${APPIMAGES[$PICK]}"
        APP_NAME=$(basename "${APP_PATH%.AppImage}")

        echo -e "${RED}🔥 Removing ${APP_NAME}...${NC}"
        rm -f "$APP_PATH"
        rm -f "$DESKTOP_DIR/$APP_NAME.desktop" 2>/dev/null || true
        echo -e "${GREEN}✅ $APP_NAME removed.${NC}"
        read -p "Press Enter..."
    fi

    echo ""
    echo -e "${BOLD}✨ Deep Clean Complete!${NC}"
    read -p "Press Enter..."
}

# --- Main Menu ---
echo -e "${BOLD}Select Mode:${NC}"
echo -e "[1] 📦 Batch Install"
echo -e "[2] 🗑️  Batch Uninstall"
echo -e "[3] 🧹 Deep Clean + Reinstall"
echo -e "[q] 👋 Quit"
read -p "> " MODE

if [[ "$MODE" == "1" ]]; then install_files; fi
if [[ "$MODE" == "2" ]]; then uninstall_app; fi
if [[ "$MODE" == "3" ]]; then deep_clean_app; fi
echo -e "\n${BOLD}✨ Batch Operation Complete! ✨${NC}"

