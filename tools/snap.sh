#!/bin/zsh
set -e
cd "$(dirname "$0")/.."
APP=build/Build/Products/Debug/Freepass.app/Contents/MacOS/Freepass
OUT=${1:-/tmp/Freepass-shots}
INNER=~/Library/Containers/com.onmyway133.Freepass/Data/tmp/shots
rm -rf "$OUT" "$INNER"; mkdir -p "$OUT"
for mode in Light Dark; do
    pkill -x Freepass 2>/dev/null || true
    defaults delete com.onmyway133.Freepass NSWindow\ Frame\ main 2>/dev/null || true
    args=(-FreepassDemo YES -FreepassSnapshotDir "$INNER" -ApplePersistenceIgnoreState YES)
    [[ $mode == Dark ]] && args+=(-NSRequiresAquaSystemAppearance NO -FreepassAppearance dark) || args+=(-FreepassAppearance light)
    "$APP" "${args[@]}" 2>/dev/null | grep SNAPSHOT || true
done
/bin/cp "$INNER"/*.png "$OUT"/
ls "$OUT"
