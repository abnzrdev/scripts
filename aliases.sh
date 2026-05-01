# Personal Aliases and Environment Setup
# Source this file in your shell configuration to load all aliases and paths

# Custom script paths - add these to your PATH
export PATH="$HOME/scripts:$HOME/bin:$HOME/.local/bin:$PATH"

# Starship Prompt initialization (optional)
# eval "$(starship init bash)"

# --- SSH Connection Aliases ---
alias sshprod='ssh administrator@89.218.178.215'
alias sshdgx='ssh ubuntu@192.168.8.226 -p 2203'
alias sshlocal='ssh abenezer@192.168.4.1'
alias sshhome='ssh admin@192.168.8.228'

# --- Developer Tools ---
alias install="bash ~/scripts/dev/installer.sh"
alias devtool="bash ~/scripts/dev/devtool.sh"
alias todo="bash ~/scripts/dev/devtool.sh todo"

# --- Free Claude Code Providers ---
alias freecc="bash ~/scripts/ai/freecc.sh"
alias fcc="bash ~/scripts/ai/freecc.sh"
alias ccode="bash ~/scripts/ai/freecc.sh"
alias freecc-ollama="bash ~/scripts/ai/freecc.sh ollama"
alias freecc-nvidia="bash ~/scripts/ai/freecc.sh nvidia"
alias freecc-telegram="bash ~/scripts/ai/freecc.sh telegram"
alias copilot="bash ~/scripts/ai/copilot.sh"

# --- System Utilities ---
alias dclean="bash ~/scripts/system/docker_clean.sh"
alias storage="bash ~/scripts/system/storage_manager.sh"
alias help="bash ~/scripts/system/help.sh"

# --- Network Tools ---
alias sshmenu="bash ~/scripts/network/ssh.sh"
alias tunnel="bash ~/scripts/network/start_tunnel.sh"

# --- Desktop Applications ---
alias ayugram="bash ~/scripts/desktop/launch-ayugram.sh"

# --- Standard LS Aliases ---
alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'

# Alert for long running commands
alias alert='notify-send --urgency=low -i "$([ $? = 0 ] && echo terminal || echo error)" "$(history|tail -n1|sed -e '\''s/^\s*[0-9]\+\s*//;s/[;&|]\s*alert$//'\'')"'
