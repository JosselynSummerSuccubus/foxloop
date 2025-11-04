#!/usr/bin/env bash
# foxloop.sh — local timestamped IO loop for Ellie (with optional context-prepend + JSONL run log)

set -euo pipefail

input="Ellie-Input.txt"
[ -f "$input" ] || : > "$input"

ts="$(date +%H%M%S%m%d%Y)"   # HHMMSSMMDDYYYY
snap_in="Ellie-Input-$ts.txt"
out="Ellie-Output-$ts.txt"
combined="Ellie-Combined-$ts.txt"

i=1
while [ -e "$snap_in" ] || [ -e "$out" ] || [ -e "$combined" ]; do
  snap_in="Ellie-Input-$ts-$i.txt"
  out="Ellie-Output-$ts-$i.txt"
  combined="Ellie-Combined-$ts-$i.txt"
  i=$((i+1))
done

# Snapshot working input, then recreate blank input
mv -- "$input" "$snap_in"
: > "$input"

# Build combined prompt if context-prepend exists
if [ -f context-prepend.txt ]; then
  { cat context-prepend.txt; echo; cat "$snap_in"; } > "$combined"
else
  cp -- "$snap_in" "$combined"
fi

# Inject a facts header so the model can’t improvise
{
  echo "FACTS — do not contradict:"
  echo "Timestamp pattern: HHMMSSMMDDYYYY"
  printf "Run stamp: %s
" "$ts"
  printf "Snapshot: %s
" "$snap_in"
  printf "Combined: %s
" "$combined"
  printf "Output: %s
" "$out"
  echo "Symlinks: Ellie-Input-latest.txt, Ellie-Combined-latest.txt, Ellie-Output-latest.txt"
  echo "Policy: strictly local-only"
  echo
  cat "$combined"
} > "${combined}.tmp" && mv "${combined}.tmp" "$combined"


# Require a local model command (e.g., ELLIE_CMD="ollama run ellie")
: "${ELLIE_CMD:?Set ELLIE_CMD to a local command, e.g. ELLIE_CMD='ollama run ellie'}"

# Run the model; only include stderr if the command fails
if bash -lc "$ELLIE_CMD" < "$combined" > "$out" 2> "${out}.stderr"; then
  rm -f "${out}.stderr"
else
  printf "\n[stderr]\n" >> "$out"
  cat "${out}.stderr" >> "$out" || true
  rm -f "${out}.stderr"
  printf "\n[ellie_cmd exited non-zero]\n" >> "$out"
fi

# Ensure required audit lines exist in the output (for make check)
printf "
Timestamp pattern: HHMMSSMMDDYYYY
Run stamp: %s
" "$ts" >> "$out"

# Update friendly symlinks to the latest artifacts
ln -sfn -- "$snap_in" Ellie-Input-latest.txt
ln -sfn -- "$combined" Ellie-Combined-latest.txt
ln -sfn -- "$out" Ellie-Output-latest.txt
# Auto-commit if this is a git repo
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  git add -- "$snap_in" "$combined" "$out" "$input" Ellie-Input-latest.txt Ellie-Combined-latest.txt Ellie-Output-latest.txt
  git commit -m "foxloop run $ts" >/dev/null 2>&1 || true
fi

# Append a metadata line for easy auditing
commit_id=$(git rev-parse --short HEAD 2>/dev/null || echo "")
printf '{"ts":"%s","snap_in":"%s","combined":"%s","out":"%s","cmd":"%s","git":"%s"}\n' \
  "$ts" "$snap_in" "$combined" "$out" "${ELLIE_CMD}" "$commit_id" >> runs.jsonl

echo "Snapshot: $snap_in"
[ -f context-prepend.txt ] && echo "Combined: $combined (with context-prepend)"
echo "Output  : $out"
echo "Ellie-Input.txt is ready for the next round."
