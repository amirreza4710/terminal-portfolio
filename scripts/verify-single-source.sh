#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
INDEX_FILE="${REPO_ROOT}/index.html"
DUPLICATE_FILE="${REPO_ROOT}/portfolio.html"

if [[ -e "${DUPLICATE_FILE}" || -L "${DUPLICATE_FILE}" ]]; then
  echo "ERROR: Duplicate file 'portfolio.html' detected." >&2
  echo "Remediation: Remove 'portfolio.html' (e.g. 'git rm portfolio.html') and apply all site updates to 'index.html', which is the single source of truth." >&2
  exit 1
fi

if [[ ! -f "${INDEX_FILE}" ]]; then
  echo "ERROR: Required file 'index.html' is missing." >&2
  echo "Remediation: Restore 'index.html' at the repository root as the single source of truth for GitHub Pages." >&2
  exit 1
fi

if [[ ! -s "${INDEX_FILE}" ]]; then
  echo "ERROR: Required file 'index.html' is empty." >&2
  echo "Remediation: Ensure 'index.html' contains the portfolio site markup." >&2
  exit 1
fi

echo "OK: Single-source verification passed (index.html is present and non-empty; portfolio.html does not exist)."
