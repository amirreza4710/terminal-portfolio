# AGENTS.md — Terminal Portfolio

Guidance for contributors and AI coding agents working in `terminal-portfolio`.

## Architecture

- Static bilingual (Persian/English) terminal-style portfolio deployed via GitHub Pages from `main`.
- **Zero external dependencies**: built purely with HTML5, CSS3, and Vanilla JavaScript in `index.html`.
- Do **not** add `package.json`, `node_modules/`, lockfiles, or third-party npm packages.

## Local Validation (CI Parity)

Run the exact same validation command that GitHub Actions runs before committing or opening a pull request:

```bash
node scripts/validate.mjs
```

- **Runtime requirement**: Node.js 22+ (uses built-in Node modules only; works identically on Linux, macOS, and Windows).
- **What it validates**:
  1. `index.html` structure: `<!DOCTYPE html>` declaration, balanced `<style>` and `<script>` tags, and required DOM IDs (`#terminalOutput`, `#terminalInput`, `#langToggle`, `#dock`).
  2. Inline CSS brace balance across `<style>` blocks (ignoring CSS comments and strings).
  3. Inline JavaScript syntax across `<script>` blocks via `node --check`.
  4. Repository text files (`index.html`, `README.md`, `AGENTS.md`, `.github/workflows/ci.yml`, `scripts/validate.mjs`) free of stray non-printable control bytes (such as raw `0x08` backspace bytes).

## CI Workflow

- `.github/workflows/ci.yml` (`CI` / `Validate`) runs on every `pull_request` targeting `main` and every `push` to `main`.
- Uses least-privilege permissions (`contents: read`), SHA-pinned GitHub Actions, Node 22, and PR concurrency cancellation (`ci-${{ github.ref }}`).
- Do not ignore errors, swallow exceptions, or mask non-zero exit codes in `scripts/validate.mjs` or `.github/workflows/ci.yml`.
