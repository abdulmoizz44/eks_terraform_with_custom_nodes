# Deployment Guide

This guide provides detailed instructions for deploying the EKS cluster infrastructure.

## Prerequisites

### AWS Account Setup

1. **Create AWS Account**
   - Sign up for AWS account
   - Enable billing alerts
   - Set up MFA for root account

2. **Create IAM User**
   ```bash
   aws iam create-user --user-name eks-admin
   aws iam attach-user-policy --user-name eks-admin --policy-arn arn:aws:iam::aws:policy/AdministratorAccess
   aws iam create-access-key --user-name eks-admin
   ```

3. **Configure AWS CLI**
   ```bash
   aws configure
   # Enter your access key, secret key, region, and output format
   ```

### Local Environment Setup

1. **Install Required Tools**
   ```bash
   # Install Terraform
   curl -fsSL https://apt.releases.hashicorp.com/gpg | sudo apt-key add -
   sudo apt-add-repository "deb [arch=amd64] https://apt.releases.hashicorp.com $(lsb_release -cs) main"
   sudo apt-get update && sudo apt-get install terraform

   # Install Ansible
   sudo apt-get install ansible

   # Install kubectl
   curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
   sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl

   # Install Python dependencies
   pip3 install -r requirements.txt
   ```

2. **Generate SSH Key Pair**
   ```bash
   ssh-keygen -t rsa -b 4096 -f ~/.ssh/id_rsa
   ```

## Configuration

### Environment Variables

1. **Copy Environment Template**
   ```bash
   cp env.example .env
   ```

2. **Configure Variables**
   Edit `.env` file with your values:
   ```bash
   AWS_ACCESS_KEY_ID=AKIA***
   AWS_SECRET_ACCESS_KEY=***
   AWS_DEFAULT_REGION=us-west-2
   AWS_ACCOUNT_ID=123456789012

   TF_VAR_project_name=my-eks-cluster
   TF_VAR_environment=dev
   TF_VAR_owner=DevOps Team
   TF_VAR_cluster_version=1.28

   TF_VAR_node_instance_types=["t3.medium","t3.large"]
   TF_VAR_node_desired_size=2
   TF_VAR_node_min_size=1
   TF_VAR_node_max_size=5

   TF_VAR_ssh_public_key=ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABgQC7vbqajDhA...
   ```

### Terraform Variables

1. **Copy Terraform Variables**
   ```bash
   cp terraform/terraform.tfvars.example terraform/terraform.tfvars
   ```

2. **Customize Configuration**
   Edit `terraform/terraform.tfvars`:
   ```hcl
   aws_region = "us-west-2"
   project_name = "my-eks-cluster"
   environment = "dev"
   cluster_version = "1.28"
   
   node_instance_types = ["t3.medium", "t3.large"]
   node_desired_size = 2
   node_min_size = 1
   node_max_size = 5
   
   vpc_cidr = "10.0.0.0/16"
   private_subnet_cidrs = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
   public_subnet_cidrs = ["10.0.101.0/24", "10.0.102.0/24", "10.0.103.0/24"]
   
   enable_irsa = true
   enable_aws_load_balancer_controller = true
   enable_cluster_autoscaler = true
   enable_metrics_server = true
   enable_aws_ebs_csi_driver = true
   
   ssh_public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABgQC7vbqajDhA..."
   ```

## Deployment Steps

### Step 1: Deploy Infrastructure

1. **Initialize Terraform**
   ```bash
   make init
   ```

2. **Plan Deployment**
   ```bash
   make plan
   ```

3. **Apply Configuration**
   ```bash
   make apply
   ```

### Step 2: Configure Cluster

1. **Update kubeconfig**
   ```bash
   aws eks update-kubeconfig --region us-west-2 --name my-eks-cluster-dev
   ```

2. **Verify Cluster Access**
   ```bash
   kubectl get nodes
   kubectl get pods --all-namespaces
   ```

### Step 3: Run Ansible Playbooks

1. **Update Inventory**
   ```bash
   cd ansible
   python3 scripts/update_inventory.py my-eks-cluster-dev us-west-2
   ```

2. **Configure Nodes**
   ```bash
   make ansible-setup
   ```

3. **Install Cluster Components**
   ```bash
   make ansible-configure
   ```

## Verification

### Check Cluster Status

```bash
# Check nodes
kubectl get nodes -o wide

# Check system pods
kubectl get pods --all-namespaces

# Check services
kubectl get services --all-namespaces

# Check ingress
kubectl get ingress --all-namespaces
```

### Access Monitoring

1. **Get Load Balancer URLs**
   ```bash
   kubectl get svc -n monitoring prometheus-grafana
   kubectl get svc -n monitoring prometheus-kube-prometheus-prometheus
   ```

2. **Access Grafana**
   - URL: `http://<load-balancer-url>`
   - Username: `admin`
   - Password: `admin123`

### Test Ingress

1. **Deploy Test Application**
   ```bash
   kubectl create deployment nginx --image=nginx
   kubectl expose deployment nginx --port=80 --type=ClusterIP
   ```

2. **Create Ingress**
   ```yaml
   apiVersion: networking.k8s.io/v1
   kind: Ingress
   metadata:
     name: nginx-ingress
     annotations:
       kubernetes.io/ingress.class: nginx
   spec:
     rules:
     - host: nginx.example.com
       http:
         paths:
         - path: /
           pathType: Prefix
           backend:
             service:
               name: nginx
               port:
                 number: 80
   ```

## Troubleshooting

### Common Issues

1. **Terraform State Lock**
   ```bash
   terraform force-unlock <lock-id>
   ```

2. **Ansible Connection Issues**
   ```bash
   # Test connectivity
   ansible all -i inventory/hosts.yml -m ping
   
   # Check SSH key
   ssh -i ~/.ssh/id_rsa ec2-user@<node-ip>
   ```

3. **kubectl Access Issues**
   ```bash
   # Update kubeconfig
   aws eks update-kubeconfig --region <region> --name <cluster-name>
   
   # Check AWS credentials
   aws sts get-caller-identity
   ```

4. **Node Not Ready**
   ```bash
   # Check node status
   kubectl describe node <node-name>
   
   # Check node logs
   kubectl logs -n kube-system <node-pod>
   ```

### Logs and Debugging

1. **EKS Cluster Logs**
   - CloudWatch Logs: `/aws/eks/<cluster-name>/cluster`

2. **Node Logs**
   ```bash
   # SSH to node
   ssh -i ~/.ssh/id_rsa ec2-user@<node-ip>
   
   # Check kubelet logs
   sudo journalctl -u kubelet -f
   
   # Check container logs
   sudo docker logs <container-id>
   ```

3. **Application Logs**
   ```bash
   # Pod logs
   kubectl logs <pod-name> -n <namespace>
   
   # Previous container logs
   kubectl logs <pod-name> -n <namespace> --previous
   ```

## Cleanup

### Destroy Infrastructure

1. **Remove Applications**
   ```bash
   kubectl delete deployment nginx
   kubectl delete service nginx
   kubectl delete ingress nginx-ingress
   ```

2. **Destroy with Terraform**
   ```bash
   make destroy
   ```

3. **Clean Up Local Files**
   ```bash
   make clean
   ```

## Security Considerations

1. **Network Security**
   - Use private subnets for worker nodes
   - Configure security groups with least privilege
   - Enable VPC Flow Logs

2. **Access Control**
   - Use IAM roles for service accounts
   - Enable RBAC in Kubernetes
   - Use least privilege IAM policies

3. **Data Protection**
   - Enable EBS encryption
   - Use AWS KMS for key management
   - Enable S3 bucket encryption

4. **Monitoring**
   - Enable CloudTrail
   - Set up GuardDuty
   - Monitor with CloudWatch
