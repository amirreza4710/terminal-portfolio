#!/usr/bin/env bash
set -euo pipefail

# Reject disallowed C0/DEL control bytes (including \x08 backspace) in text
# files, and reject broken single-backtick code fences in Markdown files.

if [ "$#" -eq 0 ]; then
    exit 0
fi

status=0

for file in "$@"; do
    if [ ! -f "$file" ]; then
        continue
    fi

    # Check for disallowed control bytes: 0x00-0x08, 0x0B, 0x0C, 0x0E-0x1F, 0x7F
    # (allows 0x09 TAB, 0x0A LF, 0x0D CR).
    if LC_ALL=C grep -nP '[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]' "$file" >/dev/null 2>&1; then
        echo "ERROR: Disallowed control byte(s) found in $file:" >&2
        LC_ALL=C grep -nP '[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]' "$file" | sed 's/^/  line /' >&2
        status=1
    fi

    # For Markdown files, reject broken single-backtick code fence lines
    # (e.g., "`bash" or standalone "`" on its own line).
    case "$file" in
        *.md)
            if awk '
                /^`([^`]|$)/ {
                    if ($0 !~ /^`[^`]+`/) {
                        printf "  line %d: %s\n", NR, $0
                        found = 1
                    }
                }
                END { exit(found ? 0 : 1) }
            ' "$file" >/tmp/check_fence_hits.$$ 2>/dev/null; then
                echo "ERROR: Broken single-backtick code fence found in $file:" >&2
                cat /tmp/check_fence_hits.$$ >&2
                status=1
            fi
            rm -f /tmp/check_fence_hits.$$
            ;;
    esac
done

exit "$status"
