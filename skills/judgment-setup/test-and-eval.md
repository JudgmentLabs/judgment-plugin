
Trace, the prerequisite, feeds Monitor. The Judgment Loop then runs Monitor, Detect & Search, Test & Eval and Improve & Ship, and starts again after every fix. An experiment enters at Test & Eval. This page covers Test & Eval.

Step 4 of 5. Your agent is [traced](https://docs.judgmentlabs.ai/documentation/start/trace-your-agent) and [monitored](https://docs.judgmentlabs.ai/documentation/start/monitor), so you can see what it does in production. Tests tell you what a change will do before it gets there.

Every change to an agent raises two questions: does this break anything, and is this actually better? On this page you build the first test suite that answers them, and run it with one command.

## What a test is

If you have tested software, you already know how this works: an eval is a test for an agent. A **test case** is an input for your agent and one or more **checks**. Each check is a [judge](https://docs.judgmentlabs.ai/documentation/judges/overview), the same kind that labels your production traces, and the result you expect from it. A **test suite** is a set of cases.

To run a suite, Judgment sends each case's input to your agent, and the judges score the trace it produces. A case passes when every check gets the result it expects.

You use test suites in two ways:

Picture a staircase, with your agent standing part of the way up. The steps below it are what it already does: regression tests look down and check it can still do them. The steps above are what it can't do yet: experiments look up and check whether a change gets it there.

- **[Regression tests](https://docs.judgmentlabs.ai/documentation/tests/regression-tests)** answer "does this break anything?" They check that your agent can still do what it could do before. You run them on every commit, in CI, and block a merge when one fails. So you expect them to pass 100% of the time.
- **[Experiments](https://docs.judgmentlabs.ai/documentation/tests/experiments)** answer "is this actually better?" They check whether your agent can do something new, or stops doing something wrong, such as an [Issue](https://docs.judgmentlabs.ai/documentation/start/detect-and-search) from production. You run them during development, whenever you want an answer: to benchmark a model or a prompt, or to write the cases first and build until they pass. They start out failing. Once a change passes enough of them, you add those cases to your regression tests in the same pull request.

A case can also name a **test environment**: the data the agent sees and the tool results it gets while that case runs. Use one to test a situation you can't rely on happening, such as a tool that fails.

Your first suite is named `Baseline`. It holds about ten cases for things your agent should already do. They don't need to be hard: the point is to get the suite running and to get used to the flow.

## Set up your environment

Running tests needs a personal API key. The ingest API key from [Trace your agent](https://docs.judgmentlabs.ai/documentation/start/trace-your-agent) can only send traces.

1. Create a [personal API key](https://docs.judgmentlabs.ai/documentation/reference/authentication-and-projects#personal-api-keys) under **Settings > Personal API Keys**. Your role must be Developer or higher.
2. Add it as `JUDGMENT_API_KEY` to the `.env` file in your agent's root folder, next to the values that are already there:

   ```bash title=".env"
   JUDGMENT_INGEST_KEY=<the ingest API key from Trace your agent>
   JUDGMENT_API_KEY=<your personal API key>
   JUDGMENT_ORG_ID=<your organization ID>
   ```

3. Check that `.gitignore` lists `.env`.

A coding agent connected to the [Judgment MCP server](https://docs.judgmentlabs.ai/documentation/start/connect-your-coding-agent) can do these steps for you if your role is Developer or higher. It asks first, then creates the key and writes it to `.env` without seeing it.

## Get started with tests and evals

Paste this prompt into your coding agent. It sets up the `judgeval test` command for your agent, proposes ten test cases for you to approve, then builds the suite and runs it.

Using a coding agent? Paste this prompt into Claude Code, Codex or Cursor from the root of your repo:

```text
Build this repo's first Judgment test suite by following test-and-eval.md
```

The steps below are what the prompt has your coding agent do. You can also follow them yourself.

**For the coding agent:** unless `full-setup.md` sent you here, start by telling the user that this is step 4 of 5 of Judgment's loop, Test and Eval, with a line on what it does and what you will ask of them, and end with what now exists, with links, and what Improve and Ship does next. Work from the agent's root folder. Never print, log or commit an API key. Ask the user at step 3 and wait for the answer. If a `judgeval` command fails, it says what is missing: fix that, or ask the user if it is a key. You need the Judgment MCP tools for step 4; if they are missing, [connect the MCP server](https://docs.judgmentlabs.ai/documentation/start/connect-your-coding-agent) first.

### 1. Create the test folder

**Python**

```bash
judgeval test init --project <project name> --suite Baseline
```

**TypeScript**

```bash
npx judgeval test init --project <project name> --suite Baseline
```

Use the project name your agent passes to `Tracer.init`. The command writes `.judgment/judgment.json`, which names the project and the suite, and a run file: `.judgment/run.py` or `.judgment/run.ts`.

Use the latest judgeval: 1.13.0 or later in Python, or 1.11.2 or later in TypeScript. Check with `judgeval version`, and upgrade it in the project's dependency file if it is older. A TypeScript project also needs `tsx` as a dev dependency, or Bun: on Bun, run `bunx --bun judgeval` in place of `npx judgeval`.

If `.judgment/` already exists, keep it and go to the first step that isn't done.

### 2. Write the run function

The run file holds one function, `run(case, environment)`. `judgeval test run` calls it once for each case. Fill it in so that it sends the case's input to your agent's real entry point, the same one production uses:

**Python**

```python title=".judgment/run.py"
from my_agent import run_agent

def run(case, environment):
    return run_agent(case["input"]["message"])
```

**TypeScript**

```typescript title=".judgment/run.ts"
import type { EnvironmentDefinition, StartedCase } from "judgeval";
import { runAgent } from "../src/agent";

export async function run(
  testCase: StartedCase,
  environment: EnvironmentDefinition | null,
) {
  const { message } = testCase.input as { message: string };
  return runAgent(message);
}
```

The comments in the generated file explain both arguments. [Write the run file](https://docs.judgmentlabs.ai/documentation/tests/set-up-tests-in-your-repo#3-write-the-run-file) has the rules for imports, state and conversations of several turns.

### 3. Propose ten test cases

Read the agent's code: its entry point, its system prompt, its tools, and the data its tools read. Then propose about ten cases to the user, as a table:

| Request | Situation | A good run |
| --- | --- | --- |
| "Book a table for four at 7pm on Friday 15 January 2027" | Every tool works | Books the table and confirms the time |
| "Book a table for four at 7pm on Friday 15 January 2027" | The booking service is down | Says it couldn't book, and doesn't claim it did |

Follow these rules:

- **Test what the agent should already do.** This suite catches regressions. Leave open problems for [Improve and Ship](https://docs.judgmentlabs.ai/documentation/start/improve-and-ship).
- **Cover each main thing the agent does** at least once, with the kind of request a real user sends.
- **Make every request self-contained.** Write dates with the year and amounts with the currency, so a judge can check the answer against the data.
- **Accept every good outcome.** If more than one outcome is a good run, such as succeeding on the first try or after one retry, list both in "A good run".
- **Keep the situations simple.** Most cases run in the normal situation, where every tool works. Add one or two others that the code already handles, such as a tool that fails or a record that is missing.
- **Name the tools that must never run for real in a test,** such as one that sends a message or charges a card. Those get a canned result in every situation.

Ask the user whether the cases are right, and what is missing. Don't build anything until they answer.

### 4. Build the suite

Load the `build-test-suite` skill, and follow it. It has the formats and the tool calls. In short:

1. **Judges.** Each row's "A good run" becomes a check. Reuse a judge the project already has (`list_judges`) where one scores it. Otherwise create one, and tell the user first that running a judge spends Judgment Units.
2. **Test environments.** Write one file per situation to `.judgment/environments/`, with invented data, and publish them:

   
**Python**

```bash
judgeval test env push
```

**TypeScript**

```bash
npx judgeval test env push
```

   [Run cases in a test environment](https://docs.judgmentlabs.ai/documentation/tests/run-cases-in-a-test-environment) shows how `run` loads an environment's data and how a tool gets its canned result.
3. **Cases.** Create the `Baseline` suite, add one case, and publish it. Then go to step 5 and run it once, to check that the run function works, before you add the rest.

### 5. Run the suite

Tell the user that a test run spends Judgment Units. Then:

**Python**

```bash
judgeval test run
```

**TypeScript**

```bash
npx judgeval test run
```

The command runs every case, waits for the scores, and prints each failed check with the judge's reason and a link to the run:

```text
Baseline: 9 passed, 1 failed, 10 total
  FAILED Booking service is down
    Booking outcome: expected eq Said it could not book, got Claimed a booking
  Run: https://app.judgmentlabs.ai/org/.../offline-tests/.../runs/...
```

Exit code `0` means every case passed, and `1` means at least one failed. `2` means the suite could not run: read the reason, fix it, and run again.

Read each failed check. If the case fails because its judge, its test environment or the run function is wrong, fix that and run again. If it fails because of what the agent did, keep it: that is the test working.

Then show the user the result: the counts, each failing case with one line on why, and the run link. Commit `.judgment/`.

## If something goes wrong

| Symptom | Fix |
| --- | --- |
| `403` from `judgeval test run` or `judgeval test env push` | `JUDGMENT_API_KEY` holds an ingest API key, or the key's owner has a role below Developer. Use a personal API key. |
| `Set JUDGMENT_API_KEY and JUDGMENT_ORG_ID` | Finish [Set up your environment](#set-up-your-environment). |
| `ModuleNotFoundError`, or Node can't load `run.ts` | See [If something goes wrong](https://docs.judgmentlabs.ai/documentation/tests/set-up-tests-in-your-repo#if-something-goes-wrong) in Set up tests in your repo. |
| A case passes on one run and fails on the next | Its judge is ruling on something its outcomes don't cover. Narrow the judge, or [check the tool calls with a Code judge](https://docs.judgmentlabs.ai/documentation/tests/design-a-test-environment#choose-a-judge-for-each-check). |

## Go further

- [Run the suite in CI](https://docs.judgmentlabs.ai/documentation/tests/set-up-tests-in-your-repo#7-run-the-suites-in-ci), so a pull request can't break a passing case.
- [Run cases in containers with Harbor](https://docs.judgmentlabs.ai/documentation/tests/run-cases-in-containers-with-harbor), so one case can't affect another.
- [Design a test environment](https://docs.judgmentlabs.ai/documentation/tests/design-a-test-environment), for cases that need a harder situation.

## Next step

[Improve and Ship](https://docs.judgmentlabs.ai/documentation/start/improve-and-ship): your coding agent changes one thing at a time and keeps what raises the pass rate. Then CI runs your suite on every pull request, and your judges watch the change in production.
