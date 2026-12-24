.PHONY: deploy bootstrap infrastructure ansible \
        destroy destroy-bootstrap destroy-all \
        init-bootstrap init-infrastructure \
		lint setup-hooks

# --- Infrastructure commands ---

# Default deployment sequence
deploy: bootstrap infrastructure ansible

# Terraform bootstrap
bootstrap:
	cd terraform/bootstrap && terraform init && terraform apply

# Main infrastructure
infrastructure:
	cd terraform/infrastructure && terraform init && terraform apply

# Ansible configuration
ansible:
	cd ansible && ansible-playbook playbook.yml --ask-vault-pass

# Initialize Terraform independently
init-bootstrap:
	cd terraform/bootstrap && terraform init

init-infrastructure:
	cd terraform/infrastructure && terraform init

# Destroy main infrastructure
destroy:
	cd terraform/infrastructure && terraform destroy

# Destroy bootstrap resources
destroy-bootstrap:
	cd terraform/bootstrap && terraform destroy

# Destroy everything in dependency order
destroy-all: destroy destroy-bootstrap

# --- Code commands ---

lint:
	./scripts/lint.sh $(ARGS)

format:
	./scripts/format.sh $(ARGS)

setup:
	./scripts/setup.sh $(ARGS)

hooks:
	./scripts/install-hooks.sh
