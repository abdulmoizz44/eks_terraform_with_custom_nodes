# Architecture Overview

This document describes the architecture and design decisions for the EKS cluster infrastructure.

## High-Level Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        AWS Account                              │
│                                                                 │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │                    VPC (10.0.0.0/16)                   │   │
│  │                                                         │   │
│  │  ┌─────────────────┐  ┌─────────────────┐  ┌─────────┐ │   │
│  │  │   Public AZ-1   │  │   Public AZ-2   │  │ Public  │ │   │
│  │  │  (10.0.101.0/24)│  │  (10.0.102.0/24)│  │ AZ-3    │ │   │
│  │  │                 │  │                 │  │(10.0.   │ │   │
│  │  │ ┌─────────────┐ │  │ ┌─────────────┐ │  │103.0/24)│ │   │
│  │  │ │   NAT GW    │ │  │ │   NAT GW    │ │  │         │ │   │
│  │  │ │   IGW       │ │  │ │   IGW       │ │  │ ┌─────┐ │ │   │
│  │  │ └─────────────┘ │  │ └─────────────┘ │  │ │ NAT │ │ │   │
│  │  └─────────────────┘  └─────────────────┘  │ │ GW  │ │ │   │
│  │                                           │ │ IGW │ │ │   │
│  │  ┌─────────────────┐  ┌─────────────────┐  │ └─────┘ │ │   │
│  │  │  Private AZ-1   │  │  Private AZ-2   │  │         │ │   │
│  │  │  (10.0.1.0/24)  │  │  (10.0.2.0/24)  │  │ Private │ │   │
│  │  │                 │  │                 │  │ AZ-3    │ │   │
│  │  │ ┌─────────────┐ │  │ ┌─────────────┐ │  │(10.0.   │ │   │
│  │  │ │ EKS Nodes   │ │  │ │ EKS Nodes   │ │  │3.0/24)  │ │   │
│  │  │ │             │ │  │ │             │ │  │         │ │   │
│  │  │ └─────────────┘ │  │ └─────────────┘ │  │ ┌─────┐ │ │   │
│  │  └─────────────────┘  └─────────────────┘  │ │EKS  │ │ │   │
│  │                                           │ │Nodes│ │ │   │
│  │                                           │ └─────┘ │ │   │
│  └─────────────────────────────────────────────────────────┘   │
│                                                                 │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │                  EKS Control Plane                      │   │
│  │                                                         │   │
│  │  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐     │   │
│  │  │   API       │  │  etcd       │  │  Scheduler  │     │   │
│  │  │  Server     │  │  Cluster    │  │             │     │   │
│  │  └─────────────┘  └─────────────┘  └─────────────┘     │   │
│  └─────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────┘
```

## Network Architecture

### VPC Design

- **CIDR Block**: 10.0.0.0/16
- **Availability Zones**: 3 (for high availability)
- **Public Subnets**: 3 (one per AZ) for load balancers and NAT gateways
- **Private Subnets**: 3 (one per AZ) for worker nodes

### Subnet Configuration

| Subnet Type | AZ-1 | AZ-2 | AZ-3 | Purpose |
|-------------|------|------|------|---------|
| Public | 10.0.101.0/24 | 10.0.102.0/24 | 10.0.103.0/24 | Load Balancers, NAT Gateways |
| Private | 10.0.1.0/24 | 10.0.2.0/24 | 10.0.3.0/24 | EKS Worker Nodes |

### Security Groups

1. **EKS Cluster Security Group**
   - Allows all traffic from worker node security group
   - Allows HTTPS (443) from internet for API server

2. **Worker Node Security Group**
   - Allows all traffic from cluster security group
   - Allows SSH (22) from bastion host
   - Allows HTTP/HTTPS (80/443) from load balancers

3. **Load Balancer Security Group**
   - Allows HTTP (80) and HTTPS (443) from internet
   - Allows traffic to worker nodes on HTTP/HTTPS

## EKS Architecture

### Cluster Configuration

- **Kubernetes Version**: 1.28
- **Platform Version**: eks.1
- **Endpoint Access**: Public and private
- **Logging**: API, audit, authenticator, controller manager, scheduler

### Node Groups

- **Instance Types**: t3.medium, t3.large
- **AMI Type**: AL2_x86_64
- **Capacity Type**: On-Demand
- **Scaling**: 1-5 nodes per group
- **Disk Size**: 50GB GP3

### Add-ons

1. **VPC CNI**
   - Version: v1.14.1-eksbuild.1
   - Purpose: Pod networking

2. **CoreDNS**
   - Version: v1.10.1-eksbuild.1
   - Purpose: DNS resolution

3. **kube-proxy**
   - Version: v1.28.1-eksbuild.1
   - Purpose: Service networking

4. **EBS CSI Driver**
   - Version: v1.20.0-eksbuild.1
   - Purpose: Persistent volume management

## IAM Architecture

### Service Roles

1. **EKS Cluster Role**
   - `AmazonEKSClusterPolicy`
   - `AmazonEKSVPCResourceController`

2. **Node Group Role**
   - `AmazonEKSWorkerNodePolicy`
   - `AmazonEKS_CNI_Policy`
   - `AmazonEC2ContainerRegistryReadOnly`
   - `AmazonEBSCSIDriverPolicy`

### Service Accounts (IRSA)

1. **AWS Load Balancer Controller**
   - Manages Application Load Balancers
   - Creates and manages target groups

2. **Cluster Autoscaler**
   - Scales node groups based on demand
   - Terminates unused nodes

3. **EBS CSI Driver**
   - Manages EBS volumes
   - Handles volume provisioning

## Application Architecture

### Ingress Layer

```
Internet → ALB → NGINX Ingress Controller → Services → Pods
```

- **AWS Load Balancer Controller**: Creates ALBs for ingress
- **NGINX Ingress Controller**: Routes traffic to services
- **cert-manager**: Manages SSL certificates

### Monitoring Stack

```
Prometheus → Grafana → Alertmanager
     ↓
Node Exporter + kube-state-metrics
```

- **Prometheus**: Metrics collection and storage
- **Grafana**: Visualization and dashboards
- **Alertmanager**: Alert routing and notification
- **Node Exporter**: Node-level metrics
- **kube-state-metrics**: Kubernetes object metrics

### Storage Architecture

- **EBS CSI Driver**: Dynamic volume provisioning
- **Storage Classes**: GP3 for better price/performance
- **Volume Types**: 
  - GP3: General purpose workloads
  - io1/io2: High IOPS workloads
  - st1: Throughput-optimized workloads

## Security Architecture

### Network Security

1. **Private Subnets**: Worker nodes in private subnets
2. **Security Groups**: Least privilege access
3. **NACLs**: Additional network-level security
4. **VPC Flow Logs**: Network traffic monitoring

### Access Control

1. **IAM Roles**: Service-to-service authentication
2. **RBAC**: Kubernetes role-based access control
3. **Pod Security Standards**: Restricted pod security
4. **Network Policies**: Pod-to-pod communication control

### Data Protection

1. **EBS Encryption**: All volumes encrypted at rest
2. **KMS**: Key management and rotation
3. **Secrets Management**: Kubernetes secrets
4. **Backup**: Regular EBS snapshots

## Scalability Design

### Horizontal Scaling

- **Cluster Autoscaler**: Automatic node scaling
- **HPA**: Horizontal pod autoscaling
- **VPA**: Vertical pod autoscaling
- **CA**: Cluster autoscaling

### Vertical Scaling

- **Node Instance Types**: Multiple instance types
- **Resource Requests**: Proper resource allocation
- **Resource Limits**: Prevent resource exhaustion

### Storage Scaling

- **EBS Volume Expansion**: Dynamic volume resizing
- **Storage Classes**: Different performance tiers
- **Volume Snapshots**: Backup and restore

## High Availability

### Multi-AZ Deployment

- **Control Plane**: Managed across multiple AZs
- **Worker Nodes**: Distributed across 3 AZs
- **Load Balancers**: Multi-AZ deployment
- **Storage**: EBS volumes in multiple AZs

### Fault Tolerance

- **Node Replacement**: Automatic node replacement
- **Pod Restart**: Automatic pod restart
- **Service Discovery**: DNS-based service discovery
- **Health Checks**: Liveness and readiness probes

## Cost Optimization

### Resource Optimization

- **Right-sizing**: Appropriate instance types
- **Spot Instances**: Cost-effective compute
- **Reserved Instances**: Long-term cost savings
- **Auto Scaling**: Pay for what you use

### Storage Optimization

- **GP3 Volumes**: Better price/performance
- **Volume Snapshots**: Efficient backups
- **Storage Classes**: Right storage for workload
- **Lifecycle Policies**: Automatic cleanup

## Disaster Recovery

### Backup Strategy

- **EBS Snapshots**: Regular volume backups
- **Configuration Backup**: Terraform state
- **Application Backup**: Application-specific backups
- **Cross-Region**: Multi-region deployment

### Recovery Procedures

- **RTO**: Recovery Time Objective
- **RPO**: Recovery Point Objective
- **Failover**: Automatic failover
- **Restore**: Point-in-time recovery
