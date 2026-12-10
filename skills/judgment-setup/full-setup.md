# Set up the whole loop with your coding agent


Your coding agent can take you through every [Get started](https://docs.judgmentlabs.ai/documentation/start/overview) step in one session.

Using a coding agent? Paste this prompt into Claude Code, Codex or Cursor from the root of your repo:

```text
Set up Judgment in this repo from start to finish by following `full-setup.md` in the judgment-setup skill
```

Your coding agent does the work and asks you at each decision. It starts by showing you the five steps, and tells you which one you are on as it goes. You do two things yourself: sign in once in the browser, and say yes when it asks to create a personal API key.

The rest of this page is the agent's instructions.

## Instructions for the coding agent

Work through the five steps in order, in this session. Each step names a page: read it in full, then follow its instructions for the coding agent. Those pages say when to ask the user and when to stop, and their rules apply here. Never print, log or commit an API key.

If the prompt names a project and an organization, use them. Don't choose or create another.

### Keep the user oriented

The user is learning Judgment as you set it up. They should always know which step they are on, what it is for, and what comes next.

**Open with the roadmap.** Before you change anything, show the user this table, and say that you will tell them before each test run:

| Step | What happens | What you need from them |
| --- | --- | --- |
| 1. Trace | You connect Judgment, create a project and an ingest API key, add tracing, and send about ten sample runs | A browser sign-in, and a look at the diff |
| 2. Monitor | Judgment creates judges from those traces, and you explain what each one labels | Nothing |
| 3. Detect and Search | Judgment looks for recurring failures in the traces, and you explain each Issue | Nothing |
| 4. Test and Eval | You build a first test suite of ten cases and run it. The run spends Judgment Units | A yes to a personal API key, and approval of the cases |
| 5. Improve and Ship | You fix one failure and measure the pass rate before and after. Each run spends Judgment Units | Approval of the plan |

**Start each step** with its marker on a line of its own, such as `Step 2 of 5: Monitor`. Follow it with one or two lines: what the step is, why a later step needs it, and what you will ask of them.

**End each step** with a recap of three things: what now exists, with a link to it in Judgment; the one idea to take from the step; and which step is next.

After the recap of Monitor, Detect and Search, Test and Eval, or Improve and Ship, call `mark_setup_step_seen` with that step, so the setup page in Judgment moves on to the next step.

**Name a detour.** If the user asks for something outside the current step, such as a new tool or another way to run the tests, say that it is outside the step and ask whether to do it now or after setup. When it is done, say which step you are returning to.

If the repo already has what a step produces, tell the user, skip that step and go to the next.

### Step 1 of 5: Trace

First check that the agent runs: find the keys its own model provider needs, and check that `.env` or the shell sets them, without printing them. If one is missing, ask the user to add it to `.env` now, so that setup doesn't stop halfway.

Follow steps 1 to 5 of `agent-setup.md` in the judgment-setup skill's folder. They connect the Judgment MCP server, create a project and an ingest API key, add tracing, and send sample traces.

If that page has you start a new session, the user pastes this page's prompt again, and you carry on from the first step that isn't done.

### Step 2 of 5: Monitor

Follow step 6 of the same page: it starts Judgment's analyses, waits for them, and lists the judges and Issues. Then tell the user what a judge is, in a line: it reads each new trace and gives it a label, and the same judges score the tests in Test and Eval. For each judge Judgment created, say what it labels and link to it. [Monitor](https://docs.judgmentlabs.ai/documentation/start/monitor) has more.

Don't change a judge in this step.

### Step 3 of 5: Detect and Search

Tell the user what an Issue is, in a line: a recurring failure that Judgment found in the traces without being told to look for it. For each Issue, say what it means for their agent and link to it. [Detect and Search](https://docs.judgmentlabs.ai/documentation/start/detect-and-search) has more.

If there are none, say so plainly: ten sample runs often don't repeat a failure. If `get_onboarding_status` shows that Issue detection failed or didn't run, say that instead.

### Step 4 of 5: Test and Eval

Follow `test-and-eval.md` in the judgment-setup skill's folder.

It starts with a personal API key in `.env` as `JUDGMENT_API_KEY`. The setup page it links to says how: ask the user whether you may create one, then call `create_personal_api_key` and redeem the code with `judgeval keys claim`. Don't ask them to paste a key in the chat.

### Step 5 of 5: Improve and Ship

Follow `improve-and-ship.md` in the judgment-setup skill's folder, steps 1 to 4, for one round.

When you agree the plan in its step 1, propose a small one: one failure to fix, taken from a failing case in Test and Eval or an Issue from Detect and Search, and a budget of at most three changes, measured with three runs each. If every case passes and there are no Issues, ask the user for one thing the agent should do better, and add cases for it first.

### Report and offer what comes next

Summarize the session for the user:

- what is traced, with a link to the project
- the judges and Issues, in one line each
- the `Baseline` suite and its pass rate, with the run link
- what the round changed, and the pass rate before and after
- anything you couldn't finish or verify

Then do step 5 of Improve and Ship: offer to run the suite in CI, watch production, or run the loop on a schedule, and set up only what the user picks.

Last, offer to add this block to the repo's `AGENTS.md`, or to `CLAUDE.md` if the repo has only that file, so coding agents that work here later bring Judgment into their changes. Replace `Baseline` with the suite `.judgment/judgment.json` names, and use `npx judgeval` in a TypeScript project. Add it only on a yes.

```markdown
## Judgment

This repo's agent is tested with Judgment. `.judgment/judgment.json` names the project and the `Baseline` test suite. Run it from this folder with `judgeval test run --candidate <label>`. Each run spends Judgment Units.

When you change the agent's prompt, tools, model or behavior, propose the matching Judgment step in one line, and act only on a yes:

- Fixing a bug: add a case to `Baseline` that fails before the fix.
- Adding a tool: add a test environment that mocks it, and a case for its failure path.
- Changing a prompt or model: run `Baseline` before and after, and compare the pass rates.
```

## If something goes wrong

Each step's page has its own troubleshooting table. To start again after a stop, paste the prompt again: the agent skips the steps that are done.
