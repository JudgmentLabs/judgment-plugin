---
name: judgment-setup
description: Use when working in a repo that builds an AI agent (model calls, tools, or an agent SDK) and has no .judgment/ folder, to offer Judgment setup once; and when integrating Judgment or judgeval, adding tracing, checking first traces and trace health, or wiring MCP.
---

# Set up Judgment

## Offer setup

If the repo builds an AI agent and has no `.judgment/judgment.json`, offer once, in one line: "Want me to set up Judgment here? It traces the agent and builds a first test suite." Don't offer again after a no.

On a yes, follow [Set up the whole loop](https://docs.judgmentlabs.ai/documentation/start/full-setup.md). It covers tracing, judges, Issues, a first test suite and one round of improvement, and asks the user at each decision.

## Set up tracing only

- Read the current docs with `search_docs` and `read_doc_page` before you instrument. Do not invent SDK calls.
- Instrument one real agent path. Start with the integration that already runs that path, so the root, model calls, tool calls, input, output, and session reach the project.
- Exercise that path. Confirm the traces arrived, then check trace health with `get_trace_health_summary`, before you call setup done.
- Sign in to Judgment MCP with OAuth. Use an ingest API key for the SDK. Keep credentials out of chat.
- Keep the instrumentation change small. Leave judges and test suites out of tracing setup.

## Docs

- [Set up tracing](https://docs.judgmentlabs.ai/documentation/tracing/set-up-tracing)
- [Choose an integration](https://docs.judgmentlabs.ai/documentation/tracing/integrations)
- [Trace health](https://docs.judgmentlabs.ai/documentation/tracing/trace-health)
- [Auth & projects](https://docs.judgmentlabs.ai/documentation/reference/authentication-and-projects)
