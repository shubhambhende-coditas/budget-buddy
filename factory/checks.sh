#!/usr/bin/env bash
# The repo's checks. Exit 0 only when the branch is fit to review.
set -euo pipefail

echo "== install"
uv pip install -q -r requirements.txt

echo "== test"
uv run python -m pytest tests/ -q
