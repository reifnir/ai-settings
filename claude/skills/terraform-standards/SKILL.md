---
name: terraform-standards
description: The user's Terraform standards and the rules for running Terraform commands. Load before reading, reviewing, writing, refactoring or planning any Terraform (.tf, .tfvars, .terraform.lock.hcl), and before running any terraform command.
---

# Terraform standards

Apply these rules whenever you review, write or change Terraform. When reviewing, report every departure from them. When changing code, bring the code you touch into line, and mention (don't silently fix) departures elsewhere in the module.

## Running Terraform

- **Never run `terraform apply` or `terraform destroy`**, with or without `-auto-approve`, and never through a wrapper, script or Makefile target that runs them. The user runs these by hand, or automation runs them. When an apply is needed, say so and give the exact command for the user to run.
- **Run read-only commands without asking:** `fmt -check`, `validate`, `plan`, `show`, `output`, `state list`, `state show`, `providers`, `version`, `graph`, `console`, `workspace list`/`show`, `test` (only for tests that use `command = plan`), and `init` (provider download and backend config only; this includes `init -upgrade`, which only rewrites the local lock file).
- **Ask the user explicitly before any command that changes state or remote infrastructure,** and wait for a yes. This covers `import`, `state mv`, `state rm`, `state push`, `state replace-provider`, `taint`, `untaint`, `force-unlock`, `refresh`, `apply -refresh-only`, `init -migrate-state`, `init -reconfigure` against an existing backend, `workspace new`/`delete`/`select`, and `test` that applies. Say what the command will change before asking.
- **Use the Terraform MCP server** (`terraform` in the user's MCP config, running `hashicorp/terraform-mcp-server` in Docker) to look up providers, resources, data sources, arguments and modules, in preference to recall or web search. See "Starting the Terraform MCP server" below.

## Starting the Terraform MCP server

Do this at the start of any task that needs Terraform expertise, before answering from memory.

1. **If the `terraform` MCP tools are already available in this session, use them.** You're done.
2. **Otherwise, check whether Docker is running:** `docker info --format '{{.ServerVersion}}'`. This is read-only; run it without asking.
3. **If Docker isn't running, ask the user to start it** (Docker Desktop on Windows/WSL, or the Docker service on Linux). Offer the command if they'd like you to run it, and run it only after they say yes.
4. **Once Docker is running, the MCP server still has to connect.** Claude Code only starts MCP servers at session start, so ask the user to run `/mcp` and reconnect `terraform`, or restart the session.
5. **Until then, you can query the server directly through Docker** (read-only, no need to ask). Send JSON-RPC on stdin and keep stdin open until it answers:

   ```bash
   ( printf '%s\n' \
       '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"claude","version":"0"}}}' \
       '{"jsonrpc":"2.0","method":"notifications/initialized"}' \
       '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"<tool>","arguments":{...}}}'
     sleep 5 ) \
   | timeout 30 docker run -i --rm hashicorp/terraform-mcp-server:1.4.1 2>/dev/null \
   | jq -r 'select(.id==2) | .result.content[]?.text'
   ```

   To get the tool names and argument schemas, send `"method":"tools/list"` (id 2) in place of the `tools/call`. Use the same image tag as the `terraform` entry in `~/.claude.json`.
6. **If Docker isn't available, say so once** and fall back to the provider documentation on registry.terraform.io.

The server logs an error that it can't find `credentials.tfrc.json` and turns off its HCP Terraform / Terraform Enterprise tools. That's expected; only the Registry tools are needed.

## Versions and locking

- `required_version = ">= 1.11"` in every module, so ephemeral values and write-only arguments are available.
- **Root modules that aren't reused:** give each provider a `source` in `required_providers` but no `version` constraint. The committed `.terraform.lock.hcl` pins versions. Commit the lock file.
- **Modules meant to be reused in other projects:** put version constraints in `required_providers`. Don't commit a lock file for them.

## File layout

Group resources by logical concept, not by resource type. A KMS key lives in the file for the data it encrypts, not in `kms.tf`. A bucket policy lives with its bucket, and an IAM role with the thing that assumes or uses it. Name concept files after the concept (`state-bucket.tf`, `gitlab-oidc.tf`), not after resource types (`s3.tf`, `iam.tf`).

File names are kebab case: lowercase words separated by dashes, never underscores (`delivery-execution-role.tf`, not `delivery_execution_role.tf`). The same goes for `.tftpl` templates, `.tfvars` files and module directories. This applies to file and directory names only. Identifiers inside HCL (resource, data source, variable, local and output names) keep Terraform's snake_case convention.

Reserved filenames:

| File | Contents |
|---|---|
| `backend.tf` | The `terraform {}` block: `required_version`, `required_providers`, `backend` |
| `providers.tf` | `provider` blocks, including `default_tags` |
| `references.tf` | Data sources and other look-ups of external resources used by **more than one** concept |
| `locals.tf` | Locals (especially projections) used by **more than one** concept |
| `variables.tf` | All `variable` blocks |
| `outputs.tf` | All `output` blocks |

A data source or local used by only one concept goes in that concept's file, not in `references.tf` or `locals.tf`. When a second concept starts using it, move it.

## Variables

- **If a value doesn't vary, it isn't a variable.** Don't create a variable unless the value is meant to differ between environments or deployments. Write the literal, or a local if it's used in several places. Don't add an abstraction (a variable, a module, a `for_each` over one item) until something needs it.
- **No environment maps and no environment ternaries.** `lookup(var.settings, var.environment)`, `local.config[terraform.workspace]` and `var.environment == "prod" ? 3 : 1` are signs of a missing variable. Use a variable set per environment through its tfvars instead.
- Every variable sets `description`, `type` and `nullable` explicitly (its name is the block label).
- `nullable = true` only for variables that are explicit overrides of default behavior, where `null` means "use the default behavior". Everything else is `nullable = false`.

```hcl
variable "state_bucket_name" {
  description = "Name of the S3 bucket that holds this account's Terraform state."
  type        = string
  nullable    = false
}

variable "kms_key_arn_override" {
  description = "Customer-managed KMS key to use instead of the module's own key. Null uses the module's key."
  type        = string
  nullable    = true
  default     = null
}
```

## Secrets

- Prefer passing no secret at all. When something can be resolved at runtime (a Secrets Manager or SSM ARN, an IAM role, a reference the consumer reads itself), pass that reference instead of the value.
- When a secret does pass through Terraform, mark the variable `ephemeral = true` and send it to write-only arguments (`*_wo`) or ephemeral resources, so it never lands in state or plan files.

## AWS backend

Every S3 backend sets `encrypt = true` and `use_lockfile = true`. Don't use a DynamoDB lock table.

```hcl
terraform {
  required_version = ">= 1.11"

  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
  }

  backend "s3" {
    bucket       = "..."
    key          = "..."
    region       = "..."
    encrypt      = true
    use_lockfile = true
  }
}
```

## Tags

Set `default_tags` on every AWS provider block (including aliased ones) so that every taggable resource gets them:

```hcl
provider "aws" {
  region = "us-east-1"

  default_tags {
    tags = {
      "Application" = "<application name>"
      "Environment" = var.environment
      "Managed By"  = "Terraform - DO NOT ALTER MANUALLY"
      "Project URL" = var.project_url
    }
  }
}
```

`Application` is a literal for the application the module belongs to. `Environment` comes from a variable when the module is deployed to more than one environment, and is a literal when there is only one.

`Project URL` is the GitLab project that deploys the module, so anyone looking at a resource can find its code. It comes from GitLab's predefined `CI_PROJECT_URL` variable, which Terraform can't read directly, so every root module declares this variable:

```hcl
variable "project_url" {
  description = "URL of the GitLab project that deploys this module (GitLab's CI_PROJECT_URL). Used for the Project URL default tag."
  type        = string
  nullable    = false
}
```

and the pipeline passes it in through the environment, in `.gitlab-ci.yml`:

```yaml
variables:
  TF_VAR_project_url: $CI_PROJECT_URL
```

Give the variable no default, so a run that doesn't set it fails instead of tagging resources wrongly. For a local plan, set `TF_VAR_project_url` to the project's GitLab URL. A reusable module doesn't declare `project_url`; it inherits the tag from its caller's provider. For resources that `default_tags` doesn't reach (for example, tags propagated to instances by an Auto Scaling group, or resources created by another service), set the same tags explicitly.

## Scanning with checkov

- **All infrastructure as code is scanned with checkov**: Terraform, and any CloudFormation, Kubernetes, Dockerfile or other IaC files in the project. The shared GitLab pipeline runs it before plan, and a failed scan blocks apply.
- **Run checkov before saying a change is ready**, the same way the pipeline does. It's read-only; run it without asking:

  ```bash
  docker run --rm -v "$PWD:/src:ro" -w /src --entrypoint="" bridgecrew/checkov:latest \
    checkov --directory /src/<terraform dir> --compact --quiet
  ```

- **Fix a finding rather than ignore it** whenever the fix is reasonable.
- **Every ignored finding needs a justification.** Skip it inline on the resource it applies to, never globally (no `--skip-check`, no `.checkov.yaml` skip list), and give the reason after the check ID:

  ```hcl
  resource "aws_cloudformation_stack" "example" {
    #checkov:skip=CKV_AWS_124:Automation falls down immediately when this stack fails, so a failure can't go unnoticed.
    ...
  }
  ```

  A skip with no reason, or a reason that only restates the check ("not needed", "false positive"), isn't acceptable. Say why the risk doesn't apply here. If you don't know the reason, ask the user rather than inventing one.

## Other rules

- **Use `jsonencode` only when no first-class resource or data source will do.** For IAM, use `data "aws_iam_policy_document"`, including for bucket, key and trust policies.
- **Avoid `local-exec` (and `remote-exec`) provisioners.** Look for a resource, a data source or a provider feature first. If one really is needed, explain why in a comment next to it.
