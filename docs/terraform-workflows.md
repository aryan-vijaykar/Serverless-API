# Terraform Workflows

This repository has two GitHub Actions workflows for Terraform. They are
deliberately separate: a fast, credential-free check that runs often, and a
plan that talks to AWS.

| | Terraform Validate | Terraform Plan |
| --- | --- | --- |
| File | `.github/workflows/terraform-validate.yml` | `.github/workflows/terraform-plan.yml` |
| Triggers | Pull requests and pushes to `main` that touch `**/*.tf` or the workflow itself | Pull requests |
| AWS credentials | None | Short-lived, via GitHub OIDC |
| Permissions | `contents: read` | `id-token: write`, `contents: read` |
| Commands | `terraform init -backend=false -input=false`, `terraform validate` | `terraform init`, `terraform plan` |

## Terraform Validate

Syntax and internal-consistency errors should fail fast, without assuming an
AWS role. `terraform init -backend=false` skips backend and state access, so
this workflow needs no AWS credentials and no GitHub OIDC token. A concurrency
group cancels superseded runs for the same ref.

Run the same check locally before pushing:

```bash
terraform init -backend=false -input=false
terraform validate
```

## Terraform Plan

The plan workflow authenticates to AWS with OpenID Connect instead of
long-lived access keys. GitHub issues a short-lived token
(`permissions: id-token: write`), and
`aws-actions/configure-aws-credentials@v4` exchanges it for temporary
credentials by assuming the IAM role in the `AWS_ROLE_ARN` secret, in the
region from the `AWS_REGION` secret. No AWS access keys are stored in GitHub.
The IAM role's trust policy should be scoped to this repository, and to the
relevant branch or environment where applicable.

## What is not automated

Neither workflow runs `terraform apply`. Applying changes is still a manual
step; these workflows only validate the configuration and preview the plan on
a pull request.

## Troubleshooting

- **Validate fails, plan not reached:** fix the configuration first — this is
  a syntax or consistency error that needs no AWS access to reproduce locally
  with the commands above.
- **Validate passes, plan fails at the credentials step:** check that the
  `AWS_ROLE_ARN` and `AWS_REGION` secrets are set and that the IAM role trust
  policy allows this repository's OIDC token.
- **Plan fails during init:** the backend/state configuration is unreachable
  with the assumed role; validate cannot catch this because it runs with
  `-backend=false`.
