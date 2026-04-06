.PHONY: help init plan apply destroy ssh-app ssh-monitoring urls clean

# Variables
ENV = dev
TF_DIR = terraform/environments/$(ENV)

help: ## Show this help
	@echo "DevOps Monitoring Lab - Makefile Commands"
	@echo "=========================================="
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}'

init: ## Initialize Terraform
	@echo "Initializing Terraform..."
	cd $(TF_DIR) && terraform init

plan: ## Run Terraform plan
	@echo "Running Terraform plan..."
	cd $(TF_DIR) && terraform plan

apply: ## Apply Terraform changes
	@echo "Applying Terraform changes..."
	cd $(TF_DIR) && terraform apply -auto-approve

destroy: ## Destroy all resources
	@echo "Destroying all resources..."
	cd $(TF_DIR) && terraform destroy -auto-approve

output: ## Show outputs
	cd $(TF_DIR) && terraform output

ssh-app: ## SSH to app server
	@APP_IP=$$(cd $(TF_DIR) && terraform output -raw app_server_public_ip); \
	KEY_PATH=$$(cd $(TF_DIR) && terraform output -raw ssh_private_key_path); \
	ssh -i $$KEY_PATH ubuntu@$$APP_IP

ssh-monitoring: ## SSH to monitoring server
	@MON_IP=$$(cd $(TF_DIR) && terraform output -raw monitoring_server_public_ip); \
	KEY_PATH=$$(cd $(TF_DIR) && terraform output -raw ssh_private_key_path); \
	ssh -i $$KEY_PATH ubuntu@$$MON_IP

urls: ## Show all important URLs
	@cd $(TF_DIR) && terraform output important_notes

status: ## Check services status
	@echo "Checking services..."
	@APP_IP=$$(cd $(TF_DIR) && terraform output -raw app_server_public_ip 2>/dev/null); \
	if [ -n "$$APP_IP" ]; then \
		echo "Application: http://$$APP_IP:5000"; \
		curl -s http://$$APP_IP:5000/health | jq . || echo "Not ready yet"; \
	fi

clean: ## Clean Terraform files
	find . -type d -name ".terraform" -exec rm -rf {} + 2>/dev/null || true
	find . -name "*.tfstate*" -delete
	find . -name ".terraform.lock.hcl" -delete
