#!/usr/bin/env bash
set -euo pipefail

# Skip if not a git repo
if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "[sync] no git repo; skipping"; exit 0; fi

branch="$(git symbolic-ref --short HEAD 2>/dev/null || echo "")"
remote="$(git remote 2>/dev/null | grep -x origin || true)"
if [[ -z "$branch" || -z "$remote" ]]; then
  echo "[sync] no branch or no origin; skipping"; exit 0; fi

clean() { git diff --quiet && git diff --cached --quiet; }

case "${1:-pre}" in
  pre)
    if ! clean; then echo "[sync] local changes present; commit or stash before syncing"; exit 3; fi
    git fetch -q origin || { echo "[sync] fetch failed; continuing without sync"; exit 0; }
    read -r behind ahead <<<"$(git rev-list --left-right --count "origin/$branch...HEAD")"
    if [[ "$behind" -gt 0 && "$ahead" -eq 0 ]]; then
      git pull --ff-only; echo "[sync] fast-forwarded from origin/$branch"
    elif [[ "$behind" -gt 0 && "$ahead" -gt 0 ]]; then
      echo "[sync] diverged from origin/$branch; resolve before running"; exit 2
    else
      echo "[sync] up to date with origin/$branch"
    fi
    ;;
  post)
    git push -q origin "$branch" && echo "[sync] pushed to origin/$branch" || echo "[sync] push failed; will try later"
    ;;
  status)
    git fetch -q origin || true
    read -r behind ahead <<<"$(git rev-list --left-right --count "origin/$branch...HEAD")"
    if ! clean; then dirty="dirty"; else dirty="clean"; fi
    echo "[sync] branch=$branch ahead=$ahead behind=$behind state=$dirty"
    ;;
  *) echo "usage: ./foxsync.sh [pre|post|status]"; exit 1;;
esac
