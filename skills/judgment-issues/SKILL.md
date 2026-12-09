---
name: judgment-issues
description: Use when starting work on an AI agent bug or a ticket about an agent's behavior, to check what production shows first; and when working an open Judgment Issue, a Fix with handoff, or a failure to root-cause from cited traces.
---

# Issues

An Issue is a recurring failure Judgment found in the agent's traces.

## Starting work on an agent

Propose in one line: "Want me to check Judgment for open Issues and recent judge labels in this area first?" On a yes:

1. Find the project in `.judgment/judgment.json`, or with `list_projects`.
2. Call `list_issues` and pick the ones that match the area.
3. Read at least two cited traces before relying on an Issue.

## Fixing an Issue

- Read the Issue with `get_issue`, and at least two cited traces, before you propose a fix. Do this for a **Fix with** handoff too.
- Use `sql_query` when you need a count. Call `discover_schema` first.
- Propose a case that reproduces the Issue and fails before the fix. On a yes, call `get_skill` with `build-test-suite`.
- Propose the smallest code change on the failing path. Ask before you change Issue status.
- Call `get_skill` with `production-issues` to run Issue detection or manage saved Issues.

## Docs

- [Triage and fix](https://docs.judgmentlabs.ai/documentation/issues/triage-and-fix)
- [Cookbook: Root-cause an Issue](https://docs.judgmentlabs.ai/documentation/issues/cookbook-root-cause-an-issue)
- [Cookbook: Regression-test an Issue](https://docs.judgmentlabs.ai/documentation/issues/cookbook-regression-test-an-issue)
