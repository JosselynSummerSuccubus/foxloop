.PHONY: run watch last clean-old

# make run MSG="your prompt"
run:
@printf "%s\n" "$(MSG)" > Ellie-Input.txt
@./foxloop.sh

# live-reload on save (requires entr: pacman -S entr)
watch:
@ls Ellie-Input.txt | entr -c ./foxloop.sh

# show the freshest output
last:
@latest=$$(ls -t Ellie-Output-* | head -n 1); echo "Latest: $$latest"; sed -n "1,80p" $$latest

# keep newest 50 of each artifact
clean-old:
@ls -t Ellie-Input-*.txt 2>/dev/null | tail -n +51 | xargs -r rm -f
@ls -t Ellie-Output-*.txt 2>/dev/null | tail -n +51 | xargs -r rm -f
@ls -t Ellie-Combined-*.txt 2>/dev/null | tail -n +51 | xargs -r rm -f
@echo "Cleaned; kept latest 50."

.PHONY: sync-run
sync-run:
	@./foxsync.sh pre || true
	@./foxloop.sh
	@./foxsync.sh post || true
