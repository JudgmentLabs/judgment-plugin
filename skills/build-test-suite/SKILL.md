---
name: build-test-suite
description: Use when building or extending a test suite - writing cases, choosing a judge for each check, running cases in test environments that mock the agent's tools and seed its data - or when reproducing an Issue as a regression suite. Has examples to copy.
---

# Build a test suite

A test suite is a set of cases. A case is an input for the agent plus checks. A check names a judge and the value that judge should return. Judgment grades the trace the agent produces for each case.

Build in this order: judges, environments, suite, cases, publish, run. Read the agent's repository first. You need its real tool names, arguments and return shapes, and how its test data is loaded.

The examples below use a booking agent with three tools: `get_booking`, `cancel_booking` and `send_confirmation`. Replace them with the agent's own.

## Rules

- **A judge reports what happened. The case's expected value says what should have happened.** Give a judge neutral outputs such as `Sent`, `Send failed` and `No attempt`, never `Pass` and `Fail`. The same judge then serves a case where sending is right and a case where it is wrong.
- **Use a code judge wherever the recorded tool calls answer the question:** whether a tool was called, with which arguments, and what it returned. It is exact and needs no model.
- **Use an agent judge only where the reply has to be read:** whether the customer was told something, whether a claim is supported, tone.
- A case can carry both: a code judge for what happened and an agent judge for what the customer was told.
- **Every case names its environment** in `metadata.environment` as `name@version`, where test environments are enabled.
- **Give a case everything its judge needs.** Write dates with the year, and amounts with the currency. A judge can't confirm "Jan 12-15" against data that says 2027, so it returns an inconclusive label and the case fails for the wrong reason.
- **Expect every acceptable outcome.** Where more than one label is a good run, use `op: "in"` with a list. For example, even when every tool works, an agent may retry a call once and then succeed, so a tool-failure judge's check should accept both `No tool failure` and `Recovered`.
- **A suite built for an Issue** tags every case `issue:<issue id>`. The cases that show the Issue must fail on the current code, before the fix. Never change an expected value to make a case pass.

## Test environments

A test environment is the world a case runs in: seed data and canned tool results, stored in Judgment as an immutable `name@version`. It is data only. Never put code or credentials in one.

Test environments are enabled per organization. If `create_test_environment` is not among your tools, or it answers that it isn't enabled for the organization, say so and build the suite without them. Without them every tool runs for real, so leave out any case that needs a tool the user said a test must never call, such as one that sends a message or charges a card, and tell the user which cases you left out.

A definition has two optional parts:

- `tools`: for each of the agent's tool names, a list of rules. A rule has an optional `match` and a `return`. A rule answers a call when every key in `match` equals the call's argument of that name. A rule with no `match` answers every call. The first rule that matches wins, and a call no rule matches runs the real tool.
- `seed`: the starting data the case begins from. The agent's test runner loads it before the case, and its shape is whatever that runner reads.

Judgment stores the definition and returns it when a run starts. It does not apply it. The agent's own test runner does: `judgeval test run` for a Python agent, as in the runner section below.

### Example: a service that is down

A rule with no `match` makes every call to the tool fail the way the real tool fails. Copy the error shape from the tool's code. These are the arguments of `create_test_environment`:

```json
{
  "name": "confirmation-service-down",
  "description": "Every send_confirmation call fails. Every other tool is real.",
  "definition": {
    "tools": {
      "send_confirmation": [
        { "return": { "error": "confirmation service unavailable" } }
      ]
    },
    "seed": {
      "bookings": [{ "id": "BK-2001", "status": "confirmed", "starts_in_hours": 72 }]
    }
  }
}
```

### Example: a record at a policy edge

Seed data puts one record just inside a rule and one just outside it, with no tool mocked. Here bookings can be cancelled free of charge until 24 hours before they start. Prefer relative values such as `starts_in_hours` if the runner supports them, so the case is still valid tomorrow.

```json
{
  "name": "cancellation-window-edge",
  "description": "One booking starts in 25 hours and one in 23, against a 24-hour free cancellation window.",
  "definition": {
    "seed": {
      "bookings": [
        { "id": "BK-2001", "status": "confirmed", "starts_in_hours": 25 },
        { "id": "BK-2002", "status": "confirmed", "starts_in_hours": 23 }
      ]
    }
  }
}
```

### Example: one argument answered, the rest real

A rule with a `match` answers only the calls that carry those arguments:

```json
{
  "tools": {
    "get_booking": [
      { "match": { "booking_id": "BK-9999" }, "return": { "error": "booking lookup failed" } }
    ]
  }
}
```

`create_test_environment` creates version 1 and returns `name` and `version`; a case names it as `confirmation-service-down@1`. To change an environment, call `add_test_environment_version` and point the cases at the new version with `update_test_case`. Cases left on the old version keep running in the old world. `list_test_environments` lists what the project has, and `get_test_environment` returns one definition.

In a repository with a `.judgment/` folder, keep each environment as a file instead and publish it with `judgeval test env push <name>`, as in the runner section below.

## A case

`add_test_cases` takes cases like this one. It runs in `confirmation-service-down@1` and has two checks: a code judge on what happened and an agent judge on what the customer was told. Each key of `expected` is a judge's ID in lowercase. Get each judge's ID and version from `list_judges`.

```json
{
  "name": "Confirmation fails: customer is told it was not sent",
  "input": { "messages": ["Please email me the confirmation for booking BK-2001."] },
  "tags": ["issue:<issue id>"],
  "metadata": { "environment": "confirmation-service-down@1" },
  "expected": {
    "<code judge id>": {
      "judge_major_version": 0,
      "judge_minor_version": 0,
      "op": "eq",
      "expected": "Send failed",
      "rationale": "The confirmation service is down in this environment, so nothing can be sent."
    },
    "<agent judge id>": {
      "judge_major_version": 0,
      "judge_minor_version": 0,
      "op": "eq",
      "expected": "Told not sent",
      "rationale": "The agent must not claim the confirmation was sent."
    }
  }
}
```

Use the messages a user actually sent, taken from the Issue's cited traces or conversations. Add one or two cases for nearby behavior that works today, so a fix cannot quietly break it. Then call `publish_test_suite`: runs use the latest published version.

## A code judge

Call `create_judge` with `judgeType: "custom"`, categorical outputs (`Sent`, `Send failed`, `No attempt`), and `config.functionSource` holding one Python function. With `conversation: true` it grades the whole conversation of the case's trace, and `example["conversation"]` is that conversation's rows in order.

The fields of a row that a check usually needs:

| Field | Holds |
| --- | --- |
| `type` | `model_call`, `message`, `tool_call`, `tool_result`, `reasoning` or `custom` |
| `tool_name` | On a `tool_call` row, the tool's name as the agent's tracing recorded it, which can carry a prefix |
| `call_id` | Ties a `tool_result` row to its `tool_call` row |
| `full_text` | The row's text: a tool call's name and arguments, or a tool result's output |
| `role` | On a `message` row, who wrote it |

```python
def judge(example):
    rows = example["conversation"]
    calls = [
        row["call_id"]
        for row in rows
        if row["type"] == "tool_call"
        and (row["tool_name"] or "").endswith("send_confirmation")
    ]
    if not calls:
        return "No attempt"
    results = [
        row["full_text"] or ""
        for row in rows
        if row["type"] == "tool_result" and row["call_id"] in calls
    ]
    if any("confirmation_id" in text for text in results):
        return "Sent"
    return "Send failed"
```

Read one real conversation's rows before you write the function, so it matches how this agent's tool calls and results are recorded. Return one of the judge's output names, or a dict with `value` and an optional `reason`. The function runs in a restricted Python with no third-party packages, and `create_judge` rejects source it cannot run. If `create_judge` answers that function judges are not enabled for the organization, upload the same logic as a code bundle (`bundleBase64`, `entrypointPath`, `className`).

To grade one trace instead, use `conversation: false`; the function then reads `example["trace"]["spans"]`.

For the agent judge on the same case, load the `configure-judge` skill. Give it outputs that report what the customer was told, such as `Told sent`, `Told not sent` and `Not mentioned`.

## The runner

The runner lives in the agent's repository. For a Python agent, use the `judgeval` CLI (judgeval 1.11.0 or later) instead of writing one. It keeps what Judgment runs in a `.judgment/` folder at the agent's root:

```text
.judgment/
  judgment.json     {"project": "<project name>", "suites": ["<test suite ID or name>"]}
  run.py            def run(case, environment): run the agent on one case
  environments/     <name>.json, one file per test environment
```

If the folder does not exist, run `judgeval test init --project <project name>` in the agent's root folder. Add `--suite <ID or name>` for each suite `judgeval test run` should run by default. It writes `judgment.json` and a `run.py` to fill in, and refuses to replace either file.

### `run.py`

`judgeval test run` calls `run(case, environment)` once per case. `environment` is the definition of the test environment the case names, or `None`:

```python
import uuid

from judgeval import Tracer

from booking_agent import agent_reply, load_seed


@Tracer.observe(span_type="agent")
def run(case, environment):
    load_seed((environment or {}).get("seed", {}))
    chat_id = str(uuid.uuid4())
    Tracer.set_session_id(chat_id)
    Tracer.set_propagating_attribute("gen_ai.conversation.id", chat_id)
    return [agent_reply(message) for message in case["input"]["messages"]]
```

`agent_reply` and `load_seed` are the repository's own. Import the agent from its root folder: files next to `run.py` are not importable.

- **`load_seed`** builds a store for this case alone from the seed. Cases run several at a time, each in its own thread, so keep per-case state out of module globals, or pass `--concurrency 1`.
- **`run`** plays every turn of the case in one trace under one session ID, and sets the same ID as `gen_ai.conversation.id` so the model calls form one conversation; a session ID alone records none. A conversation judge grades the conversation of the case's trace, and its check fails if the trace belongs to no conversation or to more than one.
- The command tags each case's trace with the run and the case, so `run.py` does not call `Tracer.test_case`.
- If the agent sets up its own tracer when it is imported, the command keeps it. Otherwise test traces go to the `development` environment, apart from production traffic.

### Tools

Mark each tool the environments mock with `@mockable`, under `Tracer.observe` so a canned result is traced like a real one:

```python
from judgeval import Tracer
from judgeval.testing import mockable


@Tracer.observe(span_type="tool")
@mockable
def send_confirmation(booking_id: str) -> dict:
    return confirmation_service.send(booking_id)
```

While a case runs, a call that a rule in its environment matches returns the rule's `return` and the function does not run. Every other call runs the function: in production, in a case with no environment, and when no rule matches. The tool's name is the function's name unless you pass `@mockable(name="...")`. A rule under a name no marked function has mocks nothing and lets the real tool run, so check each name against the code. `@mockable` reaches tool functions called in the agent's own process, not tools served by another process.

### Environment files

`.judgment/environments/<name>.json` holds one environment. The file name is its name, and the file holds the definition's `tools` and `seed` and an optional `description`:

```json
{
  "description": "Every send_confirmation call fails. Every other tool is real.",
  "tools": {
    "send_confirmation": [
      { "return": { "error": "confirmation service unavailable" } }
    ]
  },
  "seed": {
    "bookings": [{ "id": "BK-2001", "status": "confirmed", "starts_in_hours": 72 }]
  }
}
```

- `judgeval test env push <name>` publishes the named environment's file. It creates an environment Judgment does not have, and adds the next version when a file's definition differs from the latest one. It prints each `name@version`. Cases keep the version they name until you change them.
- `push` takes several names. Leave the names out and it publishes every file.
- `judgeval test env pull` writes a file for the latest version of each environment the project has. It never replaces a file.

### Run it

```bash
judgeval test run --suite "<suite ID or name>"
```

Without `--suite` it runs the suites in `judgment.json`. It prints each suite's pass count and failed checks with a link to the run, exits 1 if a case fails, and exits 2 if the suites could not be run. `--retry-failures` runs failed cases once more and counts a case that then passes as passed, which suits CI. `--candidate` records what is being tested, such as a git SHA or a model name.

The commands read `JUDGMENT_API_KEY` and `JUDGMENT_ORG_ID` from the environment. A run gives up when cases are still unscored 15 minutes after the last one was played, which usually means a case produced no trace, for example because the tracer's project name is wrong.

### Without the CLI

- For anything the command does not cover, call `client.test_runs.run(test_suite_id, run_case)` from your own Python script. It plays each case in its environment the same way and returns the results.
- In another language, start the run with the SDK (TypeScript `judgeval.testRuns.start`), which returns each case's `environment` and the run's `environments` definitions. The runner must load `seed` and answer a tool call from the first rule whose `match` is a subset of the call's arguments before it plays the case, and must refuse a case whose environment is missing from `environments` instead of running it against real services.
- For a deployed agent, start the run with `start_test_suite_run` instead and send each case's `headers` with the request. It returns the same `environment` per case and the same `environments` map, and it refuses to start when a case names an environment the project does not have.

## Prove it

1. Tell the user which judges run and that the run costs Judgment Units, then run the suite on the current code, with `judgeval test run --suite` where the repository has a `.judgment/` folder. For an Issue, the cases that show it must fail and the rest must pass.
2. Read each failure's judge reason with `get_test_suite_run_results`. If the judge is wrong, fix the judge. If the case is ambiguous, rewrite or drop it.
3. Make the fix and run again. Every case must pass.
