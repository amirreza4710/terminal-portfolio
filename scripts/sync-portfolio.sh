#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SOURCE_FILE="$REPO_ROOT/index.html"
TARGET_FILE="$REPO_ROOT/portfolio.html"

if [[ "${1:-}" == "--check" ]]; then
    diff -q "$SOURCE_FILE" "$TARGET_FILE"
    echo "OK: index.html and portfolio.html are identical."
    exit 0
fi

cp "$SOURCE_FILE" "$TARGET_FILE"
diff -q "$SOURCE_FILE" "$TARGET_FILE"
echo "Synced index.html -> portfolio.html."
