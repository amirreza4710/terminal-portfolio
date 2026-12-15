#!/usr/bin/env bash
set -euo pipefail

# Lightweight native HTML structural validator (zero Node/Python dependencies).
# Verifies DOCTYPE, <html lang>, <meta charset>, balanced <script>/<style> tags,
# and duplicate id attributes.

if [ "$#" -eq 0 ]; then
    exit 0
fi

status=0

for file in "$@"; do
    if [ ! -f "$file" ]; then
        continue
    fi

    if ! grep -qiE '^[[:space:]]*<!doctype[[:space:]]+html>' "$file"; then
        echo "ERROR: $file is missing a <!DOCTYPE html> declaration." >&2
        status=1
    fi

    if ! grep -qiE '<html[^>]*[[:space:]]lang=' "$file"; then
        echo "ERROR: $file is missing a lang attribute on <html>." >&2
        status=1
    fi

    if ! grep -qiE '<meta[^>]*charset=' "$file"; then
        echo "ERROR: $file is missing a <meta charset=...> declaration." >&2
        status=1
    fi

    if ! awk -v filename="$file" '
        BEGIN {
            in_script = 0
            in_style = 0
            script_open = 0
            script_close = 0
            style_open = 0
            style_close = 0
            err = 0
        }
        {
            line = $0
            lower = tolower(line)

            # Track script/style tag balance
            tmp = lower
            while (match(tmp, /<script([[:space:]>]|$)/)) {
                script_open++
                in_script = 1
                tmp = substr(tmp, RSTART + RLENGTH)
            }
            tmp = lower
            while (match(tmp, /<\/script[[:space:]]*>/)) {
                script_close++
                in_script = 0
                tmp = substr(tmp, RSTART + RLENGTH)
            }

            tmp = lower
            while (match(tmp, /<style([[:space:]>]|$)/)) {
                style_open++
                in_style = 1
                tmp = substr(tmp, RSTART + RLENGTH)
            }
            tmp = lower
            while (match(tmp, /<\/style[[:space:]]*>/)) {
                style_close++
                in_style = 0
                tmp = substr(tmp, RSTART + RLENGTH)
            }

            # Check duplicate id="..." attributes in HTML markup
            if (!in_script && !in_style) {
                scan = line
                while (match(scan, /[[:space:]]id="[^"]+"/)) {
                    attr = substr(scan, RSTART, RLENGTH)
                    sub(/^[[:space:]]+id="/, "", attr)
                    sub(/"$/, "", attr)
                    if (attr in seen_ids) {
                        printf "ERROR: %s:%d: Duplicate id=\"%s\" (first seen at line %d)\n", filename, NR, attr, seen_ids[attr] > "/dev/stderr"
                        err = 1
                    } else {
                        seen_ids[attr] = NR
                    }
                    scan = substr(scan, RSTART + RLENGTH)
                }
            }
        }
        END {
            if (script_open != script_close) {
                printf "ERROR: %s: Unbalanced <script> tags (open=%d, close=%d)\n", filename, script_open, script_close > "/dev/stderr"
                err = 1
            }
            if (style_open != style_close) {
                printf "ERROR: %s: Unbalanced <style> tags (open=%d, close=%d)\n", filename, style_open, style_close > "/dev/stderr"
                err = 1
            }
            exit err
        }
    ' "$file"; then
        status=1
    fi
done

exit "$status"
