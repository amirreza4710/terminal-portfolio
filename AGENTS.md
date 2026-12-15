# Agent and Contributor Guidelines

## Local Setup

This repository hosts a static GitHub Pages site with **zero external runtime
dependencies**. All packages in `package.json` are development-only
(`devDependencies`) used for formatting, linting, and pre-commit hooks.

Install development tools and activate the Husky pre-commit hook:

```bash
npm ci
```

Running `npm ci` executes the `prepare` script (`husky`), which configures Git
to run `.husky/pre-commit` automatically on staged files.

## Verification Commands

Run the full quality gate locally before opening a pull request (matches
`.github/workflows/lint.yml`):

```bash
npm run check
```

Individual checks:

- `npm run format:check` — verify formatting with Prettier across HTML,
  embedded CSS/JS, Markdown, JSON, and YAML
- `npm run lint:js` — lint inline `<script>` blocks in `index.html` and
  `portfolio.html` plus `.mjs` scripts with ESLint (`--max-warnings=0`)
- `npm run lint:html` — validate `index.html` and `portfolio.html` with
  HTMLHint
- `npm run lint:md` — validate Markdown files with `markdownlint-cli2`
- `npm run lint:bytes` — reject forbidden `\x08` control bytes in tracked text
  files

To auto-format files with Prettier:

```bash
npm run format
```

## Guardrails

- Keep zero runtime `dependencies` in `package.json`; the deployed static site
  must remain dependency-free.
- Do not disable lint rules, add inline lint suppressions, or bypass
  `.husky/pre-commit` with `--no-verify`.
