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
    ctrl_count=$(LC_ALL=C tr -cd '\000-\010\013\014\016-\037\177' < "$file" | wc -c)
    if [ "$ctrl_count" -gt 0 ]; then
        echo "ERROR: Disallowed control byte(s) found in $file:" >&2
        ctrl_lines=$(LC_ALL=C awk '
            /[\001-\010\013\014\016-\037\177]/ {
                printf "  line %d\n", NR
            }
        ' "$file")
        if [ -n "$ctrl_lines" ]; then
            printf '%s\n' "$ctrl_lines" >&2
        else
            echo "  (contains NUL or non-printable control byte(s))" >&2
        fi
        status=1
    fi

    # For Markdown files, reject broken single-backtick code fence lines
    # (e.g., "`bash" or standalone "`" on its own line).
    case "$file" in
        *.md)
            fence_hits=$(awk '
                /^`([^`]|$)/ {
                    if ($0 !~ /^`[^`]+`/) {
                        printf "  line %d: %s\n", NR, $0
                    }
                }
            ' "$file")
            if [ -n "$fence_hits" ]; then
                echo "ERROR: Broken single-backtick code fence found in $file:" >&2
                printf '%s\n' "$fence_hits" >&2
                status=1
            fi
            ;;
    esac
done

exit "$status"
