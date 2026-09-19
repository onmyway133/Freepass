#!/bin/zsh
set -e
cd "$(dirname "$0")/.."
OUT=Freepass/Resources/Emoji.xcassets
BASE=https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets
mkdir -p "$OUT"
[[ -f $OUT/Contents.json ]] || echo '{ "info" : { "author" : "xcode", "version" : 1 } }' > "$OUT/Contents.json"
while IFS='|' read -r name folder; do
    [[ -z $name || $name == \#* ]] && continue
    set_dir="$OUT/$name.imageset"
    [[ -f $set_dir/$name.png ]] && continue
    mkdir -p "$set_dir"
    snake=$(echo "$folder" | tr 'A-Z' 'a-z' | sed 's/ /_/g; s/-/_/g')
    enc=${folder// /%20}
    if ! curl -sfL -o "$set_dir/$name.png" "$BASE/$enc/3D/${snake}_3d.png"; then
        curl -sfL -o "$set_dir/$name.png" "$BASE/$enc/Default/3D/${snake}_3d_default.png" \
            || { echo "missing: $folder"; rm -rf "$set_dir"; continue; }
    fi
    sips -Z 128 "$set_dir/$name.png" >/dev/null
    cat > "$set_dir/Contents.json" <<JSON
{
  "images" : [ { "filename" : "$name.png", "idiom" : "universal" } ],
  "info" : { "author" : "xcode", "version" : 1 },
  "properties" : { "preserves-vector-representation" : false }
}
JSON
done < tools/emoji.txt
ls "$OUT" | grep -c imageset
