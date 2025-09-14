.PHONY: help init plan apply destroy ansible-setup ansible-configure clean

help:
	@echo "Available targets:"
	@echo "  init          - Initialize Terraform"
	@echo "  plan          - Plan Terraform deployment"
	@echo "  apply         - Apply Terraform configuration"
	@echo "  destroy       - Destroy all resources"
	@echo "  ansible-setup - Run Ansible node setup"
	@echo "  ansible-configure - Configure cluster components"
	@echo "  deploy        - Full deployment (Terraform + Ansible)"
	@echo "  clean         - Clean up temporary files"

init:
	cd terraform && terraform init

plan:
	cd terraform && terraform plan -var-file="terraform.tfvars"

apply:
	cd terraform && terraform apply -var-file="terraform.tfvars"

destroy:
	cd terraform && terraform destroy -var-file="terraform.tfvars"

ansible-setup:
	cd ansible && ansible-playbook -i inventory/hosts.yml playbooks/main.yml

ansible-configure:
	cd ansible && ansible-playbook -i inventory/hosts.yml playbooks/configure-cluster.yml

deploy:
	@chmod +x scripts/deploy.sh
	@./scripts/deploy.sh

clean:
	rm -rf terraform/.terraform
	rm -rf terraform/terraform.tfstate*
	rm -rf terraform/tfplan
	rm -rf ansible/.ansible
	find . -name "*.pyc" -delete
	find . -name "__pycache__" -delete