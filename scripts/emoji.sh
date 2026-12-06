#!/usr/bin/env bash
#
# emoji — quick Wofi emoji & symbol picker (copies selection to clipboard)
#
set -euo pipefail

choice="$(cat <<'EOF' | wofi --dmenu --prompt 'Emoji' --width 360 --height 360
🔥 fire
🚀 rocket
✨ sparkles
✅ check
❌ cross
⚠️ warning
💡 idea
🎉 party
❤️ heart
👍 thumbs up
👎 thumbs down
😂 laugh
😎 cool
🤔 thinking
👀 eyes
🙏 thanks
💻 laptop
🎮 gaming
🎧 headphones
🔒 lock
⚡ lightning
🛠️ tools
📌 pin
📝 memo
EOF
)" || exit 0

emoji="${choice%% *}"
[ -n "$emoji" ] || exit 0
printf '%s' "$emoji" | wl-copy
notify-send -u low "Emoji copied" "$emoji"
