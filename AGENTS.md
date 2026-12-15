# Agent & Contributor Guidelines

## Single Source of Truth

- `index.html` at the repository root is the sole portfolio HTML file and the GitHub Pages entry point.
- Do **not** recreate or commit `portfolio.html`. All portfolio edits must be made directly in `index.html`.
- Keep the site as zero-dependency static HTML served directly by branch-based GitHub Pages.

## Local Verification

Run the exact check executed by GitHub Actions (`.github/workflows/ci.yml`) before committing or opening a pull request:

```bash
bash scripts/verify-single-source.sh
```

This command verifies that `index.html` exists and is non-empty, and fails if `portfolio.html` is present.
