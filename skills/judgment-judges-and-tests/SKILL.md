---
name: judgment-judges-and-tests
description: Use when fixing an AI agent's bug, adding a tool to an agent, or changing its prompt or model, to cover the change with a test case or test environment and measure it; and when creating or aligning judges, building datasets, or running test suites.
---

# Judges, test cases, and test suites

A Judgment test suite is the agent's test file: each case is an input plus checks, and each check is a judge and the result it should return.

## Cover an agent change

1. Find the suite. `.judgment/judgment.json` names it, usually `Baseline`. With no `.judgment/`, offer setup instead.
2. Propose the case in one line, and act only on a yes:
   - For a bug, a case that reproduces it. It must fail before the fix.
   - For a new tool, a test environment that mocks it, and a case for its failure path.
3. On a yes, call `get_skill` with `build-test-suite` and follow it.
4. To measure, say that runs spend Judgment Units, then call `get_skill` with `run-evaluations`. Run with `--candidate before` and `--candidate after`, then compare them with `compare_test_suite_run_to_baseline`.

## Judges

- A label is an index on traces. Ask one question per judge, write the rubric, and define at least two named choices.
- Call `get_skill` with `configure-judge` to create or tune a judge, and `align-judge` to align one.
- Turn on **Online monitoring**, then select **Publish to production**, when the judge should label live traffic.
- Keep credentials out of chat.

## Docs

- [Create a test suite](https://docs.judgmentlabs.ai/documentation/tests/create-a-test-suite)
- [Run a test suite](https://docs.judgmentlabs.ai/documentation/tests/run-a-test-suite)
- [Create a judge](https://docs.judgmentlabs.ai/documentation/judges/create-a-judge)
- [Labels as indexes](https://docs.judgmentlabs.ai/documentation/judgment-agent/labels-as-indexes)
- [Build a dataset](https://docs.judgmentlabs.ai/documentation/tests/build-a-dataset)
