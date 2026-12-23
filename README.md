# Reusable workflows

[![Test reusable lint callers](https://github.com/DevOpsDerek/workflows/actions/workflows/test-lint-callers.yml/badge.svg)](https://github.com/DevOpsDerek/workflows/actions/workflows/test-lint-callers.yml)

One place for the checks my repositories share. Fix or improve a check once, and each repository picks it up when it moves to the new version.

## Use one

Add this to `.github/workflows/lint.yml` in your repository:

```yaml
name: Lint

on:
  pull_request:

permissions:
  contents: read

jobs:
  terraform:
    uses: DevOpsDerek/workflows/.github/workflows/lint-terraform.yml@<commit>
    with:
      terraform-version: 1.15.6
      working-directory: infra
```

Replace `<commit>` with the full ID of the [latest commit](https://github.com/DevOpsDerek/workflows/commits/main). A branch or tag can be moved to different code without you knowing. A commit cannot.

## What is here

| Workflow | What it checks |
| --- | --- |
| `lint-terraform.yml` | Formatting and validation, with no cloud access |
| `lint-helm.yml` | Helm charts |
| `lint-shell.yml` | Shell scripts, with ShellCheck |
| `lint-powershell.yml` | PowerShell, with PSScriptAnalyzer |
| `lint-python-ruff.yml` | Python style and formatting |
| `lint-go.yml`, `lint-rust.yml`, `swiftlint.yml` | Go, Rust and Swift |
| `lint-markdown.yml` | Markdown style |
| `markdown-link-check.yml` | Broken links, inside the repository and optionally on the web |
| `validate-agentic-workflows.yml` | GitHub Actions files, and any AI agent workflows |
| `run-checked-script.yml` | One test or script, on an exact language version |

The [catalogue](docs/catalog.md) lists every input. All of them:

- need read-only access and no secrets
- pin every action they use to a full commit
- use exact tool versions, so a result does not change by itself

## How it is tested

Every pull request runs each lint workflow against sample files. Separate tests check that inputs, defaults and permissions have not changed by accident, because other repositories rely on them.

## Changing one

- Add inputs with a default, so existing users are not affected.
- Removing or renaming an input breaks other repositories. Update the repositories that use it in the same piece of work.
- [Compatibility notes](docs/compatibility.md) · [Agent workflow patterns](docs/agentic-patterns.md)

## Licence

[MIT](LICENSE)
