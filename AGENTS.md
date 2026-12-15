# Agent & Contributor Guidelines

Guidance for contributors and AI coding agents working in `terminal-portfolio`.

## Architecture

- Static bilingual (Persian/English) terminal-style portfolio deployed via
  GitHub Pages from `main`.
- **Zero external dependencies**: built purely with HTML5, CSS3, and Vanilla
  JavaScript in `index.html`.
- Do **not** add `package.json`, `node_modules/`, lockfiles, third-party npm
  packages, or Python hook virtual environments.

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

## Running All Checks Locally (CI Parity)

Run both CI validation suites before committing or opening a pull request:

```bash
lefthook run pre-commit --all-files
node scripts/validate.mjs
```

### Lefthook Pre-Commit Suite (`.github/workflows/lint.yml`)

Runs the following checks in parallel:

- **Biome** (`biome.json`): formats and lints HTML, embedded CSS, embedded
  JavaScript (including `noUnusedVariables: error`), JS/MJS, and JSON files.
- **HTML validation** (`scripts/check-html.sh`): verifies `<!DOCTYPE html>`,
  `<html lang>`, `<meta charset>`, balanced `<script>`/`<style>` tags, and
  unique `id` attributes.
- **Markdown lint** (`rumdl` + `.rumdl.toml`): enforces strict GFM Markdown
  lint rules across `*.md` files.
- **Control-byte & fence check** (`scripts/check-control-bytes.sh`): rejects
  `\x08` and other disallowed control bytes as well as broken single-backtick
  code fences.

### Node Validation Suite (`.github/workflows/ci.yml`)

- **Runtime requirement**: Node.js 22+ (built-in Node modules only; works
  identically on Linux, macOS, and Windows).
- **What it validates**:
  1. `index.html` structure: `<!DOCTYPE html>`, balanced `<style>` and
     `<script>` tags, and required DOM IDs (`#terminalOutput`,
     `#terminalInput`, `#langToggle`, `#dock`).
  2. Inline CSS brace balance across `<style>` blocks (ignoring comments and
     strings).
  3. Inline JavaScript syntax across `<script>` blocks via `node --check`.
  4. Repository text files free of stray non-printable control bytes.

## Guardrails

- Do not introduce `node_modules/`, lockfiles, or Python hook environments.
- Do not disable Biome or `rumdl` rules, or ignore `index.html`.
- Do not ignore errors, swallow exceptions, or mask non-zero exit codes in
  `scripts/validate.mjs` or `.github/workflows/`.
- Keep `index.html` and JS/MJS files formatted with `biome format --write`.
