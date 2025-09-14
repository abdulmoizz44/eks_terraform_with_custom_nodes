#!/usr/bin/env python3

import boto3
import yaml
import sys
import os
from pathlib import Path

def get_eks_nodes(cluster_name, region):
    ec2 = boto3.client('ec2', region_name=region)
    eks = boto3.client('eks', region_name=region)
    
    try:
        cluster_info = eks.describe_cluster(name=cluster_name)
        cluster_vpc = cluster_info['cluster']['resourcesVpcConfig']['vpcId']
        
        response = ec2.describe_instances(
            Filters=[
                {'Name': 'vpc-id', 'Values': [cluster_vpc]},
                {'Name': 'instance-state-name', 'Values': ['running']},
                {'Name': 'tag:kubernetes.io/cluster/' + cluster_name, 'Values': ['owned']},
                {'Name': 'tag:kubernetes.io/role/node', 'Values': ['1']}
            ]
        )
        
        nodes = []
        for reservation in response['Reservations']:
            for instance in reservation['Instances']:
                private_ip = instance['PrivateIpAddress']
                instance_id = instance['InstanceId']
                nodes.append({
                    'private_ip': private_ip,
                    'instance_id': instance_id
                })
        
        return nodes
    except Exception as e:
        print(f"Error getting EKS nodes: {e}")
        return []

def update_inventory_file(nodes, inventory_path):
    with open(inventory_path, 'r') as f:
        inventory = yaml.safe_load(f)
    
    if 'all' in inventory and 'children' in inventory['all']:
        if 'eks_nodes' in inventory['all']['children']:
            eks_nodes = inventory['all']['children']['eks_nodes']
            if 'hosts' in eks_nodes:
                eks_nodes['hosts'] = {}
                
                for i, node in enumerate(nodes, 1):
                    hostname = f"node-{i}"
                    eks_nodes['hosts'][hostname] = {
                        'ansible_host': node['private_ip'],
                        'node_role': 'worker',
                        'instance_id': node['instance_id']
                    }
    
    with open(inventory_path, 'w') as f:
        yaml.dump(inventory, f, default_flow_style=False, sort_keys=False)

def main():
    if len(sys.argv) != 3:
        print("Usage: python3 update_inventory.py <cluster_name> <region>")
        sys.exit(1)
    
    cluster_name = sys.argv[1]
    region = sys.argv[2]
    
    script_dir = Path(__file__).parent
    inventory_path = script_dir.parent / 'inventory' / 'hosts.yml'
    
    print(f"Getting nodes for cluster: {cluster_name} in region: {region}")
    nodes = get_eks_nodes(cluster_name, region)
    
    if not nodes:
        print("No nodes found or error occurred")
        sys.exit(1)
    
    print(f"Found {len(nodes)} nodes")
    for node in nodes:
        print(f"  - {node['instance_id']}: {node['private_ip']}")
    
    update_inventory_file(nodes, inventory_path)
    print(f"Inventory updated: {inventory_path}")

if __name__ == "__main__":
    main()
