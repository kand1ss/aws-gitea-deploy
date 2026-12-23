
.PHONY: deploy bootstrap infrastructure ansible

deploy: bootstrap infrastructure ansible
destroy: infrastructure-destroy bootstrap-destroy 

bootstrap:
	cd terraform/bootstrap && terraform init && terraform apply

bootstrap-destroy:
	cd terraform/bootstrap && terraform init && terraform destroy

infrastructure:
	cd terraform/infrastructure && terraform init && terraform apply

infrastructure-destroy:
	cd terraform/infrastructure && terraform init && terraform destroy

ansible:
	cd ansible && ansible-playbook playbook.yml --ask-vault-pass
