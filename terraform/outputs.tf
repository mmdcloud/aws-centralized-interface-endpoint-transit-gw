output "shared_services_vpc" {
  description = "Shared Services VPC identifiers and subnets"
  value = {
    vpc_id           = module.shared_services_vpc.vpc_id
    cidr_block       = module.shared_services_vpc.vpc_cidr_block
    endpoint_subnets = module.shared_services_vpc.private_subnets
    tgw_subnets      = module.shared_services_vpc.intra_subnets
  }
}

output "consumer_vpcs" {
  description = "Consumer VPC identifiers and subnets"
  value = {
    for k, v in module.consumer_vpcs : k => {
      vpc_id          = v.vpc_id
      cidr_block      = v.vpc_cidr_block
      private_subnets = v.private_subnets
      tgw_subnets     = v.intra_subnets
    }
  }
}

output "transit_gateway" {
  description = "Transit Gateway Routing Hub identifiers and route tables"
  value = {
    id                             = module.transit_gateway.transit_gateway_id
    arn                            = module.transit_gateway.transit_gateway_arn
    consumer_route_table_id        = module.transit_gateway.consumer_route_table_id
    shared_services_route_table_id = module.transit_gateway.shared_services_route_table_id
    shared_services_attachment_id  = module.transit_gateway.shared_services_attachment_id
    consumer_attachment_ids        = module.transit_gateway.consumer_attachment_ids
    ram_resource_share_arn         = module.transit_gateway.ram_resource_share_arn
  }
}

output "vpc_endpoints" {
  description = "Centralized Interface VPC Endpoints (SQS, Secrets Manager, etc.)"
  value       = module.vpc_endpoints.endpoints
}

output "route53_private_hosted_zones" {
  description = "Centralized Route 53 Private Hosted Zones"
  value = {
    zone_ids   = module.route53_phz.zone_ids
    zone_arns  = module.route53_phz.zone_arns
    zone_names = module.route53_phz.zone_names
  }
}

output "route53_profile" {
  description = "Route 53 Profile and Consumer VPC associations"
  value = {
    profile_id               = module.route53_profile.profile_id
    profile_arn              = module.route53_profile.profile_arn
    resource_association_ids = module.route53_profile.resource_association_ids
    vpc_association_ids      = module.route53_profile.vpc_association_ids
    ram_resource_share_arn   = module.route53_profile.ram_resource_share_arn
  }
}

output "vpc_flow_logs" {
  description = "VPC Flow Log IDs and CloudWatch Log Group ARNs (if enabled)"
  value = var.enable_vpc_flow_logs ? {
    flow_log_ids   = module.vpc_flow_logs[0].flow_log_ids
    log_group_arns = module.vpc_flow_logs[0].log_group_arns
  } : null
}

output "consumer_workload_instances" {
  description = "Consumer VPC workload instance IDs and private IPs (if enabled)"
  value = {
    for k, v in module.consumer_workloads : k => {
      id         = v.id
      private_ip = v.private_ip
    }
  }
}
