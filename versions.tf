terraform {
  # CI installs the latest Terraform 1.x via hashicorp/setup-terraform,
  # so keep local runs on a supported 1.x release as well.
  required_version = ">= 1.5.0, < 2.0.0"

  required_providers {
    aws = {
      source = "hashicorp/aws"
      # Stay on provider v6 (the configuration already uses
      # aws_api_gateway_stage) until the next major upgrade is
      # reviewed. Dependabot proposes updates within this constraint.
      version = "~> 6.0"
    }

    # random_id in main.tf uses the random provider, which was
    # previously undeclared and therefore unpinned.
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
  }
}
