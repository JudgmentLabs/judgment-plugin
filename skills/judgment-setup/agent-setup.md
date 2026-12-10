# Set up Judgment with your coding agent


This page covers Trace, Monitor, and Detect and Search in [setting up the whole loop](full-setup.md): your coding agent traces your agent and shows you what Judgment found. The prompt below runs every step.

Using a coding agent? Paste this prompt into Claude Code, Codex or Cursor from the root of your repo:

```text
Set up Judgment in this repo from start to finish by following `full-setup.md` in the judgment-setup skill
```

You sign in once in the browser, and you can create your account there. Claude Code and Codex also need one restart to load the Judgment tools, and the agent tells you how. The agent does the rest: it creates a project and an ingest API key, adds tracing to your agent, sends sample traces, and reports the judges and Issues Judgment created from them.

The rest of this page is the agent's instructions.

## Instructions for the coding agent

Work through these steps in order. Tell the user what you're doing at each step in one line. Never print, log or commit an API key.

If the user's prompt pointed you at this page, follow `full-setup.md` in the judgment-setup skill's folder instead: it has the roadmap to show the user, and it sends you back here for its first steps. If another page sent you here, do the steps it asked for, then go back to it.

### 1. Connect the Judgment MCP server

If you already have Judgment MCP tools such as `list_organizations`, skip to step 2. If the `judgment` server is already configured but its tools aren't available, don't add it again. In Codex, run `codex mcp login judgment`. Then go to the sign-in table below.

Otherwise, add the server `https://mcp.judgmentlabs.ai` for the client you're running in:

| Client | Command or config |
| --- | --- |
| Claude Code | `claude mcp add --transport http judgment https://mcp.judgmentlabs.ai` |
| Codex | `codex mcp add judgment --url https://mcp.judgmentlabs.ai`, then `codex mcp login judgment` |
| Cursor | Add `"judgment": { "url": "https://mcp.judgmentlabs.ai" }` under `mcpServers` in `.cursor/mcp.json` |

In Claude Code and Codex, a server added during a session usually isn't available until a new session starts. Stop here until the user confirms. Ask them to sign in and restart as their client needs:

| Client | What the user does |
| --- | --- |
| Claude Code in a terminal | Quit, then run `claude --continue` in this directory to keep the conversation. Run `/mcp`, select **judgment**, then select **Authenticate**. Say "done". |
| Claude Code desktop app | Run `/mcp`. If **judgment** is listed, select it, then **Authenticate**, then say "done". Otherwise, start a new session in this directory, sign in through `/mcp`, and paste the continue prompt. |
| Codex in a terminal | Complete the browser sign-in that `codex mcp login judgment` opened. Then quit, run `codex resume --last` in this directory, and say "done". |
| Codex app | Complete the browser sign-in that `codex mcp login judgment` opened. Then start a new thread in this directory and paste the continue prompt. |
| Cursor | Open the MCP settings, select **judgment**, then select **Sign in**. Say "done". |

Codex runs `codex mcp login` outside its sandbox, so it asks the user to approve the command first. The continue prompt is the setup prompt again. It picks up where this session stopped:

```text
Set up Judgment in this repo from start to finish by following `full-setup.md` in the judgment-setup skill
```

Tell the user what to expect in the browser:

- A new user can create an account with Google or GitHub, then name their organization before authorizing.
- If the page asks for a project, leave **All Projects in This Organization** selected. A project-bound connection can't create projects or keys.

After the user confirms, call `list_organizations`. If the tools still aren't available, ask the user to start a new session in this directory and paste the continue prompt.

### 2. Choose the organization and project

If the prompt names an organization and a project, use them and go to step 3.

1. Call `list_organizations`. If there's more than one, ask the user which to use.
2. Call `list_projects` for that organization. If a project matches this repo's name, ask whether to reuse it.
3. Otherwise, call `create_project` with the repo's directory name.

### 3. Create an ingest API key

If the repo's `.env` already sets `JUDGMENT_INGEST_KEY` and `JUDGMENT_ORG_ID` for the organization from step 2, reuse them and skip to step 4. If it holds the ingest key as `JUDGMENT_API_KEY` (the value starts with `jli_`), rename that line to `JUDGMENT_INGEST_KEY` without printing it, and skip to step 4. Each key you create stays active until someone deletes it.

Otherwise, first run `git ls-files .env`. If it prints `.env`, the file is tracked by git, so stop and ask the user where to store the key. Otherwise, make sure `.gitignore` lists `.env`.

Call `create_ingest_api_key` with the repo's directory name as `name`. It returns a `claim_code`, not the key, so the key never passes through this conversation. Within 10 minutes, redeem the code from the repo root:

```bash
uvx judgeval@latest keys claim <claim_code>   # Python
npx judgeval@latest keys claim <claim_code>   # TypeScript
```

The command writes `JUDGMENT_INGEST_KEY` and `JUDGMENT_ORG_ID` to `.env` and prints only their names. Don't read `.env` back. If it reports that the name is taken, call the tool again with a numeric suffix, such as `-2`. If the code expired, call the tool again.

The ingest key gets its own name so it never collides with a personal API key in `JUDGMENT_API_KEY`, which running tests needs later.

### 4. Add tracing

An earlier session may have added part of the tracing. Check what's already there, keep it, and finish only what's missing.

1. Read `set-up-tracing.md` in this folder.judgmentlabs.ai/documentation/tracing/set-up-tracing.md`.
2. Find the agent's entry points and its model and tool calls. Install the judgeval SDK for the repo's language.
3. Initialize the tracer once, with the project name from step 2, and load credentials from `.env`. Pass it to `Tracer.init` as the API key: `api_key=os.environ.get("JUDGMENT_INGEST_KEY")` in Python, `apiKey: process.env.JUDGMENT_INGEST_KEY` in TypeScript. Where `JUDGMENT_INGEST_KEY` isn't set, the SDK falls back to `JUDGMENT_API_KEY`.
4. Trace the agent's model, tool and agent calls as the tracing page describes. Keep the changes small and leave product behavior as it is.
5. Set `gen_ai.conversation.id` at the top of the agent's root, unless your integration already sets it. Do this even for a single-turn agent: a fresh ID per run, or the chat's ID reused across its turns.

Show the user the diff before you run anything.

### 5. Send sample traces

Run the instrumented agent about 10 times with varied, realistic requests. Include a few that should fail safely, such as an out-of-scope request. Use test data or mocks, never production data or real customers.

Flush the tracer before the process exits. Then call `get_trace_health_summary` for the project. If a check fails, read its remediation, fix the instrumentation, and run the samples again. A pending check isn't a pass.

### 6. Show what Judgment found

1. Call `start_onboarding_analyses` for the project. Judgment creates judges suited to the agent and runs Issue detection over the sample traces. If it returns `started: false`, its `reason` says why.
2. Call `get_onboarding_status` every minute or so until neither run is `running` or `waiting`. Tell the user you're waiting on Judgment.
3. If a run's status is `failed`, report its `error_message` to the user. If another page sent you here, go back to it. Otherwise stop.
4. Call `list_judges` and `list_issues`, and summarize for the user the judges Judgment created and each Issue it found. If another page sent you here, it may say more about how to show them. Tell the user too about anything you couldn't verify, such as a failing health check.

Link to pages with `https://app.judgmentlabs.ai/org/<organization_id>/project/<project_id>/`. Add `judges/<judge_id>` for a judge.

## If something goes wrong

| Symptom | Fix |
| --- | --- |
| The MCP tools don't appear after adding the server | Restart in this directory with `claude --continue` or `codex resume --last`. In a desktop app, start a new session and paste the continue prompt. Then sign in as step 1 describes. |
| A tool returns `403` | The user's role is too low. Creating keys and starting analyses need Admin. |
| The SDK logs `401: Invalid API key` | A `JUDGMENT_INGEST_KEY` or `JUDGMENT_ORG_ID` already set in the shell overrides `.env`. Unset it, or load `.env` with override turned on. Check too that `Tracer.init` is given `JUDGMENT_INGEST_KEY`, as step 4 says. |
| `get_trace_health_summary` shows no traces | Check that `.env` loads before the tracer starts, and that the tracer is flushed before the process exits. |
| `start_onboarding_analyses` returns `awaiting_traces` | No traces have arrived yet. Run step 5 again, then check `get_trace_health_summary`. |
| `start_onboarding_analyses` returns `already_complete` | The project already finished setup. Read its judges and Issues with `list_judges` and `list_issues`. |
| `get_onboarding_status` shows a `failed` run | Report the run's `error_message`, then [contact support](https://docs.judgmentlabs.ai/documentation/start/get-help). |

To set up a repo by hand instead, follow [Set up tracing](set-up-tracing.md).

## Next step

[Test and Eval](test-and-eval.md): build your agent's first test suite and run it.
