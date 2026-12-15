# Agent & Contributor Guide

This repository is a zero-runtime-dependency static site (`index.html`, `portfolio.html`, and `README.md`). Do not add `package.json`, `package-lock.json`, or `node_modules/` to the working tree.

## Prerequisites

Install the [`pre-commit`](https://pre-commit.com/) CLI (Python 3.10+):

```bash
python -m pip install --upgrade pre-commit
```

## Installing Git Hooks

Install the commit hooks once after cloning so every commit is validated automatically:

```bash
pre-commit install
```

## Running All Checks Locally

Run the exact check suite enforced by `.github/workflows/pre-commit.yml` before pushing:

```bash
pre-commit run --all-files --show-diff-on-failure
```

To validate `.pre-commit-config.yaml` after editing hook definitions:

```bash
pre-commit validate-config
```
