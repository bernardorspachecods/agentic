#!/usr/bin/env bash
# Enforces that views never name a style: fonts, colors, opacities and numeric spacing, sizes and
# radii live in the DesignSystem files. The logic lives in check-style.py; see its docstring.
exec python3 -B "$(dirname "$0")/check-style.py" "$@"
