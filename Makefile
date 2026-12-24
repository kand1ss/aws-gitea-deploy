
.PHONY: deploy bootstrap infrastructure ansible

deploy: bootstrap infrastructure ansible

bootstrap:
	cd terraform/bootstrap && terraform init && terraform apply

infrastructure:
	cd terraform/infrastructure && terraform init && terraform apply

ansible:
	cd ansible && ansible-playbook playbook.yml --ask-vault-pass

destroy:
	cd terraform/infrastructure && terraform init && terraform destroy

bootstrap-destroy:
	cd terraform/bootstrap && terraform init && terraform destroy

destroy-all: destroy bootstrap-destroy
