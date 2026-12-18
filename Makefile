SHELL := /bin/bash
SHELL_FILES := setup.sh lib/common.sh $(wildcard provision/shell/*.sh)
ANSIBLE_DIR := provision/ansible
ANSIBLE := ANSIBLE_CONFIG=$(ANSIBLE_DIR)/ansible.cfg

.PHONY: help setup check upgrade dotfiles lint lint-shell lint-zsh lint-ansible deps

help: ## Show this help
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  %-14s %s\n", $$1, $$2}'

setup: ## Run the full provisioning
	./setup.sh

check: ## Dry-run the playbook (no changes)
	$(ANSIBLE) ansible-playbook -i $(ANSIBLE_DIR)/inventory.ini $(ANSIBLE_DIR)/playbook.yml --check --diff

upgrade: ## Install missing packages and upgrade everything
	./setup.sh --only playbook --upgrade

dotfiles: ## Link dotfiles into $$HOME
	./setup.sh --only dotfiles

deps: ## Install lint tools
	brew install shellcheck ansible-lint

lint: lint-shell lint-zsh lint-ansible ## Run all linters

lint-shell:
	shellcheck -x $(SHELL_FILES)

lint-zsh:
	zsh -n dotfiles/.zprofile dotfiles/.zshrc

# ansible-lint ships its own ansible-core, so point it at wherever community.general lives.
lint-ansible:
	ansible-galaxy collection install -r $(ANSIBLE_DIR)/requirements.yml >/dev/null
	cd $(ANSIBLE_DIR) && ANSIBLE_COLLECTIONS_PATH="$$(ansible-galaxy collection list community.general --format json 2>/dev/null | jq -r 'keys[0] | rtrimstr("/ansible_collections")')" ansible-lint playbook.yml
	$(ANSIBLE) ansible-playbook -i $(ANSIBLE_DIR)/inventory.ini $(ANSIBLE_DIR)/playbook.yml --syntax-check
