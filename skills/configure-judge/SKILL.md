---
name: configure-judge
description: Use when the user wants to draft or refine an evaluation rubric, create or update a judge, or choose its scoring, monitoring, and deployment settings.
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

System One Judge is set up by the Judgment Agent in the Judgment app. Point the user there.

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

Use the interactive rubric review tools for the preview flow above; use concise bullets or tables for other summaries. Report sample size and verdict distribution; use charts only when useful and supported. A distribution is not accuracy without reference labels. End with one relevant next step, not automatic additional tests or monitoring.
