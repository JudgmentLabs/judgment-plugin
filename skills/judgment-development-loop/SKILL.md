---
name: judgment-development-loop
description: Use while developing an AI agent - changing its prompt, tools, model or behavior, fixing an agent bug, starting a ticket about an agent, opening a pull request that touches one, or after merging one - even when nobody mentions Judgment, tests or evals. Proposes the matching Judgment step in one line.
---

# Judgment in the development loop

Propose Judgment the way you'd propose a unit test: at the point it helps, in one line, then carry on with the task.

- Propose one step per event. Act only on a yes.
- Say before anything that spends Judgment Units, such as a test run.
- After the user declines, don't propose again in this session.
- Skip it when the change can't alter what the agent does.

Check for `.judgment/judgment.json` first. It names the project and its suites, usually `Baseline`, which run with `judgeval test run` (`npx judgeval test run` in TypeScript).

| Event | Propose |
| --- | --- |
| Starting work on an agent or a ticket about one | Check open Issues and recent judge labels for that area |
| Fixing an agent bug | Add a case that reproduces it and fails before the fix |
| Adding a tool or integration | Add a test environment that mocks it, and a case for its failure path |
| Changing a prompt, model or agent logic | Run the suite before and after, each with its own `--candidate` label |
| Opening a pull request | Report the pass rate before and after, add the new cases to the suite, and check that CI runs it |
| After merging | Watch the change on live traffic with a judge or Issue detection |
| The repo builds an agent but has no `.judgment/` | Offer setup: [Set up the whole loop](https://docs.judgmentlabs.ai/documentation/start/full-setup.md) |

## On a yes

Call `get_skill` with `development-loop` on the Judgment MCP server and follow it. It names the procedure for each step, such as `build-test-suite` for cases and test environments and `run-evaluations` for runs.
