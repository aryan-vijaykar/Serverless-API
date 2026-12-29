# GitHub Actions OIDC Trust Policy Example

This document gives an example AWS IAM role trust policy for the GitHub
Actions OpenID Connect (OIDC) authentication used by this repository's
Terraform plan workflow (`.github/workflows/terraform-plan.yml`).

With OIDC, GitHub issues a short-lived JSON Web Token for each workflow
run, and AWS exchanges that token for temporary credentials. This replaces
long-lived AWS access keys stored as repository secrets: there is no static
key to leak, rotate, or forget about.

> **Note:** This is an example/template. `<ACCOUNT_ID>` is a placeholder
> that must be replaced with a real AWS account ID before use. Nothing here
> describes or claims anything about a specific live AWS account.

## Prerequisites

1. An IAM OIDC identity provider for GitHub in the AWS account, with the
   provider URL `token.actions.githubusercontent.com` and audience
   `sts.amazonaws.com`.
2. An IAM role whose ARN is stored in this repository as the
   `AWS_ROLE_ARN` Actions secret.
3. Workflow permissions that let the job request an OIDC token:

   ```yaml
   permissions:
     id-token: write
     contents: read
   ```

   The workflow then passes `role-to-assume: ${{ secrets.AWS_ROLE_ARN }}`
   to `aws-actions/configure-aws-credentials`.

## Example trust policy

Attach a policy like the following as the **trust policy** of the IAM role:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "GitHubActionsMainBranch",
      "Effect": "Allow",
      "Principal": {
        "Federated": "arn:aws:iam::<ACCOUNT_ID>:oidc-provider/token.actions.githubusercontent.com"
      },
      "Action": "sts:AssumeRoleWithWebIdentity",
      "Condition": {
        "StringEquals": {
          "token.actions.githubusercontent.com:aud": "sts.amazonaws.com",
          "token.actions.githubusercontent.com:sub": "repo:aryan-vijaykar/Serverless-API:ref:refs/heads/main"
        }
      }
    }
  ]
}
```

Replace `<ACCOUNT_ID>` with the ID of the AWS account that owns the role.

## What each condition does

- **`aud` (audience)** must equal `sts.amazonaws.com`. This confirms the
  token was minted for AWS Security Token Service, not for some other
  service that also accepts GitHub-issued tokens.
- **`sub` (subject)** identifies where the token came from. The value above
  scopes the role to exactly one source:
  `repo:aryan-vijaykar/Serverless-API:ref:refs/heads/main` — runs of this
  repository on the `main` branch only. Other repositories, forks, and
  other branches cannot assume the role.
- Using `StringEquals` (rather than a wildcard `StringLike`) keeps the
  match exact, so look-alike repository or branch names do not slip in.

### Scoping to an environment or pull requests instead

If a workflow job declares a GitHub environment, its subject becomes:

```text
repo:aryan-vijaykar/Serverless-API:environment:<environment-name>
```

Environment scoping pairs well with environment protection rules such as
required reviewers, and is a good fit for an apply/deploy role.

For pull request runs the subject is:

```text
repo:aryan-vijaykar/Serverless-API:pull_request
```

Be careful with this form: it is broader, because it matches pull request
runs generally rather than one protected branch. Only use it with a
read-only, plan-only role, and never for a role that can change
infrastructure. Prefer branch or environment scoping whenever possible.

## Least privilege

The trust policy only controls **who** can assume the role; it grants no
AWS permissions by itself. Attach only the permission policies the job
actually needs:

- A Terraform **plan** role needs read access to the resources Terraform
  refreshes, plus access to the state backend if one is configured.
- Keep **plan and apply roles separate**. The plan role can be assumable
  more broadly (for example from pull requests), while the apply role
  should be restricted to `main` or a protected environment and hold the
  write permissions.
- Avoid `AdministratorAccess` for either role; scope permissions to the
  services this stack manages (Lambda, API Gateway, Aurora/RDS, S3, IAM
  roles for the function, and CloudWatch Logs).

## Troubleshooting

| Symptom | Likely cause | What to check |
| --- | --- | --- |
| `Not authorized to perform sts:AssumeRoleWithWebIdentity` | The token's `sub` or `aud` does not match the trust policy | Compare the condition values character-for-character with the repository, branch/environment, and `sts.amazonaws.com` |
| Workflow cannot request an OIDC token ("Unable to get ACTIONS_ID_TOKEN_REQUEST_URL" or similar) | Missing `id-token: write` permission | Add the `permissions` block shown above to the workflow or job |
| `Could not assume role` / role not found errors | Wrong or stale `AWS_ROLE_ARN` secret | Confirm the secret contains the full role ARN from the correct account |
| `No OpenIDConnect provider found in your account` | The GitHub OIDC provider has not been created in the AWS account | Create the IAM OIDC provider for `token.actions.githubusercontent.com` with audience `sts.amazonaws.com` |

When debugging, check the workflow run's branch and event first: a run
triggered from a feature branch or a pull request will not match a
`main`-only subject, which is the trust policy working as intended.
