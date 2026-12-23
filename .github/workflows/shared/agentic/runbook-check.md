---
import-schema:
  alerts:
    type: string
    required: true
    description: Repository path of the alert rules.
  runbook:
    type: string
    required: true
    description: Repository path of the runbook, a file or a directory.
safe-outputs:
  report-failed-jobs: false
  report-failure-as-issue: false
  missing-tool:
    create-issue: false
  missing-data:
    create-issue: false
  report-incomplete:
    create-issue: false
  noop:
    report-as-issue: false
  create-issue:
    max: 1
    title-prefix: "[Runbook check] "
    close-older-issues: true
---

Check that someone woken by an alert would be helped by its runbook. The alert
rules are in `${{ github.aw.import-inputs.alerts }}` and the runbook is in
`${{ github.aw.import-inputs.runbook }}`.

For every alert, compare the rule with its runbook entry and look for:

- an alert with no entry, or an entry for an alert that no longer exists
- a threshold, duration, severity or target in the runbook that differs from the rule
- a command naming a resource, namespace, label or file that this repository does
  not define
- a cause or fix that the current configuration rules out
- a first step that does not help to confirm what the alert claims

Open one issue only if you find a real mismatch. List each with the alert, both
file locations, what each one says, and the smallest correction. Put first what
would cost the most time during an incident. Do not report wording, style or
missing detail that would not mislead anyone.

If everything matches, open nothing. You have not run any command or seen the live
system, so say when a point needs checking there. Do not edit files or alerts.
