#!/usr/bin/env bash
#
# calc — quick Rofi calculator (copies result to clipboard)
#
set -euo pipefail

pkill -x rofi && exit 0 || true

expr="$(rofi -dmenu -p 'Calc' -mesg 'e.g. 2**10, sqrt(144)' -theme list -theme-str 'listview { enabled: false; }' </dev/null)" || exit 0
[ -n "$expr" ] || exit 0

result="$(python3 -c "import math, sys
from math import *
print(eval(sys.argv[1], {'__builtins__': {}}, {k: getattr(math, k) for k in dir(math) if not k.startswith('_')}))" "$expr" 2>&1)" || {
    notify-send -u low "Calc error" "$result"
    exit 1
}

printf '%s' "$result" | wl-copy
notify-send -u low "Calc: $expr" "= $result (copied to clipboard)"
