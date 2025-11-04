.PHONY: run watch last clean-old latest check sync-run

# make run MSG="..."
run:
	@printf "%s\n" "$$MSG" > Ellie-Input.txt
	@./foxloop.sh

watch:
	@ls Ellie-Input.txt | entr -c ./foxloop.sh

last:
	@latest=$$(ls -t Ellie-Output-* | head -n 1); echo "Latest: $$latest"; sed -n "1,80p" $$latest

clean-old:
	@ls -t Ellie-Input-*.txt 2>/dev/null | tail -n +51 | xargs -r rm -f
	@ls -t Ellie-Output-*.txt 2>/dev/null | tail -n +51 | xargs -r rm -f
	@ls -t Ellie-Combined-*.txt 2>/dev/null | tail -n +51 | xargs -r rm -f
	@echo "Cleaned; kept latest 50."

latest:
	@echo "Latest: Ellie-Output-latest.txt"
	@sed -n "1,120p" Ellie-Output-latest.txt

check:
	@set -euo pipefail; \
	f=$$(readlink -f Ellie-Output-latest.txt || ls -t Ellie-Output-* | head -n 1); \
	echo Checking $$f; \
	! grep -i -w epoch "$$f" || { echo "✗ drift: epoch mentioned"; exit 1; } ; \
	! grep -E "%[A-Za-z]" "$$f" || { echo "✗ drift: strftime tokens found"; exit 1; } ; \
	! grep -E "(\./in|\./out)" "$$f" || { echo "✗ drift: invented ./in or ./out"; exit 1; } ; \
	grep -F "HHMMSSMMDDYYYY" "$$f" >/dev/null || { echo "✗ drift: timestamp pattern not stated"; exit 1; } ; \
	! grep -E "(^|[^0-9])[0-9]{15,}([^0-9]|$$)" "$$f" || { echo "✗ drift: bogus 15+ digit number"; exit 1; } ; \
	echo "✓ check passed"

sync-run:
	@./foxsync.sh pre || true
	@./foxloop.sh
	@./foxsync.sh post || true
