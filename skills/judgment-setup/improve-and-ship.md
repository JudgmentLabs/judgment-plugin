# Improve and Ship


Trace, the prerequisite, feeds Monitor. The Judgment Loop then runs Monitor, Detect & Search, Test & Eval and Improve & Ship, and starts again after every fix. An experiment enters at Test & Eval. This page covers Improve & Ship.

Step 5 of 5. You have a [baseline test suite](test-and-eval.md); now your coding agent raises its pass rate. It works by hill climbing: change one thing, measure again, and keep the change only if the score went up. Each change it keeps is checked twice: by your tests before it ships, and by your [judges](https://docs.judgmentlabs.ai/documentation/start/monitor) on live traffic after. New [Issues](https://docs.judgmentlabs.ai/documentation/start/detect-and-search) from production become the next cases, and the loop goes around again.

Using a coding agent? Paste this prompt into Claude Code, Codex or Cursor from the root of your repo:

```text
Improve this repo's agent with Judgment by following `improve-and-ship.md` in the judgment-setup skill
```

| Part | What happens | What you decide |
| --- | --- | --- |
| [Climb](#climb) | The coding agent changes one thing at a time, inside what you allow, and measures each change | What may change, the target, and whether you approve each change or review the commits at the end |
| [Keep it going](#keep-it-going) | It offers CI, production monitoring and a scheduled run | Which of those you want |
| [Later runs](#later-runs) | The same prompt, run again or on a schedule, turns new production Issues into cases and improves on them | Which Issues to take on, or a draft pull request to review |

Your coding agent runs the loop, because it has your repo. Judgment holds the test suites, judges and test environments, scores every run, and finds new failures in production.

## Instructions for the coding agent

Work through these steps in order, from the agent's root folder. In a TypeScript project, run every `judgeval` command with `npx`. Unless `full-setup.md` sent you here, start by telling the user that this is step 5 of 5 of Judgment's loop, Improve and Ship, with a line on what it does and what you will ask of them. Tell the user what you're doing at each step in one line. Never print, log or commit an API key.

Ask the user at steps 1 and 5, and at step 2 if the plan says they approve each change. Wait for the answer each time. Ask nowhere else unless a step says to stop. In steps 1 to 4, where another page says to show the user a diff or to ask before going on, show it and carry on. In step 5, ask what the page says to ask.

## Climb

### 1. Agree the plan and measure the baseline

You need what [Test and Eval](test-and-eval.md) leaves behind: a `.judgment/` folder with a run file, and a published `Baseline` suite that `judgeval test run` runs. If either is missing, tell the user and follow that page first. If `.judgment/judgment.json` names another suite, use it wherever this page says `Baseline`.

Run `git status`. If any file other than `.judgment/climb.md` has uncommitted changes, stop and ask the user to commit or stash them: step 2 undoes a dropped change with `git restore`, which would throw away their edits too.

If `.judgment/climb.md` already records a finished round, under a `Final` heading, go to [Later runs](#later-runs). If it holds a plan and a baseline measurement, go to step 2.

Otherwise, ask the user these in one message. Give your proposed answer to each, and say that "yes" accepts all of them:

1. **What may you change?** Propose a list, such as the system prompt and the tool descriptions. Ask about the model, the tool code and the rest of the harness.
2. **What is the target?** Propose a pass rate, such as 85% of cases, and how many times to run the suite for each measurement. Three is the default.
3. **What is the budget?** Propose a number of changes to try, such as 10. Say how many test runs that means: the changes times the runs for each measurement, plus three more measurements for the two baselines and the final `Holdout`. If a `Known failures` suite exists, each measurement runs it too, so count those runs. Say that each run spends Judgment Units on its judge evaluations.
4. **How closely do you want to follow the changes?** Offer two ways: you approve each change before it is kept, or the coding agent keeps what passes and you review the commits at the end.

Write the answers to `.judgment/climb.md` under a `Plan` heading. The rest of this page calls them the plan.

**Hold some cases back.** Create a second suite named `Holdout`, with about one case for every two in `Baseline`. Give it new inputs that cover the same behavior in the same test environments, not copies. Publish it, and leave it out of `.judgment/judgment.json`. You run `Holdout` at the start and the end, and you read only its counts, so its commands print nothing else. Never read its failed checks or its traces, and never change the agent because of one of its cases. It shows whether a change improved the agent or only fitted the cases you could see.

**Measure the baseline.** Run each suite as many times as the plan says:

**Python**

```bash
judgeval test run --candidate baseline
judgeval test run --candidate baseline --suite Holdout | grep -E '^Holdout:|^  Run:'
```

**TypeScript**

```bash
npx judgeval test run --candidate baseline
npx judgeval test run --candidate baseline --suite Holdout | grep -E '^Holdout:|^  Run:'
```

If the repo is set up to [run cases in containers with Harbor](https://docs.judgmentlabs.ai/documentation/tests/run-cases-in-containers-with-harbor), add `--harbor` to every `judgeval test run` on this page.

Don't pass `--retry-failures` on any run here: a retry hides a case that passes only some of the time, and that is what you are measuring. A run that exits `2` isn't a measurement: read the reason, fix it, and run again.

From the `passed` and `total` counts each run prints, work out for each suite:

- **The pass rate:** cases passed across all the runs, divided by cases run.
- **The spread:** the lowest and the highest pass rate of a single run.
- **The unstable cases,** for `Baseline` only: those that passed in some runs and failed in others.

Write the numbers to `.judgment/climb.md` under a `Baseline` heading, with each run's link, and commit it.

### 2. Change one thing, measure, keep or drop

Repeat until a stop rule in step 3 applies:

1. **Pick one failure.** Take the case that fails most often, and that hasn't already had two changes dropped. Read its failed checks with `get_test_suite_run_results` and the run's ID, which is the last part of the run's link. Read each check's reason, and with Harbor the case's log under `.judgment/harbor/jobs`, until you can say why the agent did what it did.
2. **Make one change,** only to what the plan says may change. Prefer a change that fixes the cause for every case over one that names the failing case.
3. **Measure.** Run `Baseline` as many times as the plan says, with a new label each time you try a change:

   
**Python**

```bash
judgeval test run --candidate climb-1
```

**TypeScript**

```bash
npx judgeval test run --candidate climb-1
```

4. **Compare** with the best measurement so far. `compare_test_suite_runs` with the old and new run IDs gives each check's pass rate in each run. The `FAILED` lines each run prints say which cases failed.
5. **Decide.** The change passes if the new pass rate is higher than the highest single run of the best measurement so far, and no case that passed in every run of that measurement fails in a new run. A smaller rise is within the spread.
   - If it doesn't pass, undo it: `git restore` the files you changed and delete any you added.
   - If it passes and the plan says the user approves each change, show the diff, the failure it fixes and the old and new pass rates, and ask whether to keep it. A no counts as a dropped change: undo it.
   - Commit a kept change, with the old and new pass rates in the message.
6. **Add a line to `.judgment/climb.md`:** the change, the pass rate and spread, kept or dropped, and the run links. Commit the file.

Stop and ask the user if a case fails because its judge, its expected value or its test environment is wrong. Don't fix those yourself: a coding agent that can edit the test can make any change pass.

### 3. Stop

Stop when the first of these is true:

- `Baseline` meets the target.
- The budget is spent.
- Three changes in a row were dropped.

### 4. Check the holdout and report

Run `Holdout` as many times as the plan says, on the final code:

**Python**

```bash
judgeval test run --candidate final --suite Holdout | grep -E '^Holdout:|^  Run:'
```

**TypeScript**

```bash
npx judgeval test run --candidate final --suite Holdout | grep -E '^Holdout:|^  Run:'
```

Then tell the user:

- the pass rate and spread of `Baseline` and `Holdout`, before and after;
- each change you kept, with what it fixed, and each you dropped;
- the cases that still fail, with why;
- whether `Holdout` rose with `Baseline`. If `Baseline` rose and `Holdout` didn't, say that the changes may only fit the visible cases. If `Holdout` moved by less than its spread, say it shows nothing either way. Say that you wrote `Holdout` yourself, so cases the user writes are a stronger check;
- the commits to review, and the links in `.judgment/climb.md`.

Add the final pass rate and spread of both suites to `.judgment/climb.md` under a `Final` heading, with the run links, and commit it. That entry marks the round as finished.

Don't push or open a pull request unless the user asks.

## Keep it going

### 5. Offer what comes next

One climb improves the agent once. Ask the user which of these they want, and set up only those:

| Option | What it does | How |
| --- | --- | --- |
| **Run the suite in CI** | Every pull request runs `Baseline` before it merges, so the pass rate you reached can't slip unnoticed | Step 7 of [Set up tests in your repo](set-up-tests-in-your-repo.md#7-run-the-suites-in-ci). CI fails when any case fails, so first move each case that failed in the last measurement to a suite named `Known failures`, which `judgment.json` doesn't list, and publish both |
| **Watch production** | Judgment finds new failures in live traffic as Issues, and your judges label live traces | The `production-issues` skill and the `run-evaluations` skill. Both spend Judgment Units continuously, so tell the user first |
| **Run this again on a schedule** | A scheduled run of your coding agent turns new Issues into cases and climbs on them | Give the user the prompt below to schedule in their own coding agent |

```text
Improve this repo's agent with Judgment by following `improve-and-ship.md` in the judgment-setup skill. Nobody is watching this run.
```

A scheduled run needs what this one had: the Judgment MCP server, the `.env` file, and Docker if you run cases with Harbor. It also needs permission to push a branch and open a pull request. Where nobody can sign in through a browser, [connect the MCP server with an API key](https://docs.judgmentlabs.ai/documentation/start/connect-your-coding-agent#use-an-api-key-only-when-oauth-is-unavailable). Each run can spend up to the plan's budget in test runs, so tell the user before they schedule it.

## Later runs

A later run starts here, when `.judgment/climb.md` already records a finished round.

On a run nobody is watching, never wait for an answer. Where a step says to ask whether to keep a change, commit it to the branch: the draft pull request is the review. Where a step says to stop and ask, stop and put the question in the report.

1. **Read the plan and the log.** Show the user the plan and ask whether it still holds. On a run nobody is watching, use it as it is. If a pull request from an earlier run is still open, say so in the report and stop. Then create a new branch for this run. For each case under `Passing in Known failures` in `.judgment/climb.md`, check whether its fix commit is on the default branch, with `git merge-base --is-ancestor <commit> origin/<default branch>`. Move each one that is from `Known failures` to `Baseline`, publish both, take it off the list, and commit `.judgment/climb.md`.
2. **Look for new failures.** Call `list_issues`, and find the Issues that aren't Closed or Archived and that `.judgment/climb.md` doesn't mention.
   - If someone is there, offer those Issues as things to improve, with the cases you would add for each, as in [step 3 of Test and Eval](test-and-eval.md#3-propose-ten-test-cases).
   - If nobody is watching, take only the Issues about behavior that a `Baseline` case already checks. List the others in your report for the user to decide.
   - If you took no Issue and the last measurement in `.judgment/climb.md` meets the target, go to step 6 if step 1 moved any case, and otherwise report that and stop without running anything.
3. **Add the cases.** For each Issue you took, add cases as [step 4 of Test and Eval](test-and-eval.md#4-build-the-suite) describes, and an environment if it needs a new situation. Add them to `Known failures`, and create that suite if it doesn't exist. `judgment.json` doesn't list it, so CI stays green until the fix merges. Add one `Holdout` case for every two. Publish, and note each new case in `.judgment/climb.md` with its Issue.
4. **Measure and climb.** Measure both suites as in [step 1](#1-agree-the-plan-and-measure-the-baseline), then climb as in [Climb](#climb), from its step 2 to its step 4. Run `Known failures` too, with `--suite "Known failures"`, in each measurement. Count its cases with `Baseline`'s, and its runs against the plan's budget. If someone is there, show them the new measurement and the cases you added before you change anything.
5. **Record what now passes.** Under a `Passing in Known failures` heading in `.judgment/climb.md`, add each `Known failures` case that passed in every run of the final measurement, with its case ID and the commit that fixed it, and commit `.judgment/climb.md` before you hand over the branch. Leave the cases in `Known failures` for now: CI runs the published `Baseline`, so moving one before its fix reaches the default branch would fail other pull requests. A later run moves each one once its commit is there, whether it arrived by pull request or by a direct push.
6. **Hand it over.** On a run nobody is watching, push the branch and open a draft pull request. If this run measured the suites, its description is the report from [step 4](#4-check-the-holdout-and-report); if it skipped measurement, say that no evaluations ran. Then list each case you moved to `Baseline`, and each case you added as one line: the request, the test environment, the expected outcome and the Issue. Never merge it, and never change the plan, a judge or an existing case.

## If something goes wrong

| Symptom | Fix |
| --- | --- |
| The lowest and highest runs of one measurement are far apart, so no change clears the highest run | The measurement is too noisy to climb on. Raise the number of runs in the plan, or narrow the judge behind the unstable cases. |
| Every change is dropped | The failures may not come from what the plan lets you change. Tell the user which failures need a change outside the list. |
| `Baseline` rises and `Holdout` falls | The changes fit the visible cases. Report it and stop: the user decides whether to revert commits or add cases. |
| `N of M cases were not scored` | A container failed before the agent produced a trace. See [Run cases in containers with Harbor](https://docs.judgmentlabs.ai/documentation/tests/run-cases-in-containers-with-harbor#if-something-goes-wrong). |

## Where to go next

You now have the whole loop. The rest of the docs cover each part in depth:

- [The improvement loop](https://docs.judgmentlabs.ai/documentation/issues/improvement-loop): how a production failure becomes an Issue, a regression test and a judge that watches for it.
- [Tests](https://docs.judgmentlabs.ai/documentation/tests/overview), [Judges](https://docs.judgmentlabs.ai/documentation/judges/overview) and [Issues](https://docs.judgmentlabs.ai/documentation/issues/overview).
