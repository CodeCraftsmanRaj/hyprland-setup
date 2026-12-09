#!/usr/bin/env bash
#
# emoji — quick Rofi emoji & symbol picker (copies selection to clipboard)
#
set -euo pipefail

pkill -x rofi && exit 0 || true

choice="$(cat <<'EOF' | rofi -dmenu -i -p 'Emoji' -theme list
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
