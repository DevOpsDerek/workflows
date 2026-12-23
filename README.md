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

### Platform workflows

Each one is a whole quality gate in a single call.

| Workflow | What it does |
| --- | --- |
| `terraform-checks.yml` | Format, validate, test with mocked providers, TFLint and Trivy. Fails if a directory has no tests |
| `container-release.yml` | Build, test and scan an image, and refuse one that runs as root. When publishing, sign it and attach its build record and contents list (SBOM) |
| `kubernetes-checks.yml` | Render a Helm chart, then test admission policies and alerts against what it really produces |

### Single checks

| Workflow | What it checks |
| --- | --- |
| `lint-terraform.yml` | Formatting and validation only |
| `lint-helm.yml` | Helm charts |
| `lint-shell.yml` | Shell scripts, with ShellCheck |
| `lint-powershell.yml` | PowerShell, with PSScriptAnalyzer |
| `lint-python-ruff.yml` | Python style and formatting |
| `lint-go.yml`, `lint-rust.yml`, `swiftlint.yml` | Go, Rust and Swift |
| `lint-markdown.yml` | Markdown style |
| `markdown-link-check.yml` | Broken links, inside the repository and optionally on the web |
| `validate-agentic-workflows.yml` | GitHub Actions files, and any AI agent workflows |
| `run-checked-script.yml` | One test or script, on an exact language version |

The [catalogue](docs/catalog.md) lists every input. All of them pin each action to a full commit and use exact tool versions, so a result does not change by itself. They need read-only access and no secrets. The one exception is `container-release.yml` when it publishes, and it refuses to do that from a pull request.

### Agent workflows

Some review work needs judgement, not a yes or no. These are reusable parts for [GitHub Agentic Workflows](https://github.github.io/gh-aw/). Each one is read-only and can make one small, visible suggestion for a person to act on.

| Component | What it can do |
| --- | --- |
| `infrastructure-review` | Comment on what a Terraform change would do to something already running |
| `update-review` | Comment on whether a dependency update could break this repository |
| `runbook-check` | Open an issue when alerts and their runbook no longer agree |
| `ci-failure-diagnosis` | Open an issue explaining a failed build |
| `issue-triage` | Comment with a summary and a suggested label |
| `test-quality`, `documentation-upkeep` | Open a draft pull request that can only touch tests or documentation |

None can merge, deploy, or change settings. [How to add one](docs/agentic-patterns.md).

## How it is tested

Every pull request runs the workflows against sample files, the way another repository would call them.

A check that never fails is worthless, so [platform_gates.sh](tests/platform_gates.sh) also breaks things on purpose: a weakened policy, an alert that fires too late, an image that runs as root, a test folder with no tests. Each one must be refused, and for the right reason.

Separate tests check that inputs, defaults and permissions have not changed by accident, and that every agent stays read-only, because other repositories rely on them.

## Changing one

- Add inputs with a default, so existing users are not affected.
- Removing or renaming an input breaks other repositories. Update the repositories that use it in the same piece of work.
- [Compatibility notes](docs/compatibility.md) · [Agent workflow patterns](docs/agentic-patterns.md)

## Licence

[MIT](LICENSE)
