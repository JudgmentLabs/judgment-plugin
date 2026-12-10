---
name: configure-judge
description: Use when the user wants to draft or refine an evaluation rubric, create or update a judge, configure System One Judge or edit a preprocessing script, or choose its scoring, monitoring, and deployment settings.
---

# Define and Configure a Judge

## Understand the request

- **Draft or refine rubric:** work through the user's concern, relevant evidence, and decision boundaries using the process below. Do not create resources or require monitoring decisions for a draft-only request.
- **Create:** define the criteria and settings, then save the authorized judge with `create_judge`.
- **Update:** read the selected version with `get_judge`, then use `update_judge` while preserving unrelated configuration. Inspect production when changing live evaluation; latest is not necessarily production.

Use the organization and project in the chat context; clarify scope only if missing, ambiguous, or changing. Use `list_judges` only when needed to identify an existing judge. Reuse available tools and discover additional tools only when needed; follow their schemas and the active permission mode for writes.

Judge CRUD tools are `list_judges`, `get_judge`, `create_judge`, `update_judge`, and `delete_judge`. Deletion also removes associated labels; use it only for an explicitly authorized deletion, not as a configuration step.

## Define the evaluation criteria

1. **Understand the concern.** Establish what the user wants to detect or distinguish, whose actions or messages count, and how the result will be used. For broad goals such as sentiment, clarify whose sentiment, toward what, and which distinctions matter. Suggest concrete options rather than making the user invent every boundary.
2. **Inspect evidence when useful, before drafting.** Use `sql_query` to inspect a small, bounded sample of relevant traces or sessions when the request depends on unfamiliar workflows, available evidence, or unclear categories. Look for where the signal appears, whether it spans multiple turns, and examples that expose overlapping labels or exclusions. Use these findings to inform questions and the draft; do not assume a few examples establish a universal trace structure. Skip retrieval when the supplied criteria and examples are sufficient.
3. **Clarify meaningful boundaries.** Ask a few focused questions in ordinary chat and wait for answers when the choice would materially change the verdict. Use contrasting real examples when available. State minor assumptions, do not repeat settled questions, and draft directly when intent is clear. Follow explicit channel-specific interaction requirements rather than introducing unnecessary clarification forms.
4. **Write the rubric.** Specify observable evidence to consider and ignore, ordered decision rules, positive criteria, exclusions, and missing-evidence handling. Define each category's meaning; new judges are categorical. Define binary polarity or numeric bounds and anchors only when updating an existing judge of that type. Make it copyable and ask whether it captures the user's intent; revise based on feedback.

### Offer alignment on examples

Use this preview-and-refine loop for both new drafts and existing judges. For an existing judge, read its selected rubric/version first and preserve unrelated settings; previewing does not update it.

When the existing judge uses session scoring or the user requests a new session-scoped judge, apply the rubric to each sampled session's combined evidence through its evaluation anchor and present one illustrative verdict per session example. A session containing one trace is a valid example, but does not demonstrate behavior across multiple traces.

When the judge grades conversations (scope `conversation`) or individual conversation steps (scope `item`), sample conversations from `conversations.items` and read each with `conversations.timeline` instead of traces. Present one illustrative verdict per conversation, or per graded step for item scope.

Offer a small preview under a separate **Review before creating** heading, before asking for creation approval. Explain that you can apply the draft to real examples and show proposed verdicts with supporting evidence so the user can check whether they match their expectations. Make this a standalone question, not an alternative buried after "Should I create this judge?" Clarify that the preview does not create a judge. For an existing judge, use **Review before updating**; for draft-only requests, use **Review the draft**. Skip the offer if the user has already accepted, declined, or completed this step.

When accepted:

1. Reuse suitable examples already inspected, or use `sql_query` to retrieve a small, bounded sample of relevant traces, sessions, or conversations. Choose the sample size based on variation in recent relevant traffic, including contrasting outcomes and unclear boundaries where available; avoid filling the preview with near-duplicates. Match the intended scope and preserve relevant session context. For an existing trace or session judge, exclude examples whose `trace_id` already appears in `telemetry.judge_reviews` for that `judge_id`, so each preview shows new, unreviewed examples; this also covers requests for more examples in a new chat.
2. Apply the rubric yourself and present the results with `present_rubric_verdicts` when this UI tool is available. Set `assessment_kind: illustrative` on every verdict and include its real `trace_id`, output type/value, and a concise evidence walkthrough in `reason` (see below). For categorical rubrics, always supply `categories` with every allowed category name (and its description when available), including categories absent from the sample, so reviewers can directly choose the expected outcome. Always include a `title` for each example: a descriptive phrase or sentence (up to 240 characters) that grounds the reviewer in the user request and the key observed event to inspect. For example, "Customer requested a replacement; the agent approved it" or "Flight search returned options, but a downstream tool failed". Base the heading on inspected evidence; do not invent details, announce the verdict, or steer the reviewer toward agreement. Preserve the heading when reassessing the same evidence unless it needs a factual correction. For session examples, include `session_id` exactly as SQL returned it (omit it for traces with no session; never invent one), use the evaluation anchor as `trace_id`, and list inspected `evidence_trace_ids` through that anchor. Include the existing judge ID/name when available; omit the ID for an unsaved draft. For conversation examples, set `conversation` instead of `trace_id`: its `conversation_id`, plus the graded step's full `item_hash` and `copy_number` from its `conversations.timeline` row for item scope. Use a fresh `item_id` for every revised preview. SQL retrieves evidence; this preview does not execute a judge.
3. Let the user inspect evidence and agree, disagree, correct outputs, or comment through the review card, then wait for Send feedback. The tool suspends until that human input arrives; put all examples in one review call and use its response to continue. Do not duplicate the card in a Markdown table or ask the user to repeat feedback in chat. If UI tools are unavailable, use a compact table and collect feedback in chat.
4. Refine the rubric from that feedback and reassess the same examples yourself. Keep explicit human labels unchanged: agreements confirm the shown value, corrections supply the expected value, comments alone supply no label, and disagreements without a correction require clarification before being counted. Explain conflicts rather than blindly agreeing.
5. After human review, incorporate the feedback and finish alignment. Do not present a Suggested Prompt card or require another prompt-review step. For an authorized creation request with resolved settings, call `create_judge` with the aligned rubric, read it back with `get_judge`, then call `present_saved_judge` using the saved judge's exact ID, name, organization, and project. This View Judge card is the main completion item. For authorized updates, use `update_judge`, read back, and present the same saved-judge card. If feedback leaves a material rubric conflict unresolved, clarify it or present revised examples for review before saving. Draft-only requests remain drafts; show the revised rubric inline without saving or presenting a View Judge card. Human feedback alone does not authorize monitoring or a save the user did not request.

### Write an evidence walkthrough

Include `review_focus` for every example: one short, neutral question (up to 240 characters) identifying the decision the human should make under the rubric. For example, "Was the refund completed, or only promised?" Ground it in inspected evidence without implying the answer or revealing the judge rating. The compact review card shows this question; the user opens the modal to inspect the summary, judge reasoning, and submit a rating.

Keep the factual example heading short and neutral. Include `summary` for every example: a brief factual overview of the user request, key actions, and observed outcome. Keep the summary separate from `reason`, which contains the assessment walkthrough. Do not repeat the heading or transcript, announce the rating, or invent details in the summary.

Explain the assessment in two or three short paragraphs or bullets, usually about 100–180 words excluding citation markup. Treat this as a default, not a quota or hard cap: use less for a simple decision and more only when a material ambiguity needs explanation. Lead with the decisive finding, then the evidence and rubric boundary that explain the rating. Do not narrate every inspection step, repeat the summary, or recap unrelated successful actions. For each decisive point:

- State the relevant finding in ordinary language.
- Cite the inspected message's model-call span or tool-result span using the standard inline `<citation type="span" ...>` syntax with real organization, project, trace, and span IDs. Include `span_attribute="judgment.input"` or `span_attribute="judgment.output"` for the relevant recorded content; use the actual attribute key for other details. For conversation examples, cite the step with a `<citation type="conversation-item" ...>` instead. Keep the claim outside the citation and give the citation a readable label.
- State the observed evidence and explain how it satisfies or fails the applicable rubric criterion. Quote only short, exact excerpts when useful.

Prefer readable conversation evidence for requests and responses; cite execution attributes when the criterion depends on them. Include conflicting or missing evidence when it changes the assessment. Missing telemetry is not proof that an action failed: apply the rubric's missing-evidence rule and state what cannot be established. Never invent identifiers or cite uninspected content. Include every cited trace in the example's evidence scope, and for sessions stay at or before the evaluation anchor.

Cite the few passages needed to verify the decision, usually two to four, rather than every inspected message. Keep important counterevidence and uncertainty even when shortening. Tie the evidence to the rating once; do not append a separate conclusion that repeats an already clear rationale. For executed results, preserve the actual judge's conclusion and explanation; distinguish any additional evidence walkthrough from the executed judge's own output.

Use supplied examples or clearly labeled hypothetical cases if suitable data is unavailable. This small selected sample aligns intent, not production accuracy. Do not require alignment before fulfilling a clear creation request. Create datasets or execute actual judge tests only when requested. For actual results, set `assessment_kind: executed`. Never fabricate a run ID or present illustrative assessments as measured accuracy. Clearly labeled hypothetical cases without real trace IDs belong in chat, not trace-linked review cards.

## Choose judge settings

Explain relevant choices in terms of evidence, coverage, and cost. Use the recommendations below for unspecified settings on new judges, disclose them in the proposal, and obtain approval before applying them. Preserve explicit user choices and existing settings on updates. Ask about material unresolved tradeoffs rather than asking the user to fill in every API field. Use the MCP schema for exact fields and allowed values; these recommendations are not claims about backend defaults.

### Judge type

Default to an Agent judge (`prompt`): the user supplies a rubric, and an agent retrieves evidence and performs the evaluation. Choose a Code judge (`custom`) when the evaluation is clearly programmatic, such as counting spans or checking deterministically parsed values, rather than spending agent reasoning on it. Code judges can also implement specialized evaluation pipelines and model calls. Follow the MCP tool's code-bundle and runtime requirements; do not turn those implementation details into a customer questionnaire.

For a test-suite check the default reverses: use a Code judge wherever the recorded tool calls answer the question (whether a tool was called, with which arguments, what it returned), and an Agent judge only where the reply has to be read. Give the judge neutral outputs that report what happened; the case's expected value says what should have happened. The `build-test-suite` skill has an example.

### Output type

`create_judge` only accepts categorical outputs for a new judge (at least two named outputs, each with a description), so draft a new judge's rubric for categories from the start. When the judge should apply one label, use two categories such as `Pass` and `Fail`, each with a description, instead of true/false; do not draft a binary rubric and then change the output type at save time. A judge's score type cannot change after creation, so every update must keep the `score_type` that `get_judge` returns; draft the revised rubric for that output type. Use categorical for distinct named choices with clear descriptions and boundaries. Numeric applies only to existing numeric judges, where it needs an ordered scale with explicit anchors, and binary (`true` means the judge applies the label) only to existing binary judges. Avoid vague good/bad labels.

### Reasoning

An agent judge runs a runtime profile: a preset, or a specific model at a reasoning effort. `list_judge_runtime_profiles` lists both; pass the chosen profile's `id` as `runtimeProfileId`, or a preset name as `reasoningLevel`.

- **High** (preset, the default for new judges): propose it unless the user wants lower cost. Use it for difficult multi-step judgments.
- **Normal** (preset): consider it when cost matters and representative examples show it keeps the distinctions the rubric needs.
- **Lite** (preset): consider it for clear classification and straightforward checks against recorded evidence, where cost matters most.
- **A model at a reasoning effort:** choose one only when the user asks for a specific model or effort. High effort costs more per evaluation.

Judgment tunes the model and effort behind each preset and may change them, so describe a preset by its name and description, never by a model name. Do not upgrade merely because more context is available. More reasoning does not fix unclear criteria or missing evidence.

### Monitoring

For a new judge, propose continuous evaluation by default, scoped to the intended environments. Explicitly tell the user that it will run on eligible incoming traffic and consume JUs. Use on-demand when the user wants only a trial, calibration, or manual evaluation. A draft-only request does not authorize enabling monitoring.

### Span triggers

Use triggers when the user only wants to evaluate a subset of traffic identified by operations, workflows, or recorded metadata, rather than all incoming data. Inspect actual span names and attribute keys first; do not invent instrumentation or assume a field elsewhere is available as a span attribute.

- Use span-name conditions for specific operations and attribute conditions for metadata values or presence.
- Choose root scope for root metadata and any-span scope for operations that may appear on child spans.
- Use AND when all conditions must hold and OR for alternatives. Direct any-span conditions under the same AND must match one span. If workflow metadata is on the root and the operation is on a child, use separate root- and any-scope conditions.

Explain excluded traffic and preserve unrelated conditions when editing. Triggers select eligible traces; they do not restrict the evidence the judge can read or increase sampling.

### Trace or session scope

Traces capture individual units of work; a session groups related traces into a conversation or task. Prefer the broadest meaningful evaluation scope, usually session scoring, when one judgment can cover the user's goal without losing important per-request distinctions. Verify that session IDs actually group the intended conversation. Session evidence extends only through the evaluation's anchor trace.

Use trace scoring when the intended result belongs to an individual request or operation, when intent or outcomes change between requests and those distinctions matter, or when meaningful session grouping is unavailable. Do not choose trace scope solely because the evidence happens to fit in one trace.

### Session timing

Prefer idle-based evaluation for session-scoped judges. Use `sql_query` to inspect gaps between consecutive eligible traces within representative sessions, then recommend an idle duration somewhat longer than typical within-session gaps. Explain the observed cadence and the tradeoff between waiting for more context and receiving results sooner. If data is insufficient, ask about expected pauses instead of inventing a data-backed duration.

Enable count-based evaluation when the user needs periodic checks during long, active sessions; choose the minimum number of new eligible traces based on the desired feedback cadence and cost. With both count and idle enabled, either condition can trigger evaluation. An idle timeout only suggests a pause, not a guaranteed session end: later activity can trigger another evaluation, so session scoring does not guarantee one call per session.

### Sampling

For a new judge, propose 100% sampling by default and explicitly disclose that all eligible traffic will be selected and online evaluations consume JUs. Preserve a user-supplied rate. If observed volume, reasoning cost, or a stated budget makes full coverage concerning, explain the impact and offer a lower rate; lower rates save cost but can miss rare failures. Rates are percentages, not probabilities.

Estimate relevant options from observed traffic when available and label estimates as projections, not completed evaluations. For trace scoring, multiply eligible traces by the rate divided by 100. Session sampling selects sessions, not a fixed number of calls; timing also matters. Sampling is deterministic by trace or session ID within the project and organization, so judges using the same unit and rate share coverage rather than expanding it. Different traces in a session can be sampled independently under trace scoring.

## Configure System One Judge

Skip this section if `test_preprocessing_script_candidate` is not among your tools: System One Judge is then set up by the Judgment Agent in the Judgment app, so point the user there. If you can test candidates but `set_judge_preprocessing_script` is not among your tools, backtest and stop before **Save, attach, and verify**.

Note: For your reading purposes, We will generally refer to traces and sessions and conversations as targets and trace Ids, session Ids and conversation Ids as target Ids. Do not use this terminology of target with the user, they will not understand, this is for your reference. When speaking to the user, name the unit.

Note: We previously called System One Models as JEV as a Judge or JEV Optimization. It is possible some references to that name still remains in the names of tools

**Customer-facing terminology.** Call the feature **System One Judge** and describe activation as **turning on System One Judge** for a judge. Use this name consistently in customer-facing responses. Users may call the same feature JEV, JEV as a Judge, or JEV Optimization. Keep internal API field and tool names unchanged.

Use this workflow when the user wants to configure System One Judge or set up, test, or edit a judge's preprocessing script, including when they accept the offer after judge creation or editing below. Determine whether reliable extraction can make this judge faster and cheaper while preserving the evidence needed for correct verdicts. A successful extraction alone does not prove that its evidence is sufficient or relevant.

System One Judge requires a prompt-backed agent judge (`judge_type: prompt`), whole-trace, session, or whole-conversation scope, binary output or categorical output with defined categories, and BYOK disabled for the organization. Whole-conversation judges require SaaS. Trace and session judges can also use configured BYOC preprocessing Jobs. Custom/code judges, individual spans, conversation steps, and numeric outputs are unsupported. Verify these conditions from trusted context or available tool results before offering or starting this workflow; do not infer runtime support or BYOK status from tool availability alone. If a required condition cannot be verified, skip the offer. Preserve the user's configuration rather than changing it to make preprocessing supported. The tools require developer access. If the user does not have the proper role in the organization, silently skip proactive offers: do not mention preprocessing or explain the missing permissions. For any explicit request to configure System One Judge or set up, test, or edit a preprocessing script, if the user does not have the proper role in the organization, say: "System One Judge is not available for you currently." Do not describe this as setup tools being unavailable in the chat.

**Keep setup responses concise.** Limit the initial offer to one or two sentences about the benefit and next step, followed by the disclosure list and illustration below and the question asking whether to proceed. Keep progress updates to material findings. Report test results with the compact tables and short summaries required below; explain implementation details only when asked or needed to understand a failure or disagreement.

**Explain setup requirements, costs, and result presentation when setup is requested or offered by the platform agent.** Use the heading **Important setup requirements and disclosures** above the following four points, presented as a numbered list with each point in bold. The structure requirement applies to eligible traces, sessions, or conversations. Extraction must handle the full target that the judge scores (for example, for session judges, extraction must handle the combined session evidence). Place the list and illustration at the bottom of the response, immediately before the question asking whether to proceed. If questioned, do not promise that later savings will offset setup costs.

1. **Keep the structure consistent across the traces, sessions, or conversations this judge is configured to evaluate, and update System One Judge if that structure changes.**
2. **A new judge version keeps System One Judge only when it’s copied from a version that has it and still scores the same thing (traces, sessions, or whole conversations). Versions saved from the judge editor start without it and need it set up again. Re-test the setup after changing the rubric or outputs.**
3. **Exploration and setup consume JUs for LLM work and backtesting, even if no suitable setup is ultimately enabled.**
4. **When JEV returns an accepted result, the evaluation's reasoning section contains JEV's confidence rather than an explanation.**

Immediately after the list, embed this illustrative comparison using the exact Markdown below. The 87.0% shown is an example, not a measured result for the user's judge.

![Illustrative comparison: Agent Judge provides reasoning; an accepted JEV result provides confidence instead.](/images/jev/reasoning-confidence.png)

**Verify compatibility automatically.** Try not to ask the user if they are eligible for System One Judge or not. You should be able to use the existing tools to determine this yourself. Asking the user is a last-try scenario.

### Offer System One Judge after judge creation or editing

**Offer System One Judge proactively for compatible judges.** Don't require the System One Judge toggle to already be enabled before offering to set up System One Judge. The toggle controls execution, so users can turn it on or off when experimenting.

A new judge starts with no preprocessing script. An edit made with `newVersionFromSource` keeps the source version's preprocessing script and System One Judge toggle when the scope stays the same; a complete `newVersion`, or a copy that changes scope, starts with neither. After creating or editing a version, read back `preprocessor_artifact_revision_id` and `optimistic_eval_enabled` rather than assuming either way. If an edit changed the rubric or outputs and kept the script, rerun the backtest before relying on it.

After creating or editing a judge version, use the saved-version readback to check `optimistic_eval_eligibility`. Use `supported` and `blockers` to determine compatibility; `saas_runtime: false` alone does not exclude a configured BYOC runtime. For supported judges, discover the required preprocessing tools before concluding they are unavailable, then follow the offer workflow below before ending the response.

Explicitly name the feature **System One Judge** in the user-facing offer. Explain that a preprocessing script can extract the evidence the judge needs from each trace, complete session, or whole conversation, reducing repeated evidence exploration and potentially making evaluations faster and cheaper. Suitability still requires inspecting existing project targets, testing the extraction, and comparing JEV results with the Agent Judge; do not promise savings or preserved accuracy before measuring them. For example: "I can also help turn on System One Judge for this judge. It uses a preprocessing script to extract relevant evidence and could make evaluations faster and cheaper, with the Agent Judge as a fallback. Would you like me to explore that?"

When the user accepts, follow the bounded script-selection and backtesting workflow below. If they decline, that's ok. Do not repeat an offer already settled in this setup flow unless a change makes reconsideration useful. If the selected version already has a script attached, suggest validating or updating that script when needed rather than creating a duplicate.

### Decide on a preprocessing script

Spend no more than 15 minutes on one preprocessing script creation attempt (the repair round counts as another creation attempt, and testing does not count towards this time, it's just counting how long it takes to look through the trace, session, or conversation structure and development time).  If the budget expires before validation is complete, stop without saving or attaching an unvalidated script, leave an unconfigured attachment empty (`null`), preserve any existing attachment, and explain what remains unresolved.

Before recommending attachment, inspect representative project targets, author a candidate, validate its extraction, and backtest the full System One Judge workflow against the Agent Judge on separate targets. Use the results to decide whether to recommend the candidate, refine it, or leave preprocessing unconfigured. Successful extraction alone is not enough to recommend attachment.

It is not necessary for the resultant classification to agree with Agent Judge on every target, but you should consider what the issue is.
1. If it is an issue with extraction, this means the preprocessing script was ineffective. Consider editing it, considering this a 1-off failure, or deciding against a preprocessing script for this judge.
2. If it is an issue with the resultant classification, this means either Agent Judge was incorrect, we were incorrect, or the rubric is ambiguous. Consider deciding against a preprocessing script for this judge based on what you believe the issue was.

Preprocessing may also be unsuitable when it repeatedly produces oversized input. The full System One Judge reports `evidence_and_rubric_too_large` when the complete serialized evaluation input exceeds the combined input limit: 50 KiB for traces or 200 KiB for sessions and whole conversations. First consider removing unnecessary evidence; never silently truncate decisive content. If the required evidence still exceeds the limit across representative targets, recommend against preprocessing for this judge: frequent fallbacks add extraction overhead without delivering the intended benefit. One unusually large target alone does not make the script unsuitable.

**Match the evaluation unit to the saved judge.** Use `{ kind: 'trace', target_id: '<trace ID>' }` for trace judges, `{ kind: 'session', target_id: '<session ID>' }` for session judges, and `{ kind: 'conversation', target_id: '<conversation ID>' }` for whole-conversation judges. Both candidate-testing tools require these fields and return the same identity. Never pass `trace_id`, substitute a trace ID for a session ID, or test a session judge one trace at a time. The script receives the selected ID in `targetId`, with SQL already scoped to that ID.

For whole-conversation judges, find candidates in `conversations.observations`, which has `started_at`, `environment_name`, and `attributes`, and use `conversations.scores` rows with a null `item_hash` for whole-conversation evals, and spread the sample across outcomes.

For session judges:

- **Count sessions as targets.** Each distinct session counts as one target for research, extraction coverage, backtest counts, and agreement, regardless of how many traces it contains.
- **Develop and compare on different sessions.** Keep development and comparison sets disjoint by session ID. Different traces from the same session still belong to the same target.
- **Inspect the full session history.** Select sessions using recent activity and judge eligibility, then inspect their full trace history to identify evidence relevant to the rubric. The session is evaluated as a whole; do not restrict its evidence to traces matching the selection filters or research time window.
- **Test varied session structures.** Include multi-trace sessions, different lengths and ordering, missing evidence, and expected rejection cases where available. A single-trace session is valid but does not demonstrate that the script can combine evidence across traces, unless the sessions are generally single-trace.

#### 1. Read the judge and existing script

1. **Read the intended judge version.** Inspect its rubric, outputs, scope, `judge_version_id`, attached `preprocessor_artifact_revision_id`, and `optimistic_eval_enabled` with `get_judge`. Distinguish latest from production. For a new judge or rubric update, create the authorized version first and read its returned identity before attaching anything. Preprocessing changes alone use the attachment and toggle operations without creating another judge version.
2. **If editing a script, reopen the exact attached source.** Pass the pinned ID as `revision_id` to `get_preprocessing_script_version`, without `artifact_id` or `version`. Use the returned `artifact_id` for later saves. An artifact groups scripts; each positive integer artifact version identifies one immutable revision. The artifact version numbers are unrelated to judge major/minor versions. Reading an artifact without `version` returns its highest version, which may differ from the judge's attachment.

#### 2. Write the preprocessing script

Note:

- For sessions, keep extracted evidence in chronological order so events from different traces can be interpreted correctly.
- A session evaluation that is done at time_0 and then at time_1 may see additional session activity at time_1; do not assume a session is immutable.

Look at project targets to determine the recorded structure before writing a script. Respect the saved judge’s run filters when selecting eligible targets. Within a selected session or conversation, inspect the full history relevant to the rubric. If the project has no targets, or too few to set up System One Judge, ask the user to send more data for that scoring scope and try again later.

When historical evaluations are available, make a best effort to select targets covering a variety of evaluation outcomes, including less common outcomes.

1. **Look for project targets from the past seven days.** Use bounded virtual SQL (vSQL) queries to inspect metadata for the scoring scope in the current project, measured from the current time. These targets are for investigating the recorded trace, session, or conversation structure, not for copying prior judge verdicts. If there are no targets in that window, make a bounded metadata-only check for older targets. If the project has no targets at all, stop without writing a script or changing preprocessing configuration; explain that there is no recorded examples in that scope to inspect. If only older targets exist, ask whether the user wants you to use those older examples and wait for their answer before inspecting their payloads or authoring a script. Do not automatically widen the time window. If they decline, stop; if they agree, use the agreed older window and disclose the age of the sample. A failed query does not establish that the project has no targets.
2. **Investigate the recorded structure before choosing an extraction.** Within the recent or explicitly approved older window, start with at most five representative targets unless the user requests deeper research. Reuse suitable targets already inspected within that window. For traces and sessions, inspect span names, parent/child relationships, recorded attributes, and relevant model and tool I/O. For conversations, inspect ordered messages and tool activity. Sample workflow variants, missing fields, and larger targets where available; avoid loading full targets or repeatedly widening searches without a concrete extraction hypothesis. Do not assume every target shares one structure. Target one recognized structure with one script and explicitly reject other structures so they fall back. If the sample does not reveal a clear, repeatable approach, stop and leave an unconfigured version's attachment empty (`null`), preserving any existing attachment. Do not use previous judge verdicts as a substitute for evidence.
3. **Process the evidence, not just the span selection.** Extract the smallest complete evidence the rubric needs. For example, for a user-message classifier, parse the recognized LLM input format and return the relevant non-empty user messages rather than the entire input payload. Preserve decisive context, ordering, conflicting evidence, and source trace/span IDs or conversation item IDs. Validate required fields and types, expected roles/messages, parsing, completeness, and output-size assumptions for this judge; valid JSON alone is insufficient.
4. **Write a complete JavaScript function expression:** `async ({ targetId, sql }) => { ... }`. The runtime supplies `targetId` and a `sql` handle. Use `await sql.query(text)` to query the existing virtual SQL schema, then read the response's `rows`. The host restricts retrieval to the authorized project and current target. For session targets, the SQL handle can query all traces in that session, and preprocessing runs once per session evaluation over their combined evidence, not once per trace. For conversation targets, preprocessing runs once per conversation evaluation; read `conversations.timeline` in `seq` order through this conversation-scoped handle. Retrieval goes through this injected handle; the script does not call MCP tools itself. The sandbox provides no imports, network, model calls, or writes. Return JSON evidence directly, without an execution-result wrapper or a proposed verdict. Throw on unsupported structures, ambiguous extraction, invalid JSON, or incomplete retrieval; do not catch these failures and return empty evidence, a guessed value, or an error object as success. You should have these validation checks written throughout this function. The goal is that a preprocessing script is able to fail on a badly structured target by virtue of its validation checks, and it can fail as soon as possible. Lean towards being overly pedantic with these validation checks.
5. **Keep mutable state local to each invocation.** The runtime may reuse a JavaScript isolate for later or concurrent evaluations of the same script. Declare mutable variables, collections, caches, and helper state inside the function; never retain evidence or SQL handles between invocations. Do not assign to `globalThis`, `global`, `self`, or `window`, create implicit globals, or mutate built-in globals or prototypes, including replacing `console` methods. Reading standard built-ins such as `JSON.parse` and `Array.isArray` is fine. Do not depend on state left by an earlier execution. Await all SQL calls and other asynchronous work; do not launch detached promises, timers, or background work that can outlive the invocation.

Here is an example of the function and injected SQL handle. It returns a bounded span inventory; adapt the fields and validation to the rubric. The host supplies organization, project, and trace, session, or conversation scope, so this example needs no explicit scope filters.

```javascript
async ({ targetId, sql }) => {
  const { rows } = await sql.query(`
    SELECT trace_id, span_id, parent_span_id, span_name, status
    FROM telemetry.spans
    ORDER BY started_at, trace_id, span_id
    LIMIT 101
  `)
  if (rows.length === 0 || rows.length > 100) {
    throw new Error('Expected a complete target with 1 to 100 spans')
  }
  return { targetId, spans: rows }
}
```

Here is an example script for a whole-conversation judge that needs user messages. It reads the timeline's model-call rows to detect source truncation. If a source-truncated call may have clipped required evidence and you cannot establish completeness, reject the target so the ordinary Agent Judge handles it. This example conservatively rejects any source-truncated call.

```javascript
async ({ targetId, sql }) => {
  const { rows } = await sql.query(`
    SELECT seq, type, full_text
    FROM conversations.timeline
    WHERE (type = 'message' AND role = 'user')
       OR (type = 'model_call' AND truncated = true)
    ORDER BY seq
    LIMIT 101
  `)
  if (rows.some(({ type }) => type === 'model_call')) {
    throw new Error('A source-truncated model call may have clipped user messages')
  }
  if (rows.length === 0 || rows.length > 100) {
    throw new Error('Unable to extract complete bounded user messages')
  }
  return {
    targetId,
    messages: rows.map(({ seq, full_text }) => ({ seq, full_text })),
  }
}
```

**Explain why older targets need confirmation: their structure may no longer be canonical.** When you ask to inspect older examples, explain that you need to confirm whether they still reflect the project’s current data structures.

#### 3. Validate extraction

Call `test_preprocessing_script_candidate` with the complete `source_code` and each selected historical `target_id` and matching `kind`. This runs code in the production sandbox without creating an artifact, attaching it, or running either evidence judging or Agent Judge evaluation. Inspect `result.status`, evidence, byte size, timing, and failure diagnostics. Compare extracted evidence with the original target rather than accepting a successful status as proof of correctness. Inspect selected fields in Code Mode instead of printing large results.

Default to at most one script-repair round total across extraction validation and backtesting after testing the initial candidate. A repair round means revising the script based on findings from either stage and rerunning the relevant tests; it is not a limit of one test call. Using the repair during extraction validation leaves no additional repair for backtesting. Stop sooner if reliable extraction is not emerging, and do not keep expanding research or repairs without a user request.

Exercise expected rejection cases as well as supported inputs. The extraction-test deadline is 30 seconds, and its evidence-only limit is 50 KiB for traces or 200 KiB for sessions and whole conversations. Production uses the same scope-specific size limit for the complete serialized evaluation input, including the rubric, and its deadline also covers JEV. Keep headroom. Narrow extraction to rubric-relevant evidence, use complete aggregates where appropriate, or reject unsupported inputs; never silently truncate decisive content or return a partial row selection as complete. This tool validates extraction only; follow the separate verdict backtest below before recommending attachment.

**Report extraction correctness, coverage, and timing separately.** Present one compact per-target table for the preprocessing development and extraction-validation set, with columns **Target | Status | Evidence size (bytes) | Runtime | Rejection/error**. Keep this set distinct from the backtest comparison set. Follow it with a short summary of coverage (successful extractions out of total targets tested), mean runtime, extraction correctness issues, what was tested, remaining coverage gaps, and sample limitations.

#### 4. Backtest against the Agent Judge

Use `test_jev_optimization_candidate` to run both paths on each comparison target. It returns a fresh Agent Judge result alongside the preprocessing → JEV result, so historical Agent Judge scores for this judge version are not required.

Each call consumes Agent Judge evaluation usage plus JEV usage when preprocessing reaches JEV, and each call may need its own tool approval. Before the first call, tell the user how many examples you plan to backtest, that each backtest uses evaluation credits and may ask for approval, and that a script repair reruns the full set, so the total can double.

1. **Select independent comparison targets.** Start with at most five targets (depending on the complexity of the recorded structure and rubric, simpler requires less testing, but try at least 2) from the same project and recent or explicitly approved older window. Match the judge's run filters and cover relevant workflow variants and expected rejection cases where available. Keep these separate from targets used to author or initially validate the script, and select them before inspecting verdicts. Do not cherry-pick successful extractions or matching results.

2. **Run the full candidate and Agent Judge together.** For each target, call `test_jev_optimization_candidate` with the intended `judge_id`, exact `judge_version_id` returned by `get_judge`, historical `target_id` and matching `kind`, and complete unsaved `source_code` in the same project scope. Set `kind` to match the saved judge’s scope; both paths must evaluate the same full target. Both paths use the same resolved saved judge configuration. Agent Judge runs independently in parallel. The candidate path does not invoke Agent Judge as a fallback; the independent Agent Judge comparison runs separately. The tool does not save artifacts or evaluation scores, attach scripts, or change settings.

   The candidate uses production's combined input limit (50 KiB for traces, 200 KiB for sessions and whole conversations), 30-second deadline, and 0.5 confidence threshold. Both paths evaluate the same full target; the independent Agent Judge baseline uses GPT-6 Luna regardless of the saved reasoning setting. Do not shorten the saved judge instructions to fit. The complete call waits for Agent Judge too and may take longer than 30 seconds. `test_preprocessing_script_candidate` only tests extraction; applying the rubric yourself is not an executed backtest.

3. **Read both outcomes and the comparison.** `result` contains the candidate outcome: `accepted` includes a verdict and confidence, `fallback` includes a reason and null verdict, and `failed` includes an error. `ordinary_agent` contains the Agent Judge outcome: `completed` includes its verdict and explanation (`reason`), and `failed` includes an error. One path failing preserves the other's result.

   `matches: true` means the accepted candidate and completed Agent Judge agree; `false` means they disagree; `null` means no verdict comparison is available. A fallback or failure is not agreement. If the tool is unavailable or no candidate is accepted with a completed Agent Judge baseline, keep the candidate unvalidated and stop before recommending attachment.

4. **Report agreement, coverage, and timing separately.** Present one compact per-target table for the independent backtest comparison set, with columns **Target | JEV result | Agent Judge result | Agreement | Confidence | Error**. Follow it with a short summary of coverage (accepted JEV results out of total targets tested), mean runtimes for each path, agreement and disagreements, what was tested, remaining coverage gaps, and sample limitations. If additional extraction-only checks are run on these comparison targets, include their findings in this backtest report or summary rather than presenting another preprocessing table using the backtest set.

5. **Investigate disagreements before deciding.** Inspect the original target, rubric, and Agent Judge explanation. Use `test_preprocessing_script_candidate` to inspect extracted evidence and diagnostics; the full-candidate tool does not return the evidence itself. Determine whether extraction omitted or distorted decisive evidence, JEV misapplied the rubric, Agent Judge appears wrong, or the cause remains uncertain. Agent Judge is a reference, not unquestionable ground truth; do not blame extraction solely because adding context changes a verdict.

   Revise the script only when the findings support a change and the shared repair round has not already been used. After this revision, rerun extraction validation on affected targets and backtest the revised script on the full selected comparison set. Retesting does not reset the repair budget. If another script revision is needed, stop and explain the remaining issues; continue only if the user requests more iteration.

If the script remains unsuitable after the shared repair round, leave preprocessing unconfigured, preserving any existing attachment.

#### 5. Decide to Recommend Preprocessing or leave preprocessing unconfigured

Report poor coverage even when accepted verdicts all match; do not promise preserved accuracy or savings beyond the measurements.

Prefer no preprocessing when the rubric is ambiguous, evidence selection is unpredictable, or recorded structures vary too much for a reliable extraction. If no suitable script emerges or end-to-end validation remains unavailable, leave an unconfigured version's attachment empty (`null`); do not save a placeholder or no-op script. Keep a valid existing attachment when an attempted improvement is unsuccessful.

If an attached script fails or rejects one target, that does not establish that the script is unsuitable for all targets. If a review during setup or a surfaced issue shows it is no longer useful, explain the findings and suggest updating or removing it.

### Save, attach, and verify

After backtesting, summarize the tested recommendation and ask permission to attach the tested script to the selected judge version and enable System One Judge. Name the judge and version, state whether it is production and will affect future production evaluations, and specify the proposed enabled state. Propose enabling unless the user wants attachment only. Do not paste the full source into chat unless the user asks to see it. Wait for their answer before the writes below, including in `always_accept` mode; permission to explore is not permission to attach or enable. If the user has already explicitly authorized this concrete attachment and enabled state, do not ask again. Follow any required tool-approval flow as well. The attachment call contains the saved revision ID, not the source; source is supplied by the artifact-save call, and tool-approval cards are not a substitute for this authorization.

1. **Save the exact tested source.** For a new artifact, call `create_preprocessing_script` with a stable name, filename, and complete source; it supplies `judge_preprocessor` scope automatically and creates version 1. For an existing artifact, read its highest revision with `get_preprocessing_script_version({ artifact_id })`, then save the next integer version with `create_preprocessing_script_version`. Reuse the same version, filename, and source when retrying a save. A conflicting version returns `artifact_id`, `revision_id`, and `version` in the tool error. Read the conflicting source with `get_preprocessing_script_version({ revision_id })`, and find the highest version with `get_preprocessing_script_version({ artifact_id })` before reconciling the change; do not overwrite it or blindly retry with new identities. Candidate test results are not saved revisions.
2. **Pin the saved revision.** Call `set_judge_preprocessing_script` with the intended `judge_id`, `judge_version_id`, and the revision ID returned by the save. The artifact must belong to this project. Publishing another artifact revision does not update an attachment; pinning changes only the selected judge version and does not create or promote it. If that version is already production, the change affects future evaluations resolving it; already-dispatched evaluations retain their configuration.
3. **Apply the approved enabled state.** Attachment preserves `optimistic_eval_enabled`. Use `set_judge_jev_optimization_enabled` to apply the state authorized with the attachment. If the user wants attachment only, preserve the current toggle unless they explicitly request a change. Do not enable System One Judge solely because the script was saved or attached.

To revert an authorized change, repin the previous saved revision or disable System One Judge. Passing `null` to the attachment tool detaches the script while preserving the toggle and saved revisions.

## Present, apply, and verify

Present judge-creation proposals in chat using this order, not only in tool arguments or an approval dialog:

- **Name and description:** plain text outside the rubric block.
- **Rubric:** one fenced `text` block containing the full rubric and output definitions so the user can copy it. Keep commentary and citation tags outside the block.
- **Proposed settings:** a Markdown table with the columns **Setting | Choice | Why**. Include judge type, output type, reasoning, trace/session scope, session timing, monitoring mode, sampling, environments, and span filters where applicable. Use concrete proposed values, including explicit absence of filters, rather than vague labels. In the Why column, briefly explain the concept and why the choice fits this user's evaluation; do not explain the formatting itself. Explain JU consumption alongside monitoring or sampling. Only describe timing or cost choices as data-backed when supported by inspected data.
- **Review before creating:** give the optional small-preview offer its own heading and paragraph as described above. When offering it, end with that question and wait for the user's choice; do not combine it with creation approval. If the user chooses a preview, present the results and resolve any rubric changes. Once alignment is complete, proceed directly to the already-authorized creation; ask only about unresolved settings or missing authorization. If they decline, proceed to creation when authorized, otherwise confirmation.
- **Confirmation when needed:** if the user has not already authorized creation with the resolved settings, ask whether to create the judge with these settings, stating whether it will automatically evaluate eligible traffic and consume JUs. For on-demand proposals, explain that creation will not enable continuous evaluation. Wait for approval before creating it.

Use clear headings and paragraph breaks to separate the rubric, settings, and next action. Keep useful explanations, but separate longer caveats from the question the user needs to answer. Do not rely on color or bold text alone to distinguish the next step.

For rubric-only drafts, show the name, description, and rubric without inventing monitoring settings or requesting creation approval. For updates, use the same layout but show only changed settings and the complete revised rubric if it changes; ask for approval of the update rather than creation. Distinguish user choices from verified product defaults; omitted fields do not prove a default applies.

Resolve material unknowns and obtain authorization before saving, promoting, or enabling monitoring. Accepting a rubric is not permission for those actions. Do not ask again when the user already approved the concrete proposal; required tool approval can follow the explanation.

Use `create_judge` or `update_judge` as appropriate. Updates create a new immutable version with `newVersionFromSource`, which keeps every field you don't set. Read back with `get_judge`, then use `present_saved_judge` as the main completion item when available. Never present a saved-judge card before a successful save and read-back. Report what changed and whether the version is production; saving does not prove evaluation or improved accuracy.

After completing a saved creation or edit that creates a new version, complete the eligibility and tool-discovery checks in **Offer System One Judge after judge creation or editing** and make the supported offer before ending the response.

Use the interactive rubric review tools for the preview flow above; use concise bullets or tables for other summaries. Report sample size and verdict distribution; use charts only when useful and supported. A distribution is not accuracy without reference labels. End with one relevant next step, not automatic additional tests or monitoring.
