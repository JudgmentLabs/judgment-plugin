
# Align a judge

Aligning shows the person a few verdicts, asks whether they agree with each one, and rewrites the rubric where they disagreed. A review of one of the judge's real verdicts is saved as they give it, so it appears on the judge's Alignment tab. Never claim the revised rubric agrees with them better until a test run shows it.

People skim and have little patience. Show one verdict at a time, in as few words as the person needs to decide.

## Pick verdicts to review

1. Call `get_judge` with `version: "production"` for the rubric, labels, and scope, so you start from what is live and not an unpromoted draft.
2. Call `discover_schema`, then pull this judge's recent verdicts with their reasons with `sql_query`. Trace and session judges' verdicts are in `telemetry.scores`, with `evaluation_scope` `trace` or `session`; keep only rows whose `judge_major_version` and `judge_minor_version` match the production version, because a review is recorded against it. Conversation judges' verdicts are in `conversations.scores`.
3. Read this judge's past reviews in `telemetry.judge_reviews`. Leave those traces out, and treat rows where `agreement` is false as disagreements already given: `human_label` is the label the person said is right and `comment` is why. Carry them into the revised rubric.
4. Pick 5 varied verdicts, rarest label first, and read the evidence behind each: the trace, each trace of the session, or the conversation's `conversations.items`.
5. When the judge has too few verdicts, such as an on demand judge that has not run, pick recent traces, sessions, or conversations it would grade, read them, and apply the production rubric yourself. Say these are your verdicts, not the judge's. Do not start a judge run to get verdicts.

## Review each verdict

1. Show one verdict at a time: one line on what happened, then the judge's label and its reason in one line. Name it by its trace, session, or conversation ID.
2. Ask whether they agree. Use your client's own tool for asking the person a question with options when it has one, such as `AskUserQuestion` in Claude Code or `request_user_input` in Codex, with "Agree" and, for a classification judge, each other label as options. Otherwise ask in plain text, with the options numbered. Never answer for them.
3. For one of the judge's trace or session verdicts, save the answer right away with `review_judge_verdict`, passing the verdict's `trace_id` and `span_id` from `telemetry.scores`, their correct label when they disagree, and their reason when they gave one. Conversation verdicts and your own verdicts are not saved: tell the person once, and carry on.
4. When they disagree and their reason is unclear, ask one question about the standard it turns on, never about the example itself: "Should a fix the reviewer already approved still need a reply?", not "Did the agent reply in thread 2?".

If they agree with every verdict, say so and offer to review more. Do not change the rubric.

## Save the revised rubric

1. Draft the whole rubric, starting from the production version and changing only what their disagreements require. Keep every other word, because the person reads the difference.
2. Show the change in two sentences, with the rewritten passages quoted, and ask whether to save it.
3. On a yes, call `update_judge` with `newVersionFromSource`: the production version as `sourceVersion`, an unused `targetVersion`, `promoteToProduction: false` so production does not change, and only the new prompt in `config`. Read that version back with `get_judge`.
4. Ask whether to make it the production version. On a yes, call `promote_judge_version`. If the person wants a measured result first, load the run-evaluations skill before starting a test run, and say that it spends Judgment Units.
