---
name: judgment-mcp
description: Use when you need live data on how an AI agent behaves - what fails in production, which judge labels a change moved, or how a test run did - or when asked about Judgment data, the Judgment MCP, or querying traces.
---

# Query live Judgment data

- Use Judgment MCP for live Issues, traces, labels, and test runs. Find the project in `.judgment/judgment.json`, or with `list_projects`.
- Call `discover_schema` before `sql_query`. Query traces and judge labels with SQL.
- Compare a run with an earlier one with `compare_test_suite_run_to_baseline`, which lists the cases that changed.
- Use `search_docs` and `read_doc_page` to look up product and SDK details. The procedures are this plugin's other skills.
- Sign in with OAuth. Keep credentials out of chat.

## Docs

- [Connect coding agent](https://docs.judgmentlabs.ai/documentation/start/connect-your-coding-agent)
- [MCP tools](https://docs.judgmentlabs.ai/documentation/reference/mcp-tools)
- [Query with SQL](https://docs.judgmentlabs.ai/documentation/judgment-agent/query-with-sql)
- [SQL schema](https://docs.judgmentlabs.ai/documentation/reference/sql-schema)
