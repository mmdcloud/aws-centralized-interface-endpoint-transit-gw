region       = "us-east-1"
project_name = "centralized-privatelink"
environment  = "prod"
azs          = ["us-east-1a", "us-east-1b", "us-east-1c"]

# Shared Services VPC (Network Account) hosting centralized PrivateLink endpoints
shared_services_vpc = {
  cidr             = "10.0.0.0/16"
  endpoint_subnets = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
  tgw_subnets      = ["10.0.254.0/28", "10.0.254.16/28", "10.0.254.32/28"]
}

# Consumer VPCs (Account A, Account B, ... Account N) - No local interface endpoints
consumer_vpcs = {
  consumer-vpc-a = {
    cidr            = "10.1.0.0/16"
    private_subnets = ["10.1.4.0/24", "10.1.5.0/24", "10.1.6.0/24"]
    tgw_subnets     = ["10.1.254.0/28", "10.1.254.16/28", "10.1.254.32/28"]
    account_label   = "Account A"
  }
  consumer-vpc-b = {
    cidr            = "10.2.0.0/16"
    private_subnets = ["10.2.4.0/24", "10.2.5.0/24", "10.2.6.0/24"]
    tgw_subnets     = ["10.2.254.0/28", "10.2.254.16/28", "10.2.254.32/28"]
    account_label   = "Account B"
  }
  consumer-vpc-c = {
    cidr            = "10.3.0.0/16"
    private_subnets = ["10.3.4.0/24", "10.3.5.0/24", "10.3.6.0/24"]
    tgw_subnets     = ["10.3.254.0/28", "10.3.254.16/28", "10.3.254.32/28"]
    account_label   = "Account N"
  }
}

# Centralized Interface Endpoints (SQS, Secrets Manager, and SSM Session Manager)
interface_endpoints = {
  sqs = {
    service_name_suffix    = "sqs"
    phz_domain_prefix      = "sqs"
    create_wildcard_record = false
  }
  secretsmanager = {
    service_name_suffix    = "secretsmanager"
    phz_domain_prefix      = "secretsmanager"
    create_wildcard_record = false
  }
  ssm = {
    service_name_suffix    = "ssm"
    phz_domain_prefix      = "ssm"
    create_wildcard_record = false
  }
  ssmmessages = {
    service_name_suffix    = "ssmmessages"
    phz_domain_prefix      = "ssmmessages"
    create_wildcard_record = false
  }
  ec2messages = {
    service_name_suffix    = "ec2messages"
    phz_domain_prefix      = "ec2messages"
    create_wildcard_record = false
  }
}

# Transit Gateway Hub-and-Spoke Configuration
transit_gateway_asn                 = 64512
enable_consumer_to_consumer_routing = false

# Multi-account RAM Sharing (add AWS Account IDs, OU ARNs, or Org ARN for external consumer accounts)
ram_principals                = []
ram_allow_external_principals = false
organization_id               = null

# Observability & Workloads
enable_vpc_flow_logs      = true
flow_logs_retention_days  = 365
enable_workload_instances = true
workload_instance_type    = "t3.micro"
