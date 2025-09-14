#!/bin/bash

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

cd "$PROJECT_ROOT"

if [ ! -f .env ]; then
    echo "Error: .env file not found. Please copy env.example to .env and configure it."
    exit 1
fi

source .env

echo "Starting EKS cluster deployment..."

echo "Step 1: Initializing Terraform..."
cd terraform
terraform init

echo "Step 2: Planning Terraform deployment..."
terraform plan -var-file="terraform.tfvars" -out=tfplan

echo "Step 3: Applying Terraform configuration..."
terraform apply tfplan

echo "Step 4: Getting cluster information..."
CLUSTER_NAME=$(terraform output -raw cluster_id)
AWS_REGION=$(terraform output -raw aws_region)

echo "Step 5: Updating kubeconfig..."
aws eks update-kubeconfig --region "$AWS_REGION" --name "$CLUSTER_NAME"

echo "Step 6: Running Ansible playbooks..."
cd ../ansible

echo "Updating inventory with actual node IPs..."
python3 scripts/update_inventory.py

echo "Running main playbook..."
ansible-playbook -i inventory/hosts.yml playbooks/main.yml

echo "Configuring cluster components..."
ansible-playbook -i inventory/hosts.yml playbooks/configure-cluster.yml

echo "Deployment completed successfully!"
echo "Cluster Name: $CLUSTER_NAME"
echo "Region: $AWS_REGION"
echo ""
echo "To access your cluster:"
echo "kubectl get nodes"
echo "kubectl get pods --all-namespaces"
