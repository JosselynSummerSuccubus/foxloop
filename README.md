# foxloop

Local, timestamped I/O loop for a persona-tuned Ollama model.

**What it does**
- Reads \`Ellie-Input.txt\`
- Snapshots to \`Ellie-Input-<HHMMSSMMDDYYYY>.txt\`
- Optionally prepends \`context-prepend.txt\` to form \`Ellie-Combined-<stamp>.txt\`
- Runs local model via \`ELLIE_CMD\` (e.g., \`/usr/local/bin/ollama run ellie\`)
- Writes \`Ellie-Output-<stamp>.txt\`, recreates blank \`Ellie-Input.txt\`
- Commits artifacts if inside a Git repo
- Appends a JSON line to \`runs.jsonl\` for auditing

**Timestamp format**: \`HHMMSSMMDDYYYY\` (24h, month, day, year). Not epoch seconds.

**Quick start**
1) \`set -x ELLIE_CMD "/usr/local/bin/ollama run ellie"\`
2) \`printf '%s\n' 'Hello Ellie' > Ellie-Input.txt && ./foxloop.sh\`
3) \`tail -n 1 runs.jsonl\`

## File roles and timestamp (source of truth)

**Timestamp format**: `HHMMSSMMDDYYYY` (24-hour time, then month, day, year). This is **not** epoch time.

**Filenames**
- `Ellie-Input-<stamp>.txt` — timestamped snapshot of `Ellie-Input.txt`
- `Ellie-Combined-<stamp>.txt` — combined prompt (context-prepend + snapshot)
- `Ellie-Output-<stamp>.txt` — model output

**Local only**: strictly on-device unless you explicitly add remote access.

**Example**: for 23:54:17 on Nov 03, 2025 → stamp = `23541711032025` → `Ellie-Combined-23541711032025.txt`
