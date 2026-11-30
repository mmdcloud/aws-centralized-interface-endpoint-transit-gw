data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

data "aws_ssm_parameter" "al2023_ami" {
  count = var.enable_workload_instances ? 1 : 0
  name  = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

data "aws_iam_policy_document" "sqs_endpoint" {
  statement {
    sid       = "AllowAuthorizedSQSOperations"
    effect    = "Allow"
    resources = ["*"]

    principals {
      type        = "AWS"
      identifiers = ["*"]
    }

    actions = [
      "sqs:SendMessage",
      "sqs:SendMessageBatch",
      "sqs:ReceiveMessage",
      "sqs:DeleteMessage",
      "sqs:DeleteMessageBatch",
      "sqs:ChangeMessageVisibility",
      "sqs:GetQueueAttributes",
      "sqs:GetQueueUrl",
      "sqs:ListQueues",
    ]

    condition {
      test     = "StringEquals"
      variable = var.organization_id != null ? "aws:PrincipalOrgID" : "aws:PrincipalAccount"
      values   = var.organization_id != null ? [var.organization_id] : local.allowed_account_ids
    }
  }
}

data "aws_iam_policy_document" "secretsmanager_endpoint" {
  statement {
    sid       = "AllowAuthorizedSecretsManagerReads"
    effect    = "Allow"
    resources = ["*"]

    principals {
      type        = "AWS"
      identifiers = ["*"]
    }

    actions = [
      "secretsmanager:GetSecretValue",
      "secretsmanager:DescribeSecret",
      "secretsmanager:ListSecrets",
      "secretsmanager:GetRandomPassword",
    ]

    condition {
      test     = "StringEquals"
      variable = var.organization_id != null ? "aws:PrincipalOrgID" : "aws:PrincipalAccount"
      values   = var.organization_id != null ? [var.organization_id] : local.allowed_account_ids
    }
  }
}

data "aws_iam_policy_document" "ssm_endpoint" {
  statement {
    sid       = "AllowAuthorizedSSMOperations"
    effect    = "Allow"
    resources = ["*"]

    principals {
      type        = "AWS"
      identifiers = ["*"]
    }

    actions = [
      "ssm:DescribeAssociation",
      "ssm:DescribeDocument",
      "ssm:DescribeInstanceInformation",
      "ssm:DescribeSessions",
      "ssm:GetConnectionStatus",
      "ssm:GetDeployablePatchSnapshotForInstance",
      "ssm:GetDocument",
      "ssm:GetManifest",
      "ssm:GetParameter",
      "ssm:GetParameters",
      "ssm:ListAssociations",
      "ssm:ListInstanceAssociations",
      "ssm:PutComplianceItems",
      "ssm:PutConfigurePackageResult",
      "ssm:PutInventory",
      "ssm:ResumeSession",
      "ssm:StartSession",
      "ssm:TerminateSession",
      "ssm:UpdateAssociationStatus",
      "ssm:UpdateInstanceAssociationStatus",
      "ssm:UpdateInstanceInformation",
    ]

    condition {
      test     = "StringEquals"
      variable = var.organization_id != null ? "aws:PrincipalOrgID" : "aws:PrincipalAccount"
      values   = var.organization_id != null ? [var.organization_id] : local.allowed_account_ids
    }
  }
}

data "aws_iam_policy_document" "ssmmessages_endpoint" {
  statement {
    sid       = "AllowAuthorizedSSMMessagesOperations"
    effect    = "Allow"
    resources = ["*"]

    principals {
      type        = "AWS"
      identifiers = ["*"]
    }

    actions = [
      "ssmmessages:CreateControlChannel",
      "ssmmessages:CreateDataChannel",
      "ssmmessages:OpenControlChannel",
      "ssmmessages:OpenDataChannel",
    ]

    condition {
      test     = "StringEquals"
      variable = var.organization_id != null ? "aws:PrincipalOrgID" : "aws:PrincipalAccount"
      values   = var.organization_id != null ? [var.organization_id] : local.allowed_account_ids
    }
  }
}

data "aws_iam_policy_document" "ec2messages_endpoint" {
  statement {
    sid       = "AllowAuthorizedEC2MessagesOperations"
    effect    = "Allow"
    resources = ["*"]

    principals {
      type        = "AWS"
      identifiers = ["*"]
    }

    actions = [
      "ec2messages:AcknowledgeMessage",
      "ec2messages:DeleteMessage",
      "ec2messages:FailMessage",
      "ec2messages:GetEndpoint",
      "ec2messages:GetMessages",
      "ec2messages:SendReply",
    ]

    condition {
      test     = "StringEquals"
      variable = var.organization_id != null ? "aws:PrincipalOrgID" : "aws:PrincipalAccount"
      values   = var.organization_id != null ? [var.organization_id] : local.allowed_account_ids
    }
  }
}

locals {
  name_prefix = "${var.project_name}-${var.environment}"

  consumer_cidrs = [for k, v in var.consumer_vpcs : v.cidr]

  # Extract 12-digit AWS account IDs from ram_principals (if any) alongside current account
  ram_account_ids = [
    for p in var.ram_principals : p if can(regex("^[0-9]{12}$", p))
  ]
  allowed_account_ids = distinct(concat([data.aws_caller_identity.current.account_id], local.ram_account_ids))

  # Default least-privilege endpoint policies scoped to Organization ID (if set) or allowed accounts
  default_endpoint_policies = {
    sqs            = data.aws_iam_policy_document.sqs_endpoint.json
    secretsmanager = data.aws_iam_policy_document.secretsmanager_endpoint.json
    ssm            = data.aws_iam_policy_document.ssm_endpoint.json
    ssmmessages    = data.aws_iam_policy_document.ssmmessages_endpoint.json
    ec2messages    = data.aws_iam_policy_document.ec2messages_endpoint.json
  }

  all_vpc_ids = merge(
    { shared-services = module.shared_services_vpc.vpc_id },
    { for k, v in module.consumer_vpcs : k => v.vpc_id }
  )

  # Route mapping for Shared Services private route tables -> each Consumer VPC CIDR via TGW
  shared_services_to_consumer_routes = {
    for pair in setproduct(range(length(var.azs)), keys(var.consumer_vpcs)) :
    "rt-${pair[0]}-${pair[1]}" => {
      rt_idx       = pair[0]
      consumer_key = pair[1]
      cidr         = var.consumer_vpcs[pair[1]].cidr
    }
  }

  # Route mapping for each Consumer VPC private route tables -> Shared Services VPC CIDR via TGW
  consumer_to_shared_services_routes = {
    for pair in setproduct(keys(var.consumer_vpcs), range(length(var.azs))) :
    "${pair[0]}-rt-${pair[1]}" => {
      consumer_key = pair[0]
      rt_idx       = pair[1]
    }
  }
}

# ==============================================================================
# 1. Shared Services VPC (Network Account)
# ==============================================================================
module "shared_services_vpc" {
  source = "./modules/vpc"

  vpc_name             = "${local.name_prefix}-shared-services-vpc"
  vpc_cidr             = var.shared_services_vpc.cidr
  azs                  = var.azs
  private_subnets      = var.shared_services_vpc.endpoint_subnets
  intra_subnets        = var.shared_services_vpc.tgw_subnets
  create_igw           = false
  enable_nat_gateway   = false
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Role = "shared-services"
  }
}

# ==============================================================================
# 2. Consumer VPCs (A, B, ... N) - No local interface endpoints
# ==============================================================================
module "consumer_vpcs" {
  source   = "./modules/vpc"
  for_each = var.consumer_vpcs

  vpc_name             = "${local.name_prefix}-${each.key}"
  vpc_cidr             = each.value.cidr
  azs                  = var.azs
  private_subnets      = each.value.private_subnets
  intra_subnets        = each.value.tgw_subnets
  create_igw           = false
  enable_nat_gateway   = false
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = merge(
    {
      Role = "consumer"
    },
    each.value.account_label != null ? { AccountLabel = each.value.account_label } : {}
  )
}

# ==============================================================================
# 3. VPC Flow Logs (Auditability across Shared Services and Consumer VPCs)
# ==============================================================================
module "vpc_flow_logs" {
  source = "./modules/vpc-flow-logs"
  count  = var.enable_vpc_flow_logs ? 1 : 0

  name_prefix       = local.name_prefix
  vpc_ids           = local.all_vpc_ids
  retention_in_days = var.flow_logs_retention_days
  kms_key_id        = var.flow_logs_kms_key_id
}

# ==============================================================================
# 4. AWS Transit Gateway (Central Routing Hub)
# ==============================================================================
module "transit_gateway" {
  source = "./modules/transit-gateway"

  name                                = "${local.name_prefix}-tgw"
  amazon_side_asn                     = var.transit_gateway_asn
  enable_consumer_to_consumer_routing = var.enable_consumer_to_consumer_routing
  ram_principals                      = var.ram_principals
  ram_allow_external_principals       = var.ram_allow_external_principals

  shared_services_attachment = {
    vpc_id     = module.shared_services_vpc.vpc_id
    subnet_ids = module.shared_services_vpc.intra_subnets
    name       = "${local.name_prefix}-shared-services-att"
  }

  consumer_attachments = {
    for k, v in module.consumer_vpcs : k => {
      vpc_id     = v.vpc_id
      subnet_ids = v.intra_subnets
      name       = "${local.name_prefix}-${k}-att"
    }
  }
}

# ==============================================================================
# 5. VPC Route Table Entries (Consumer <-> Transit Gateway <-> Shared Services)
# ==============================================================================
resource "aws_route" "consumer_to_shared_services" {
  for_each = local.consumer_to_shared_services_routes

  route_table_id         = module.consumer_vpcs[each.value.consumer_key].private_route_table_ids[each.value.rt_idx]
  destination_cidr_block = var.shared_services_vpc.cidr
  transit_gateway_id     = module.transit_gateway.transit_gateway_id

  depends_on = [module.transit_gateway]
}

resource "aws_route" "shared_services_to_consumers" {
  for_each = local.shared_services_to_consumer_routes

  route_table_id         = module.shared_services_vpc.private_route_table_ids[each.value.rt_idx]
  destination_cidr_block = each.value.cidr
  transit_gateway_id     = module.transit_gateway.transit_gateway_id

  depends_on = [module.transit_gateway]
}

# ==============================================================================
# 6. Centralized Interface Endpoints (SQS & Secrets Manager)
# ==============================================================================
module "endpoint_security_group" {
  source = "./modules/security-groups"

  name        = "${local.name_prefix}-central-vpce-sg"
  description = "Allow HTTPS (443) from Consumer VPCs and Shared Services VPC to centralized interface endpoints"
  vpc_id      = module.shared_services_vpc.vpc_id

  ingress_rules = [
    {
      description = "Allow HTTPS from Consumer VPCs via Transit Gateway"
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      cidr_blocks = local.consumer_cidrs
    },
    {
      description = "Allow HTTPS from Shared Services VPC"
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      cidr_blocks = [var.shared_services_vpc.cidr]
    }
  ]

  # Interface endpoints only terminate inbound TLS connections; no outbound initiation required
  egress_rules = []
}

module "vpc_endpoints" {
  source = "./modules/vpc-endpoints"

  name_prefix        = local.name_prefix
  vpc_id             = module.shared_services_vpc.vpc_id
  subnet_ids         = module.shared_services_vpc.private_subnets
  security_group_ids = [module.endpoint_security_group.id]

  endpoints = {
    for k, v in var.interface_endpoints : k => {
      service_name_suffix = v.service_name_suffix
      private_dns_enabled = false
      policy              = coalesce(v.custom_policy, lookup(local.default_endpoint_policies, k, null))
    }
  }
}

# ==============================================================================
# 7. Route 53 Private Hosted Zones & Alias Records
# ==============================================================================
module "route53_phz" {
  source = "./modules/route53-private-hosted-zones"

  shared_services_vpc_id = module.shared_services_vpc.vpc_id

  zones = {
    for k, v in var.interface_endpoints : k => {
      domain_name             = "${v.phz_domain_prefix}.${data.aws_region.current.region}.amazonaws.com"
      endpoint_dns_name       = module.vpc_endpoints.endpoints[k].regional_dns_name
      endpoint_hosted_zone_id = module.vpc_endpoints.endpoints[k].regional_hosted_zone_id
      create_wildcard_record  = v.create_wildcard_record
    }
  }
}

# ==============================================================================
# 8. Route 53 Profile (Shares PHZ associations across all Consumer VPCs)
# ==============================================================================
module "route53_profile" {
  source = "./modules/route53-profile"

  name                          = "${local.name_prefix}-r53-profile"
  hosted_zone_arns              = module.route53_phz.zone_arns
  consumer_vpc_ids              = { for k, v in module.consumer_vpcs : k => v.vpc_id }
  ram_principals                = var.ram_principals
  ram_allow_external_principals = var.ram_allow_external_principals
}

# ==============================================================================
# 9. Consumer Workload Instances (Optional representation of diagram workloads)
# ==============================================================================
resource "aws_iam_role" "workload" {
  count = var.enable_workload_instances ? 1 : 0

  name = "${local.name_prefix}-consumer-workload-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowEC2AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
}

resource "aws_iam_role_policy" "workload_services" {
  count = var.enable_workload_instances ? 1 : 0

  name = "${local.name_prefix}-consumer-workload-policy"
  role = aws_iam_role.workload[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowScopedSQSAccess"
        Effect = "Allow"
        Action = [
          "sqs:GetQueueUrl",
          "sqs:GetQueueAttributes",
          "sqs:SendMessage",
          "sqs:ReceiveMessage",
          "sqs:DeleteMessage"
        ]
        Resource = "arn:aws:sqs:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:${local.name_prefix}-*"
      },
      {
        Sid    = "AllowScopedSecretsManagerRead"
        Effect = "Allow"
        Action = [
          "secretsmanager:DescribeSecret",
          "secretsmanager:GetSecretValue"
        ]
        Resource = "arn:aws:secretsmanager:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:secret:${local.name_prefix}-*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "workload_ssm" {
  count = var.enable_workload_instances ? 1 : 0

  role       = aws_iam_role.workload[0].name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "workload" {
  count = var.enable_workload_instances ? 1 : 0

  name = "${local.name_prefix}-consumer-workload-profile"
  role = aws_iam_role.workload[0].name
}

module "workload_security_groups" {
  source   = "./modules/security-groups"
  for_each = var.enable_workload_instances ? var.consumer_vpcs : {}

  name        = "${local.name_prefix}-${each.key}-workload-sg"
  description = "Least-privilege security group for Consumer VPC workloads (HTTPS to Shared Services endpoints only)"
  vpc_id      = module.consumer_vpcs[each.key].vpc_id

  ingress_rules = []

  egress_rules = [
    {
      description = "Allow HTTPS to Shared Services VPC centralized endpoints"
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      cidr_blocks = [var.shared_services_vpc.cidr]
    }
  ]
}

module "consumer_workloads" {
  source   = "./modules/ec2"
  for_each = var.enable_workload_instances ? var.consumer_vpcs : {}

  name                        = "${local.name_prefix}-${each.key}-workload"
  ami                         = data.aws_ssm_parameter.al2023_ami[0].value
  instance_type               = var.workload_instance_type
  associate_public_ip_address = false
  subnet_id                   = module.consumer_vpcs[each.key].private_subnets[0]
  security_groups             = [module.workload_security_groups[each.key].id]
  iam_instance_profile        = aws_iam_instance_profile.workload[0].name

  tags = {
    ConsumerVPC = each.key
  }
}
