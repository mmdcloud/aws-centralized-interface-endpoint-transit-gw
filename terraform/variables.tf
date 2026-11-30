variable "region" {
  type        = string
  description = "Primary AWS Region where the Routing Hub, Shared Services VPC, and Consumer VPCs are deployed"
  default     = "us-east-1"
}

variable "project_name" {
  type        = string
  description = "Project prefix used for resource naming"
  default     = "centralized-privatelink"
}

variable "environment" {
  type        = string
  description = "Deployment environment name (e.g., prod, staging, dev)"
  default     = "prod"
}

variable "azs" {
  type        = list(string)
  description = "Availability Zones used across Shared Services and Consumer VPCs"
  default     = ["us-east-1a", "us-east-1b", "us-east-1c"]
}

# ----------------------------------------------------------------------
# Shared Services VPC (Network Account)
# ----------------------------------------------------------------------
variable "shared_services_vpc" {
  type = object({
    cidr             = string
    endpoint_subnets = list(string)
    tgw_subnets      = list(string)
  })
  description = "Network configuration for the Shared Services VPC hosting centralized interface endpoints"
  default = {
    cidr             = "10.0.0.0/16"
    endpoint_subnets = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
    tgw_subnets      = ["10.0.254.0/28", "10.0.254.16/28", "10.0.254.32/28"]
  }
}

# ----------------------------------------------------------------------
# Consumer VPCs (Spokes A, B, ... N) - No local interface endpoints
# ----------------------------------------------------------------------
variable "consumer_vpcs" {
  type = map(object({
    cidr            = string
    private_subnets = list(string)
    tgw_subnets     = list(string)
    account_label   = optional(string)
  }))
  description = "Map of Consumer VPCs (A, B, ... N) connected via Transit Gateway without local interface endpoints"
  default = {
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
}

# ----------------------------------------------------------------------
# Transit Gateway Routing Hub
# ----------------------------------------------------------------------
variable "transit_gateway_asn" {
  type        = number
  description = "Amazon-side BGP ASN for the centralized Transit Gateway"
  default     = 64512
}

variable "enable_consumer_to_consumer_routing" {
  type        = bool
  description = "Allow Consumer-to-Consumer lateral routing across Transit Gateway (false enforces hub-only isolation)"
  default     = false
}

# ----------------------------------------------------------------------
# Centralized Interface VPC Endpoints & Private Hosted Zones
# ----------------------------------------------------------------------
variable "interface_endpoints" {
  type = map(object({
    service_name_suffix    = string
    phz_domain_prefix      = string
    create_wildcard_record = optional(bool, false)
    custom_policy          = optional(string)
  }))
  description = "Centralized Interface VPC Endpoints deployed in the Shared Services VPC and exposed via Route 53 PHZs"
  default = {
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
}

# ----------------------------------------------------------------------
# Multi-Account Governance (AWS RAM & Endpoint Policies)
# ----------------------------------------------------------------------
variable "ram_principals" {
  type        = list(string)
  description = "AWS Organization ARN, OU ARNs, or 12-digit Account IDs to share Transit Gateway and Route 53 Profile with via RAM"
  default     = []
}

variable "ram_allow_external_principals" {
  type        = bool
  description = "Allow sharing RAM resources with AWS accounts outside your AWS Organization"
  default     = false
}

variable "organization_id" {
  type        = string
  description = "Optional AWS Organization ID (e.g., o-xxxxxxxxxx) used to scope centralized VPC Endpoint policies via aws:PrincipalOrgID"
  default     = null
}

# ----------------------------------------------------------------------
# Observability (VPC Flow Logs)
# ----------------------------------------------------------------------
variable "enable_vpc_flow_logs" {
  type        = bool
  description = "Enable VPC Flow Logs to CloudWatch Logs for Shared Services and Consumer VPCs"
  default     = true
}

variable "flow_logs_retention_days" {
  type        = number
  description = "CloudWatch Log Group retention period (in days) for VPC Flow Logs"
  default     = 365
}

variable "flow_logs_kms_key_id" {
  type        = string
  description = "Optional KMS Key ARN for encrypting VPC Flow Logs CloudWatch Log Groups"
  default     = null
}

# ----------------------------------------------------------------------
# Consumer Workload Instances (Optional representation of diagram workloads)
# ----------------------------------------------------------------------
variable "enable_workload_instances" {
  type        = bool
  description = "Deploy lightweight workload EC2 instances in Consumer VPCs to represent/validate centralized endpoint access"
  default     = true
}

variable "workload_instance_type" {
  type        = string
  description = "EC2 instance type for Consumer VPC workload instances"
  default     = "t3.micro"
}

variable "tags" {
  type        = map(string)
  description = "Additional user-defined tags applied via provider default_tags"
  default     = {}
}
