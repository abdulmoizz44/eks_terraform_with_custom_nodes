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

echo "WARNING: This will destroy the entire EKS cluster and all resources!"
echo "Are you sure you want to continue? (yes/no)"
read -r confirmation

if [ "$confirmation" != "yes" ]; then
    echo "Destruction cancelled."
    exit 0
fi

echo "Starting EKS cluster destruction..."

echo "Step 1: Destroying Terraform resources..."
cd terraform
terraform destroy -var-file="terraform.tfvars" -auto-approve

echo "Destruction completed successfully!"
echo "All resources have been removed."
