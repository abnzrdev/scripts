#!/bin/bash
export DISPLAY=:0

# If already running, just focus it
if pgrep -f "ayugram-desktop" > /dev/null; then
  flatpak run com.ayugram.desktop &
  exit 0
fi

REASON=$(zenity --entry --title="Opening Ayugram" --text="Why are you opening Telegram?" --entry-text="")

if [ -z "$REASON" ]; then
  exit 0
fi

echo "$(date '+%Y-%m-%d %H:%M') — $REASON" >> ~/telegram-log.txt

flatpak run com.ayugram.desktop &

# Auto-kill after 1 hour (3600 seconds)
(sleep 3600 && pkill -9 -f "ayugram-desktop") &
