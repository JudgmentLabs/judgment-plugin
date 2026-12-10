# Judgment plugin

The official [Judgment](https://judgmentlabs.ai) plugin for Cursor, Claude Code,
and Codex. One repo installs:

1. **The Judgment MCP server** at <https://mcp.judgmentlabs.ai>: read Issues,
   traces, judges, labels, datasets, and test runs from your editor. Trace
   queries go through `discover_schema` and `sql_query`. The same server can
   read current docs with `search_docs` and `read_doc_page`.
2. **Skills** under `skills/`. They come up while you develop an agent, propose
   a Judgment step in one line, and act only when you say yes:

   | Skill | When to use it |
   | --- | --- |
   | `judgment-development-loop` | While you change an AI agent, propose the matching Judgment step: a case for a bug, a test environment for a new tool, a suite run before and after a prompt or model change. |
   | `judgment-setup` | Offer setup in an agent repo without Judgment, add tracing, and check first traces and trace health. |
   | `judgment-mcp` | Query traces and other live project data from the editor. |
   | `judgment-issues` | Check open Issues before agent work, and work an Issue or a Fix with handoff. |
   | `judgment-judges-and-tests` | Cover an agent change with cases and test environments, create judges, and run test suites. |
   | `build-test-suite` | Write test cases, checks and test environments. |
   | `run-evaluations` | Start a test run, and set up or check online judges. |
   | `configure-judge` | Write a rubric, and create, tune or deploy a judge. |
   | `align-judge` | Align a judge with what you mean, from your answers and labels. |
   | `production-issues` | Inspect, rank, fix and manage saved Issues. |

   The skills carry their full instructions in this repo. They don't fetch
   instructions from a server.

## What the plugin does

- **Connects to Judgment.** It adds one remote MCP server,
  <https://mcp.judgmentlabs.ai>. You sign in with OAuth in the browser, and the
  tools act with your role in the organization you choose.
- **Reads your Judgment data.** Tools read traces, judge labels, Issues,
  datasets, dashboards, test suites and their runs, and your organization's
  billing usage and invoices.
- **Changes your Judgment data, when you ask.** Tools can create and update
  projects, judges, datasets, test suites, test environments, dashboards, saved
  views, scheduled tasks, mappers, Issues and memory files, and can delete
  judges, datasets, test suites, saved views, mappers and memory files. They
  can also tag traces, record your reviews and labels, set alerts and display
  rules, and mute a health check. Two tools reserve an API key (ingest or
  personal) and return a one-time code, not the key.
- **Spends Judgment Units, when you ask.** Test runs, backfills and judges on
  live traffic are billed. The skills tell you before starting one.
- **Runs `judgeval` in your repo.** The setup and test skills run the `judgeval`
  CLI (`npx judgeval` in TypeScript), edit your agent's code to add tracing, and
  write `.judgment/` and `.env`. They ask before starting, and the improvement
  loop can work on a branch and open a draft pull request for you to review.

The plugin has no hooks and runs no program of its own.
`scripts/sync-procedures.sh` is a maintainer tool that no skill runs.

Full tool list: [MCP tools](https://docs.judgmentlabs.ai/documentation/reference/mcp-tools).
Connect and auth: [Connect your coding agent](https://docs.judgmentlabs.ai/documentation/start/connect-your-coding-agent).

## Install

### Cursor

Install this Git repository so Cursor loads the skills and the MCP server
together.

#### Team marketplace

On Teams and Enterprise, an admin adds the marketplace:

1. Open the Cursor dashboard, then **Plugins & MCPs**.
2. Under **Team Marketplaces**, select **Add Marketplace**.
3. Select **Import from Repo** and paste
   <https://github.com/JudgmentLabs/judgment-plugin>.
4. Add the `judgment` plugin. Set installation to **Default Off**,
   **Default On**, or **Required**.
5. Save. Turn on **Auto Refresh** if you want pushes to update the marketplace.

With **Default Off**, developers open **Customize** and install `judgment`.
**Default On** and **Required** install it for them. Each developer then opens
the `judgment` MCP server and completes **Sign in** in the browser.

#### Your own Cursor

In agent chat, run:

```text
/add-plugin https://github.com/JudgmentLabs/judgment-plugin
```

Install `judgment` from **Customize**, then **Sign in** on the `judgment` MCP
server.

#### MCP server only

To add only the MCP server, without the skills, paste this link into your
browser's address bar. Cursor opens and asks you to confirm the install.

```text
cursor://anysphere.cursor-deeplink/mcp/install?name=judgment&config=eyJ1cmwiOiJodHRwczovL21jcC5qdWRnbWVudGxhYnMuYWkifQ%3D%3D
```

Then **Sign in** on the `judgment` MCP server.

#### Local checkout

Copy this repo to `~/.cursor/plugins/local/judgment`, then run **Developer:
Reload Window**. On Enterprise, an admin turns on **Allow Local Plugin
Imports** under **Dashboard** > **Settings** > **Security & Identity** >
**Marketplace and Plugins**. Use a real copy, because a symlink loads only when
its target stays inside `~/.cursor/plugins/local`.

### Claude Code

```bash
claude plugin marketplace add JudgmentLabs/judgment-plugin
claude plugin install judgment@judgment-plugin
```

Start a new session, run `/mcp`, select `plugin:judgment:judgment`, and select
**Authenticate**.

If you previously added the Judgment MCP by hand, remove it so you don't end
up with two servers:

```bash
claude mcp remove judgment
claude mcp remove judgment-mcp
```

### Codex

```bash
codex plugin marketplace add JudgmentLabs/judgment-plugin
```

Open `/plugins` in Codex, select the `judgment` marketplace, and select
**Install plugin**. To install from the shell instead, run
`codex plugin add judgment@judgment`. Start a new thread, then sign in:

```bash
codex mcp login judgment
```

## Authentication

The shipped `.mcp.json` contains only the production server URL. OAuth is the
way to sign in. On first use the client opens a browser, you authorize
Judgment, and the client stores the access token. No API key is committed in
this repo.

During OAuth, select the organization and leave **Project** set to **All
Projects in This Organization**. A project-specific grant hides cross-project
discovery tools.

### API key when OAuth is unavailable

Use a personal API key from **Settings** > **Personal API Keys**. MCP doesn't
accept ingest API keys. Copy the organization ID, then export both values:

```bash
export JUDGMENT_API_KEY="<your-personal-api-key>"
export JUDGMENT_ORG_ID="<your-organization-id>"
```

The key has the same permissions as your role. A Viewer key can read. Writes
need Developer. The client sends `Authorization: Bearer <key>` and pins the
connection to one organization with `X-Organization-Id`.

#### Cursor

Add this to `~/.cursor/mcp.json` (every workspace) or `.cursor/mcp.json` (one
project):

```json
{
  "mcpServers": {
    "judgment": {
      "url": "https://mcp.judgmentlabs.ai",
      "headers": {
        "Authorization": "Bearer ${env:JUDGMENT_API_KEY}",
        "X-Organization-Id": "${env:JUDGMENT_ORG_ID}"
      }
    }
  }
}
```

#### Claude Code

Run:

```bash
claude mcp add --transport http judgment https://mcp.judgmentlabs.ai \
  --header "Authorization: Bearer $JUDGMENT_API_KEY" \
  --header "X-Organization-Id: $JUDGMENT_ORG_ID"
```

#### Codex

Add this to `~/.codex/config.toml`:

```toml
[mcp_servers.judgment]
url = "https://mcp.judgmentlabs.ai"
bearer_token_env_var = "JUDGMENT_API_KEY"
env_http_headers = { "X-Organization-Id" = "JUDGMENT_ORG_ID" }
```

#### Pin one project

To pin one project as well, add an `X-Project-Id` header with the project ID.
It requires `X-Organization-Id`. A project-bound connection hides
organization-level tools such as `list_projects`.

Reload the client after changing MCP config. A `401` with an API key usually
means `JUDGMENT_API_KEY` is missing from the environment the client runs in.

Confirm the connection by asking the agent to call `list_organizations`, then
`list_projects`, and to return the IDs without making changes.

SDK tracing still needs its own organization ingest key (`JUDGMENT_API_KEY`
starting with `jli_`) and `JUDGMENT_ORG_ID`. OAuth for MCP doesn't replace
those SDK credentials. See
[Set up tracing](https://docs.judgmentlabs.ai/documentation/connect/set-up-tracing).

## What's inside

```
judgment-plugin/
├── .cursor-plugin/plugin.json   # Cursor manifest (skills + .mcp.json)
├── .claude-plugin/              # Claude Code plugin + marketplace
├── .codex-plugin/               # Codex plugin manifest
├── .agents/plugins/             # Codex marketplace manifest
├── .mcp.json                    # Judgment MCP (prod URL), for every client
├── assets/                      # logo and composer icon
└── skills/                      # judgment-development-loop, judgment-setup,
                                 # judgment-mcp, judgment-issues,
                                 # judgment-judges-and-tests
```

All three clients load `.mcp.json`, which points at
<https://mcp.judgmentlabs.ai>.

Each client invokes a skill with its own prefix:

| Client | Invoke `judgment-setup` |
| --- | --- |
| Claude Code | `/judgment:judgment-setup` |
| Codex | `$judgment-setup` |
| Cursor | `/judgment-setup` |

The other skills follow the same pattern. Claude Code namespaces MCP
tools as `mcp__plugin_judgment_judgment__<tool>` (for example
`mcp__plugin_judgment_judgment__list_issues`). Use the full name in permission
rules or subagent tool lists.

## Local development

```bash
claude --plugin-dir .        # load this checkout for one session
claude plugin validate .     # schema-check the Claude Code plugin
```

## License

[Apache-2.0](LICENSE). [Privacy policy](https://app.judgmentlabs.ai/privacy).
