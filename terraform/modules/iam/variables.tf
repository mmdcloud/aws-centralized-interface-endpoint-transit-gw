variable "role_name" {
  type        = string
  description = "Name of the IAM role"
}

variable "role_description" {
  type        = string
  default     = "Managed by Terraform"
  description = "Description of the IAM role"
}

variable "assume_role_policy" {
  type        = string
  description = "JSON-encoded IAM trust policy document"
}

variable "policy_name" {
  type        = string
  default     = null
  description = "Name of the custom IAM policy"
}

variable "policy_description" {
  type        = string
  default     = "Managed by Terraform"
  description = "Description of the custom IAM policy"
}

variable "policy" {
  type        = string
  default     = null
  description = "JSON-encoded IAM permissions policy document"
}

variable "managed_policy_arns" {
  type        = list(string)
  default     = []
  description = "List of additional IAM managed policy ARNs to attach to the role"
}

variable "create_instance_profile" {
  type        = bool
  default     = false
  description = "Whether to create an EC2 instance profile for the IAM role"
}

variable "instance_profile_name" {
  type        = string
  default     = null
  description = "Optional custom name for the EC2 instance profile"
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Additional tags applied to IAM resources"
}
