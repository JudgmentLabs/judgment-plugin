---
name: judgment-mcp
description: Use when you need live data on how an AI agent behaves - what fails in production, which judge labels a change moved, or how a test run did - or when asked about Judgment data, the Judgment MCP, or querying traces.
---

# Query live Judgment data

- Use Judgment MCP for live Issues, traces, labels, and test runs. Find the project in `.judgment/judgment.json`, or with `list_projects`.
- Call `discover_schema` before `sql_query`. Query traces and judge labels with SQL.
- Compare two test runs with `compare_test_suite_runs`.
- Use `search_docs` and `read_doc_page` for product and SDK how-to, and `get_skill` for a procedure the server ships.
- Sign in with OAuth. Keep credentials out of chat.

## Docs

- [Connect coding agent](https://docs.judgmentlabs.ai/documentation/connect/connect-your-coding-agent)
- [MCP tools](https://docs.judgmentlabs.ai/documentation/reference/mcp-tools)
- [Query with SQL](https://docs.judgmentlabs.ai/documentation/agents/query-with-sql)
- [SQL schema](https://docs.judgmentlabs.ai/documentation/reference/sql-schema)
