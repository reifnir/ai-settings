---
name: makefile-standards
description: The user's Makefile conventions and the rules for running make. Load before writing, changing or reviewing a Makefile (or makefile), and before running any make target.
---

# Makefile standards

Apply these rules whenever you write, change or review a Makefile. When reviewing, report every departure from them. When changing a Makefile, bring the whole file into line; Makefiles are small enough that a partial fix leaves it inconsistent.

## The default target is a help menu

Running `make` with no target prints a menu. It never does work.

- Set `.DEFAULT_GOAL := help` and make `help` the first target after the settings.
- `help` has no prerequisites and needs no credentials, environment or inputs, so it always works.
- The menu has these parts, in order:
  1. A usage line: `Usage: make <command> [INPUT=<value>]`, naming each input.
  2. `Commands:` with every target a person runs, one line each, names aligned, with a short description of what it does (including what it runs first, such as "Init, then...").
  3. The inputs: what each one means, which are required, and the default of each optional one.
  4. `Examples:` with real, copy-pasteable invocations: at least one per command that takes inputs, using real values (an actual account name, not `<name>`).
  5. What to do first, such as the login command, when the targets need it.
- Internal targets (`check-*`) aren't listed.
- Adding, removing or renaming a target means updating `help` and `.PHONY` in the same change.

Write the menu with one `printf '%s\n'`, one argument per line. Use single quotes, and double quotes only for a line that contains an apostrophe:

```make
help:
	@printf '%s\n' \
	  'Usage: make <command> ACCOUNT_NAME=<AWS account name>' \
	  '' \
	  'Commands:' \
	  '  help      Show this message (the default when no command is given)' \
	  "  init      Initialize Terraform against the account's state" \
	  '  plan      Init, then show what Terraform would change in the account' \
	  '  apply     Init, plan, and apply the account once you approve the plan' \
	  '' \
	  'ACCOUNT_NAME is required. Examples:' \
	  '  make plan ACCOUNT_NAME=Reifnir-Prod' \
	  '  make apply ACCOUNT_NAME=Reifnir-Delivery' \
	  '' \
	  'Log in first with: aws sso login --profile delivery'
```

## Layout

In this order:

1. **Header comment:** what the Makefile is for (for example "local equivalents of the init, plan and apply steps in .gitlab-ci.yml"), two or three example invocations, and where credentials come from (profile, `.envrc`).
2. **Variables and exports** (see below).
3. **Shell settings:**

   ```make
   # Each recipe runs as one shell, so values it looks up last through it.
   SHELL := bash
   .SHELLFLAGS := -euo pipefail -c
   .ONESHELL:
   ```

   With `.ONESHELL`, a leading `@` on a recipe's first line silences the whole recipe, and shell variables set on one line are still there on the next.
4. **`.DEFAULT_GOAL := help`** and one `.PHONY:` line naming every target that isn't a file.
5. **`help`**, then the `check-*` targets, then the work targets in the order they're normally run (`init`, `validate`, `plan`, `apply`).

Keep the project's existing file name (`Makefile` or `makefile`); don't rename it in passing.

## Variables

- `:=` for fixed values. Write the literal when it doesn't vary: the state bucket, the project URL, the profile.
- `?=` only for inputs a person may override on the command line, and only when a wrong default is harmless (for example, which account a plan looks at).
- **Inputs where a wrong value does damage have no default.** A `check-*` target fails with a message that shows the right invocation:

  ```make
  # No default: applying the wrong account replaces its roles' trust.
  check-account:
  	@if [ -z "$(ACCOUNT_NAME)" ]; then
  	  echo "ACCOUNT_NAME is required, e.g. make $(firstword $(MAKECMDGOALS)) ACCOUNT_NAME=Reifnir-Delivery" >&2
  	  exit 1
  	fi
  ```

- `=` (recursive) only when the value must expand late, for example a state key built from an input.
- `export` what the tools read (`AWS_PROFILE`, `TF_VAR_*`), with a comment when the value isn't obvious (for example why the local role differs from the pipeline's).

## Secrets and environment

- **Never write a secret in the Makefile.** Read it from the environment (`.envrc` and direnv, or the shell).
- A `check-env` target makes the targets that need secrets fail first, naming the missing variable and where to set it:

  ```make
  check-env:
  	@for v in TF_VAR_gitlab_token; do
  	  [ -n "$$(printenv $$v)" ] || { echo "$$v is not set (see .envrc)" >&2; exit 1; }
  	done
  ```

- When a target needs a login (AWS SSO, for example), check it up front and print the login command instead of letting the tool fail with an unrelated error.

## Recipes

- **Mirror the pipeline.** A local target runs the same commands, flags, state location and variables as the CI job it stands in for. The only differences are where credentials come from, plus anything the header comment explains. When the pipeline changes, the Makefile changes in the same commit.
- Make work targets depend on what they need (`plan: check-env init`) so a single command works from a fresh clone.
- Pass `-input=false` (or the tool's equivalent) wherever a prompt would only hang or surprise. Leave input on where the prompt is the safety check (`terraform apply` without a saved plan, which plans again and asks for `yes`).
- Put recipe lines shared by several targets in a `define ... endef` block and call it with `@$(name)`. Don't copy them.
- Errors go to stderr (`>&2`) and say what to do next, not only what went wrong.
- `$(VAR)` is a make variable; `$$var` is a shell variable. Recipe lines start with a tab; continuation lines inside a recipe may add spaces after the tab.
- Comment any recipe line that does something surprising, such as deleting a saved backend file, and say why.

## Running make

- Run `make`, `make help` and `make -n <target>` (dry run) without asking.
- Run targets whose commands are read-only under the other standards (for example `init`, `validate` and `plan` under terraform-standards) without asking.
- **Never run a target that applies, destroys or deploys** (`apply`, `destroy`, `deploy`, or anything that wraps them). Give the user the exact `make` command to run.
- After changing a Makefile, run `make` to check the menu, and `make -n` on each changed target to check it expands as intended.
