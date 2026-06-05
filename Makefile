# Decision Ledger — convenience targets. Run `make help`.
LEDGER := ./scripts/ledger.sh

.DEFAULT_GOAL := help
.PHONY: help install new why list audit reindex test

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) \
	  | awk 'BEGIN{FS=":.*?## "}{printf "  \033[1m%-10s\033[0m %s\n", $$1, $$2}'

install: ## Wire the ledger into the current HQ (idempotent)
	@./install.sh

new: ## Record a decision: make new T="title" WHY="reasoning" TAGS="a,b"
	@test -n "$(T)" || { echo "usage: make new T=\"title\" [WHY=\"...\"] [TAGS=\"a,b\"]"; exit 1; }
	@$(LEDGER) new "$(T)" $(if $(WHY),--why "$(WHY)") $(if $(TAGS),--tags "$(TAGS)")

why: ## Explain a decision: make why ID=0002   (or TERM="database")
	@$(LEDGER) why "$(or $(ID),$(TERM))"

list: ## List all decisions
	@$(LEDGER) list

audit: ## Run the integrity audit
	@$(LEDGER) audit

reindex: ## Rebuild INDEX.md from records
	@$(LEDGER) reindex

test: ## Run the test suite
	@./scripts/test.sh
