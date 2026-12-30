variable "region" {
  description = "AWS region where the serverless API infrastructure is deployed (for example, ap-south-1)."
  type        = string

  validation {
    condition     = can(regex("^[a-z]+(-[a-z]+)+-[0-9]+$", var.region))
    error_message = "region must be a valid AWS region name, for example ap-south-1 or us-east-1."
  }
}

variable "aws_profile" {
  description = "Named AWS CLI profile Terraform uses for local runs. CI uses GitHub OIDC instead of a profile."
  type        = string

  validation {
    condition     = length(trimspace(var.aws_profile)) > 0
    error_message = "aws_profile must not be empty."
  }
}

variable "cidr_block" {
  description = "CIDR block for the VPC that hosts Lambda and Aurora Serverless (for example, 10.0.0.0/16)."
  type        = string

  validation {
    condition     = can(cidrhost(var.cidr_block, 0))
    error_message = "cidr_block must be a valid CIDR block, for example 10.0.0.0/16."
  }
}

variable "private_subnets" {
  description = "Number of private subnets to create for Lambda and the database. At least one is required."
  type        = number

  validation {
    condition     = var.private_subnets >= 1 && var.private_subnets == floor(var.private_subnets)
    error_message = "private_subnets must be a whole number of 1 or more."
  }
}

variable "database" {
  description = "Name of the Aurora Serverless database created for the API."
  type        = string

  validation {
    condition     = length(trimspace(var.database)) > 0
    error_message = "database must not be empty."
  }
}

variable "artifact_location" {
  description = "S3 location where the Lambda deployment artifact is stored."
  type        = string

  validation {
    condition     = length(trimspace(var.artifact_location)) > 0
    error_message = "artifact_location must not be empty."
  }
}

variable "domain" {
  description = "Custom domain name mapped to the API Gateway stage (for example, api.example.com)."
  type        = string

  validation {
    condition     = can(regex("^([a-zA-Z0-9-]+\\.)+[a-zA-Z]{2,}$", var.domain))
    error_message = "domain must be a valid domain name, for example api.example.com."
  }
}

variable "api_stage" {
  description = "API Gateway stage name (for example, prod or dev)."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9_-]+$", var.api_stage))
    error_message = "api_stage may only contain letters, numbers, hyphens, and underscores."
  }
}
