---
name: run-evaluations
description: Use when the user wants judges to score test cases, through start_test_suite_run, or wants to set up and monitor online judges. Covers showing judge settings, reporting progress, and explaining rate limits.
---

# Run evaluations

Judges cost Judgment Units (JUs) and score asynchronously. The user should know which judges run and how they're set up, and see progress. The tools return both, so show the user what they return.

## Set up and monitor online judges

Online judges score new traces as they arrive.

1. After `create_judge` or `update_judge`, show the user the `online` block it returns: whether monitoring is on, the production version, its runtime profile (preset or model), run conditions, sampling rate, and environments.
2. If `monitoring_enabled` is false, say why: the judge is on demand, or its sampling rate is 0.
3. To check that a judge is scoring, or why traces aren't being scored, call `get_judge` and report `online_scoring` with its `note`. The counts use trace start time, not when the judge scored the trace.

To spot a misconfigured judge across a project, call `list_judges` with `summary: true` and no `version`, so it lists production versions. Read `monitoring_enabled` and `run_condition_count`.

## Run an offline test

To build the suite first (cases, checks, test environments), load the `build-test-suite` skill. Before you run a suite, check it against these rules:

- Where test environments are enabled, every case names its environment in `metadata.environment` as `name@version`. The agent's test runner applies that environment and refuses a case whose environment is missing.
- A judge reports what happened, and the case's expected value says what should have happened.
- A check uses a Code judge where the recorded tool calls answer the question, and an Agent judge only where the reply has to be read.
- A suite built for an Issue tags each case `issue:<issue id>`. Run it on the current code first: the cases that show the Issue must fail before the fix and pass after it.

1. Before starting, tell the user which judges and versions run, and that the run costs JUs. Start only once they agree, unless they already asked for this exact run.
   Start a test-suite run that runs the agent only if you can run the customer's agent with the headers it returns. A `stored_traces` run grades the traces its cases already name and needs no agent. No tool cancels a test-suite run, so a run you can't follow through stays unfinished.
   To measure a change, start the run with a `baseline` to compare against: `{"candidate_prefix": "main-"}` picks the newest fully scored run whose candidate starts with `main-`, and `{"run_id": ...}` names one run of the suite.
2. Follow the response's `next_step`: check progress about every 30 seconds and report each check in one line, such as "Helpfulness: 340 of 1,200 evaluations done, 2 failed."
3. When it finishes, summarize the judges and versions that ran, completed and failed counts, and results per judge from `get_test_suite_run_results`.
4. If the run has a `baseline_run_id`, call `compare_test_suite_run_to_baseline` once both runs are fully scored. Report the pass rate in each run, the cases in `newly_failing` and `newly_passing`, and each metric's change, such as "cost_usd: $0.82 to $0.95 (+16%) over 40 cases." Platform metrics (`duration_ms`, `cost_usd`, `total_tokens`, `llm_calls`, `tool_calls`) are measured for every case; other metrics come from code judges. Compare `cases_compared` with each run's `cases_total` before calling a change a regression.

If the count stops moving for several checks, or failures keep rising, stop and tell the user what you see. Don't keep polling silently.

## If you hit a rate limit

A `RATE_LIMIT_EXCEEDED` error names the limit your organization reached and gives `retry_after_ms`. Tell the user which limit it was, and wait at least `retry_after_ms` before the next request. Don't retry in a loop without waiting. A usage limit error is different: waiting doesn't clear it, so tell the user and stop.
