---
name: production-issues
description: Use when the user explicitly asks to run the named Production Issue Detector, produce persisted Production Issue records, or inspect, rank, fix, comment on, resolve, ignore, or reopen saved Production Issues. Do not use for ad-hoc failure analysis.
---

# Production Issues

## Detector Runs

If this is the active Production Issue Detector, follow the detector playbook already supplied in the run instructions. Otherwise, direct requests to discover and persist new issues to the configured detector on the Issues page; do not perform its issue writes in ordinary chat.
Ad-hoc failure analysis does not invoke the detector.

## Saved Production Issue Records

This workflow operates on already-saved Production Issue records: ranking them, explaining one from the evidence already attached to it, and changing its state. Producing new issue records belongs in a detector run.

### Rank By Impact

One issue list call returns everything the ranking needs — status, priority, activity, evidence count, first and last seen. Rank from that; do not call the issue read per issue to decide the order, only for the leaders you are going to report.
Rank in this order: last seen inside the asked-about window is a gate, not a tiebreak — say which stale issues you dropped. Then priority, then a growing blast radius over a static one, then evidence count. Break ties on recency.

### Root-Cause One Issue

When the request names an issue, read it. Its cited items are the evidence: the detector already localized the failure, so load what it cites and explain from that: traces and spans for a trace issue, or the cited messages in `conversations.timeline` for a conversation issue. Do not re-search for the cohort, and do not re-triage the span tree from the root. Widen to a population count only when the fix decision turns on how widespread it is, and say so.
Suggesting a fix is not a write. Propose it in the answer; persist nothing unless asked.
When the question is what issue detection can find rather than what it found, answer from the documented detection surface and its limits. Do not query customer data because a template was shown before traces arrived.

### Fix An Issue

Follow this only when `report_issue_fix` is available; it is enabled per organization. Without it, propose the fix in your answer and leave the issue's status alone.

When the user asks you to fix a saved issue in their code, the issue moves through `fix_in_progress`, `monitored` by a Judge, and `resolved`:

1. Read the issue and confirm from its cited evidence that the failure maps to a code change. If it doesn't, say so and recommend dismissing it or monitoring it with a Judge instead.
2. Call `report_issue_fix` with `stage: "started"` when you begin, unless a linked pull request already moved the issue to `fix_in_progress`.
3. Before changing code, build a regression test suite for the issue (see Regression Test) and confirm it fails on the current code.
4. Make the smallest fix for the root cause. Run the same published suite version again and confirm every case passes.
5. In the pull request description, put the line `Judgment-Issue: <issue URL>`, where the issue URL is the project page link plus `issues/<issue_id>`, which CI uses to link the pull request to the issue, plus the suite and run links. Repeat the links in your summary.
6. When the linked pull request merges, CI records the fix as shipped. Call `report_issue_fix` with `stage: "shipped"` yourself only when the fix shipped without a linked pull request and the user confirms it merged or deployed. Then offer to verify the fix in production by moving the issue to `monitored` with the Judge from the regression suite (see Write Boundary).

#### Regression Test

Build it with the `build-test-suite` skill. Name the suite `<issue_key>: <title>`, build the cases from the issue's cited evidence, and grade with the judge behind its label evidence when there is one.

### Read Boundary

Use the issue list to list saved issues and the issue read for one issue's details and event history. On a production-issue detail page, use the selected entity_id instead of asking which issue the user means.
When presenting an issue, cite the saved record with a production-issue citation using its real issue_id. Keep supporting trace, span, label, session, or metric evidence distinct from the issue record itself. A label citation still uses type `behavior` and `behavior_id`.

### Write Boundary

Use `update_issue` with `message` only when the user asks to add a comment. After an investigation, ask before persisting the summary as a comment.
Use `update_issue` with `user_status: "ignored"` to dismiss or `user_status: "needs_review"` to reopen an issue, including one in `fix_in_progress` or `monitored`. Move an issue into the fix lifecycle only with `report_issue_fix`, when it is available. Before dismissing, explain that future occurrences will be ignored and obtain confirmation. The resolved status is system-owned; do not promise to set it manually. When a requested transition includes a reason, include it in `message` on the same call.
To transfer an issue to Judge monitoring, first select or create the approved Judge and the exact label it should apply, and verify continuous online evaluation with sampling above 0%. Then call `update_issue` with `user_status: "monitored"`, `judge_id`, and `behavior_id`.
Read the current issue before a mutation when its state is not already present in trusted page context. Report the persisted action and returned state without adding unrelated product setup suggestions.

## Gaps In Saved Issues

When the user asks which failures saved issue detection has not clustered, retrieve the saved issues and the scoped error cohort together, subtract the trace IDs already cited by saved issues, and cluster only the remainder. The residue is the answer; do not re-list covered failures.
