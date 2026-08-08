locals {
  region = "us-east-1"
  name = "Eks-cluster"
  vpc_cidr = "10.0.0.0/16"
  azs             = ["us-east-1a", "us-east-2b"]
  private_subnets = ["10.0.1.0/24", "10.0.2.0/24"]
  public_subnets  = ["10.0.101.0/24", "10.0.102.0/24"]
  infra_subnets   = ["10.0.5.0/24", "10.0.6.0/24"]
  env = "dev"

  tags = {
    Environment = "dev"
    Project     = "terraform-eks"
    ManagedBy   = "terraform-eks"
  }
}