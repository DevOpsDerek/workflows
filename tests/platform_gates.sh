#!/usr/bin/env bash
# Proves that the platform workflows fail when they should. Each case takes the real
# script from a workflow step, breaks one thing, and expects that step to refuse it.
#
#   tests/platform_gates.sh [terraform] [kubernetes] [container]
#
# Needs yq (v4) and the tools that each group uses.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fixtures="${root}/tests/fixtures/platform"
export GITHUB_WORKSPACE="" RUNNER_TEMP="" GITHUB_OUTPUT="" GITHUB_STEP_SUMMARY=/dev/null
failures=0 cases=0

# A clean copy of the fixtures for each case, so that no case affects another.
fresh() {
  GITHUB_WORKSPACE="$(mktemp -d)"
  RUNNER_TEMP="$(mktemp -d)"
  GITHUB_OUTPUT="${RUNNER_TEMP}/output"
  mkdir -p "${RUNNER_TEMP}/rendered"
  cp -R "${fixtures}/." "${GITHUB_WORKSPACE}/"
  cd "${GITHUB_WORKSPACE}"
}

# run <workflow> <step name>: run that step's script as GitHub would.
run() {
  local script
  script="$(STEP="$2" yq -r '.jobs[].steps[] | select(.name == strenv(STEP)) | .run' "${root}/.github/workflows/$1.yml")"
  [[ -n "${script}" && "${script}" != null ]] || { echo "No step named '$2' in $1.yml" >&2; exit 2; }
  bash -eo pipefail -c "${script}"
}

accepts() {
  local description="$1" output
  shift
  cases=$((cases + 1))
  if output="$("$@" 2>&1)"; then
    echo "OK: accepts ${description}"
  else
    printf 'FAIL: refused %s\n%s\n' "${description}" "${output}"
    failures=$((failures + 1))
  fi
}

# refuses <description> <text that must appear> <command...>
# The text matters: without it, a typo that breaks the step would look like a pass.
refuses() {
  local description="$1" expected="$2" output
  shift 2
  cases=$((cases + 1))
  if output="$("$@" 2>&1)"; then
    printf 'FAIL: accepted %s\n%s\n' "${description}" "${output}"
    failures=$((failures + 1))
  elif [[ "${output}" != *"${expected}"* ]]; then
    printf 'FAIL: refused %s, but for another reason\n%s\n' "${description}" "${output}"
    failures=$((failures + 1))
  else
    echo "OK: refuses ${description}"
  fi
}

terraform_gates() {
  echo "== terraform-checks.yml"
  export ROOTS=terraform TEST_DIRECTORIES=terraform CONFIG=terraform/.tflint.hcl

  fresh
  accepts "good code" run terraform-checks "Validate each root"
  accepts "passing tests" run terraform-checks "Run the tests"
  accepts "lint-free code" run terraform-checks "Lint every directory"

  fresh
  printf 'variable "x" {\ntype=string\n}\n' > terraform/bad.tf
  refuses "unformatted code" "bad.tf" run terraform-checks "Check formatting"

  fresh
  printf 'output "x" {\n  value = var.missing\n}\n' > terraform/bad.tf
  refuses "code that is not valid" "undeclared input variable" run terraform-checks "Validate each root"

  fresh
  ROOTS=../outside refuses "a directory outside the repository" "inside the repository" run terraform-checks "Validate each root"
  ROOTS="" refuses "an empty list of roots" "nothing was checked" run terraform-checks "Validate each root"

  fresh
  sed -i 's/output.replicas == 2/output.replicas == 3/' terraform/tests/replicas.tftest.hcl
  refuses "a failing test" "The default should be two" run terraform-checks "Run the tests"

  fresh
  rm -r terraform/tests
  refuses "a directory with no tests" "No .tftest.hcl files" run terraform-checks "Run the tests"

  fresh
  printf 'variable "unused" {\n  description = "Nobody reads this."\n  type        = string\n}\n' > terraform/bad.tf
  refuses "an unused variable" "terraform_unused_declarations" run terraform-checks "Lint every directory"

  RESULTS="success success success success" accepts "four passing checks" run terraform-checks "Check results"
  RESULTS="success failure success success" refuses "a failed check" "did not pass" run terraform-checks "Check results"
  RESULTS="success skipped success success" refuses "a skipped check" "did not pass" run terraform-checks "Check results"
}

render() { run kubernetes-checks "Lint and render the chart"; }
chart_against_policy() { render && run kubernetes-checks "Check the chart passes the policies"; }
chart_against_alerts() { render && run kubernetes-checks "Test the alerts"; }

kubernetes_gates() {
  echo "== kubernetes-checks.yml"
  export CHART=chart VALUES="" RELEASE_NAME=web NAMESPACE=team-a POLICIES=policies POLICY_VALUES="" \
    POLICY_TESTS=policy-tests EXPECTED_EXCLUSIONS=0 ALERT_TESTS=alerts_test.yaml

  fresh
  accepts "valid inputs" run kubernetes-checks "Check the inputs"
  accepts "a chart that meets the policy" chart_against_policy
  accepts "policies that behave as tested" run kubernetes-checks "Test the policies"
  accepts "alerts that behave as tested" chart_against_alerts
  CHART="" POLICY_TESTS="" refuses "nothing to check" "nothing is checked" run kubernetes-checks "Check the inputs"
  CHART="" refuses "alert tests with no chart" "set chart too" run kubernetes-checks "Check the inputs"
  VALUES=/etc/passwd refuses "a file outside the repository" "inside the repository" run kubernetes-checks "Check the inputs"

  fresh
  sed -i 's/runAsNonRoot: true/runAsNonRoot: false/' chart/values.yaml
  refuses "a chart that breaks the policy" "does not pass the policies" chart_against_policy

  fresh
  NAMESPACE=elsewhere refuses "a policy that matches nothing" "no policy applied" chart_against_policy

  fresh
  sed -i 's/runAsNonRoot: true/runAsNonRoot: false/' policies/require-non-root.yaml
  refuses "a weakened policy" "Want pass, got fail" run kubernetes-checks "Test the policies"

  fresh
  sed -i 's/team-\*/other-*/' policies/require-non-root.yaml
  refuses "a policy that no longer applies" "excluded" run kubernetes-checks "Test the policies"

  fresh
  sed -i 's/for: 1m/for: 1h/' chart/templates/alerts.yaml
  refuses "an alert that is too slow to fire" "FAILED" chart_against_alerts

  fresh
  sed -i 's/alerts: true/alerts: false/' chart/values.yaml
  refuses "a chart that has lost its alerts" "no alerts to test" chart_against_alerts
}

container_gates() {
  echo "== container-release.yml"
  export IMAGE_NAME=gate-test TAGS="" PUBLISH=false GITHUB_EVENT_NAME=push GITHUB_SHA=0123456789abcdef0123 \
    IMAGE=gate-test:local BUILD_COMMAND="" CONTEXT=image DOCKERFILE=image/Dockerfile \
    GITHUB_SERVER_URL=https://github.com GITHUB_REPOSITORY=DevOpsDerek/workflows

  fresh
  accepts "a valid image name" run container-release "Check the inputs"
  accepts "a good Dockerfile" run container-release "Build"
  accepts "an image with a normal user" run container-release "Refuse an image that runs as root"
  PUBLISH=true GITHUB_EVENT_NAME=pull_request refuses "publishing from a pull request" "cannot be published from a pull request" run container-release "Check the inputs"
  IMAGE_NAME='Bad Name' refuses "an invalid image name" "not a valid image name" run container-release "Check the inputs"
  TAGS='ok
bad tag' refuses "an invalid tag" "not a valid tag" run container-release "Check the inputs"
  BUILD_COMMAND=true IMAGE=never-built:local refuses "a build that makes no image" "did not create" run container-release "Build"
  TEST_COMMAND="false" refuses "a failing test" "" run container-release "Test"

  local user
  for user in root 0 0:0 root:root; do
    fresh
    sed -i "s/USER 10001/USER ${user}/" image/Dockerfile
    run container-release "Build" >/dev/null 2>&1
    refuses "an image that runs as '${user}'" "runs as root" run container-release "Refuse an image that runs as root"
  done
  fresh
  sed -i '/USER/d' image/Dockerfile
  run container-release "Build" >/dev/null 2>&1
  refuses "an image with no user set" "runs as root" run container-release "Refuse an image that runs as root"
}

groups=("$@")
[[ ${#groups[@]} -gt 0 ]] || groups=(terraform kubernetes container)
for group in "${groups[@]}"; do "${group}_gates"; done

echo
if [[ "${failures}" -gt 0 ]]; then
  echo "${failures} of ${cases} cases failed." >&2
  exit 1
fi
echo "All ${cases} cases behaved as expected."
