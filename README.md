# Terraform EKS Cluster

Terraform configuration that provisions a VPC and an Amazon EKS cluster on AWS using the official `terraform-aws-modules` community modules.

## Architecture

- **VPC** (`terraform-aws-modules/vpc/aws ~> 6.0`) — a new VPC with public, private, and intra subnets across 2 availability zones, plus a NAT gateway for outbound access from private subnets.
- **EKS Cluster** (`terraform-aws-modules/eks/aws ~> 21.0`) — a Kubernetes 1.35 cluster with:
  - Public and private API endpoint access enabled
  - EKS Pod Identity (replaces IRSA) via the `eks-pod-identity-agent` add-on
  - Access entries for cluster authentication (replaces the legacy `aws-auth` ConfigMap), with the creator granted cluster admin permissions
  - Core add-ons: `coredns`, `kube-proxy`, `vpc-cni`, `eks-pod-identity-agent`
  - One managed node group (`bankapp-ng`) running on Spot `t2.medium` instances

## Project Structure

| File | Purpose |
|---|---|
| `terraform.tf` | Terraform + AWS provider version constraints |
| `providers.tf` | AWS provider configuration (region) |
| `locals.tf` | Shared local values — naming, CIDRs, AZs, tags |
| `vpc.tf` | VPC module — subnets, NAT gateway, subnet tags for load balancers |
| `Eks.tf` | EKS module — cluster, add-ons, networking, managed node group |
| `outputs.tf` | Cluster/VPC outputs, including a ready-to-use `kubectl` config command |

## Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/downloads) `>= 1.x`
- An AWS account and credentials configured (e.g. via `aws configure` or environment variables) with permissions to create VPC, EKS, IAM, and EC2 resources
- [AWS CLI](https://aws.amazon.com/cli/) and `kubectl` installed locally to interact with the cluster after creation

## Usage

```bash
# Initialize providers and modules
terraform init

# Review the execution plan
terraform plan

# Provision the VPC and EKS cluster
terraform apply
```

Once the apply completes, configure `kubectl` using the generated output:

```bash
$(terraform output -raw configure_kubectl)
# or manually:
aws eks update-kubeconfig --name <cluster_name> --region us-east-1
```

Verify access to the cluster:

```bash
kubectl get nodes
```

To tear down all resources:

```bash
terraform destroy
```

## Configuration

Key values live in `locals.tf` and can be adjusted before applying:

| Local | Default | Description |
|---|---|---|
| `region` | `us-east-1` | AWS region |
| `name` | `Eks-cluster` | Name used for the VPC and EKS cluster |
| `vpc_cidr` | `10.0.0.0/16` | VPC CIDR block |
| `azs` | `us-east-1a`, `us-east-2b` | Availability zones for subnets |
| `private_subnets` | `10.0.1.0/24`, `10.0.2.0/24` | Private subnet CIDRs (worker nodes) |
| `public_subnets` | `10.0.101.0/24`, `10.0.102.0/24` | Public subnet CIDRs (load balancers) |
| `infra_subnets` | `10.0.5.0/24`, `10.0.6.0/24` | Intra subnets (EKS control plane ENIs) |
| `env` | `dev` | Environment tag |

Node group sizing and instance type are set in `Eks.tf` under `eks_managed_node_groups.bankapp-ng` (currently 2–3 Spot `t2.medium` instances).

> **Note:** `azs` currently mixes `us-east-1a` with `us-east-2b`, which is a different AWS region than the provider's `us-east-1`. Update this to two valid `us-east-1` AZs (e.g. `us-east-1a`, `us-east-1b`) before applying, or the plan/apply will fail.

## Outputs

After `terraform apply`, the following outputs are available (`terraform output`):

- `cluster_name`, `cluster_endpoint`, `cluster_version`
- `cluster_certificate_authority_data` (sensitive)
- `oidc_provider_arn`
- `vpc_id`, `private_subnets`, `public_subnets`
- `configure_kubectl` — ready-made `aws eks update-kubeconfig` command

## Notes

- Spot instances (`capacity_type = "SPOT"`) are used for the node group to reduce cost; expect possible interruptions and size accordingly for production workloads.
- `enable_cluster_creator_admin_permissions = true` grants the identity running `terraform apply` cluster-admin access via EKS access entries — review and adjust access entries for a shared/production environment.
