#!/bin/zsh
set -e
cd "$(dirname "$0")/.."
APP=build/Build/Products/Debug/Freepass.app
OUT=${1:-build/screenshots}
mkdir -p "$OUT/shadow"
LOG=$(mktemp)
trap 'rm -f "$LOG"' EXIT
for mode in light dark; do
    : >| "$LOG"
    open -n --stdout "$LOG" "$APP" --args -FreepassDemo YES -FreepassScenes YES \
        -FreepassAppearance $mode -privacy.hideFromCapture NO -appearance.unlockAnimation NO \
        -AppleAccentColor 4 -AppleHighlightColor "0.698039 0.843137 1.000000 Blue" \
        -ApplePersistenceIgnoreState YES
    seen=0
    waited=0
    pid=
    while [[ -z $pid ]] || kill -0 "$pid" 2>/dev/null; do
        line=$(sed -n "$((seen + 1))p" "$LOG")
        if [[ $line != SCENE* ]]; then
            waited=$((waited + 1))
            (( waited < 200 )) || { echo "No page showed up in 20 seconds" >&2; exit 1; }
            (( waited % 20 )) || open "$APP"
            sleep 0.1
            continue
        fi
        waited=0
        seen=$((seen + 1))
        read -r _ name window pid <<< "$line"
        screencapture -x -o -l "$window" "$OUT/$name-$mode.png" &
        flat=$!
        screencapture -x -l "$window" "$OUT/shadow/$name-$mode.png"
        wait $flat
        echo "$OUT/$name-$mode.png"
        kill -USR1 "$pid"
    done
done
