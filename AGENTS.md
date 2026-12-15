# Agent & Contributor Guidelines

This repository is a static bilingual terminal portfolio with zero runtime
dependencies (`node_modules/` and Python hook environments are not used).
Quality checks run via pinned single-binary native tools orchestrated by
Lefthook.

## Required Native Binaries

Install the pinned versions matching `.github/workflows/lint.yml`
(`lefthook v2.3.3`, `biome 2.6.11`, `rumdl v0.4.2`):

```bash
set -euo pipefail
BIN_DIR="$HOME/.local/bin"
GH="https://github.com"
mkdir -p "$BIN_DIR"

LH_PATH="evilmartians/lefthook/releases/download/v2.3.3"
curl -fsSL "${GH}/${LH_PATH}/lefthook_2.3.3_Linux_x86_64" \
  -o "${BIN_DIR}/lefthook"
chmod +x "${BIN_DIR}/lefthook"

BIOME_PATH="biomejs/biome/releases/download/%40biomejs%2Fbiome%402.6.11"
curl -fsSL "${GH}/${BIOME_PATH}/biome-linux-x64" \
  -o "${BIN_DIR}/biome"
chmod +x "${BIN_DIR}/biome"

RUMDL_PATH="rvben/rumdl/releases/download/v0.4.2"
RUMDL_TGZ="rumdl-v0.4.2-x86_64-unknown-linux-gnu.tar.gz"
curl -fsSL "${GH}/${RUMDL_PATH}/${RUMDL_TGZ}" \
  | tar -xz -C "$BIN_DIR"
chmod +x "${BIN_DIR}/rumdl"

export PATH="$BIN_DIR:$PATH"
```

Verify the installed versions:

```bash
lefthook version
biome --version
rumdl --version
```

## Installing Git Hooks

Install the local pre-commit hook once per clone:

```bash
lefthook install
```

## Running All Checks Locally

Run the exact same suite executed by `.github/workflows/lint.yml`:

```bash
lefthook run pre-commit --all-files
```

This runs the following checks in parallel:

- **Biome** (`biome.json`): formats and lints HTML, embedded CSS, embedded
  JavaScript (including `noUnusedVariables: error`), and JSON files.
- **HTML validation** (`scripts/check-html.sh`): verifies `<!DOCTYPE html>`,
  `<html lang>`, `<meta charset>`, balanced `<script>`/`<style>` tags, and
  unique `id` attributes.
- **Markdown lint** (`rumdl` + `.rumdl.toml`): enforces strict GFM Markdown
  lint rules across `*.md` files.
- **Control-byte & fence check** (`scripts/check-control-bytes.sh`): rejects
  `\x08` and other disallowed control bytes as well as broken single-backtick
  code fences.

## Guardrails

- Do not introduce `node_modules/` or Python virtual environments.
- Do not disable Biome or `rumdl` rules, or ignore `index.html` /
  `portfolio.html`.
- Keep `index.html` and `portfolio.html` formatted with `biome format --write`.
