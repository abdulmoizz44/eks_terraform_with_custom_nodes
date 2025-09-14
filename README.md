# EKS Cluster with Custom Managed Nodes

This repository provides a complete infrastructure-as-code solution for deploying an Amazon EKS cluster with custom managed node groups using Terraform and Ansible.

## Architecture

The solution creates:

- **VPC** with public and private subnets across multiple AZs
- **EKS Cluster** with managed node groups
- **AWS Load Balancer Controller** for ingress management
- **Cluster Autoscaler** for automatic node scaling
- **Metrics Server** for resource monitoring
- **Prometheus & Grafana** for observability
- **NGINX Ingress Controller** for traffic routing
- **cert-manager** for SSL certificate management

## Prerequisites

- AWS CLI configured with appropriate permissions
- Terraform >= 1.0
- Ansible >= 6.0
- kubectl
- Python 3.8+
- SSH key pair for node access

## Quick Start

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd Terraform_EKS_custom_Nodes
   ```

2. **Configure environment variables**
   ```bash
   cp env.example .env
   # Edit .env with your AWS credentials and configuration
   ```

3. **Deploy the infrastructure**
   ```bash
   make deploy
   ```

4. **Access your cluster**
   ```bash
   kubectl get nodes
   kubectl get pods --all-namespaces
   ```

## Configuration

### Environment Variables

Copy `env.example` to `.env` and configure:

- `AWS_ACCESS_KEY_ID`: Your AWS access key
- `AWS_SECRET_ACCESS_KEY`: Your AWS secret key
- `AWS_DEFAULT_REGION`: AWS region (default: us-west-2)
- `TF_VAR_project_name`: Project name for resource naming
- `TF_VAR_environment`: Environment (dev/staging/prod)
- `TF_VAR_ssh_public_key`: Your SSH public key

### Terraform Variables

Edit `terraform/terraform.tfvars` to customize:

- Cluster version
- Node instance types
- Node group sizing
- VPC CIDR blocks
- Feature toggles

## Directory Structure

```
├── terraform/                 # Terraform infrastructure code
│   ├── main.tf               # Main Terraform configuration
│   ├── variables.tf          # Variable definitions
│   ├── vpc.tf                # VPC and networking
│   ├── eks.tf                # EKS cluster and node groups
│   ├── addons.tf             # EKS add-ons and IAM roles
│   ├── outputs.tf            # Output values
│   ├── policies/             # IAM policy files
│   └── terraform.tfvars.example
├── ansible/                  # Ansible configuration
│   ├── ansible.cfg           # Ansible configuration
│   ├── inventory/            # Host inventory
│   ├── group_vars/           # Group variables
│   ├── playbooks/            # Ansible playbooks
│   ├── roles/                # Ansible roles
│   └── scripts/              # Utility scripts
├── scripts/                  # Deployment scripts
├── requirements.txt          # Python dependencies
├── Makefile                  # Build automation
└── README.md                 # This file
```

## Available Commands

- `make init` - Initialize Terraform
- `make plan` - Plan Terraform deployment
- `make apply` - Apply Terraform configuration
- `make destroy` - Destroy all resources
- `make ansible-setup` - Run Ansible node setup
- `make ansible-configure` - Configure cluster components
- `make deploy` - Full deployment (Terraform + Ansible)
- `make clean` - Clean up temporary files

## Monitoring & Observability

The deployment includes:

- **Prometheus** for metrics collection
- **Grafana** for visualization (admin/admin123)
- **Node Exporter** for node metrics
- **kube-state-metrics** for Kubernetes metrics
- **Alertmanager** for alerting

Access Grafana at: `http://grafana.<cluster-name>.local`
Access Prometheus at: `http://prometheus.<cluster-name>.local`

## Security Features

- Private subnets for worker nodes
- IAM roles for service accounts (IRSA)
- Security groups with least privilege
- Network ACLs for additional security
- SSL/TLS termination with cert-manager

## Scaling

The cluster includes:

- **Cluster Autoscaler** for automatic node scaling
- **Horizontal Pod Autoscaler** support
- **Vertical Pod Autoscaler** ready
- Configurable node group sizing

## Troubleshooting

### Common Issues

1. **Terraform state lock**
   ```bash
   terraform force-unlock <lock-id>
   ```

2. **Ansible connection issues**
   ```bash
   ansible all -i inventory/hosts.yml -m ping
   ```

3. **kubectl access issues**
   ```bash
   aws eks update-kubeconfig --region <region> --name <cluster-name>
   ```

### Logs

- EKS cluster logs: CloudWatch Logs
- Node logs: `/var/log/` on worker nodes
- Application logs: `kubectl logs <pod-name>`

## Cost Optimization

- Use spot instances for non-critical workloads
- Configure appropriate node group sizing
- Enable cluster autoscaling
- Use GP3 storage for better price/performance
- Monitor resource usage with Prometheus/Grafana

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test thoroughly
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For issues and questions:
- Create an issue in the repository
- Check the troubleshooting section
- Review AWS EKS documentation