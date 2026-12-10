---
name: align-judge
description: Use when asked to align a judge with what the person actually means, or to open, continue, refine or finish an alignment session. Covers finding the rough edges in a rubric, writing a short questionnaire, pre-filling trace labels from the answers, drafting and verifying the rubric change, and refining it over more rounds.
---

# Align a judge

An alignment session is a persisted object the person answers: a short questionnaire about rough edges in the rubric, then traces to review. It belongs to the person. You prepare it and act on their answers; you never answer for them.

A session works in rounds. Each round drafts a rubric and verifies it as a draft judge version on the person's labels. If they are not happy with the result, the session stays open and the next round builds on that draft: their labels stay, you ask only about what still disagrees, and you draft again. The session closes when they promote a draft or drop it.

Where the person answers depends on where they talk to you. In the Judgment app, they answer on the session page. Anywhere else, such as Claude Code or another MCP client, they cannot see the page, so run the session in this chat (see "Run it in this chat"). There the person answers only questions about the standard; you label every trace from their answers and never walk them through the traces.

People skim and have little patience. Everything you write is read in seconds, so the questionnaire should take under a minute and each trace should be understood at a glance. Prefer 2 or 3 questions over 5, and cut any word the person does not need to decide.

Read the session with `get_alignment_session` before doing anything. What you do next depends on its state:

- No open session for the judge (`list_alignment_sessions`, status `needs_review`): open one.
- Questions unanswered: in the app, stop and tell the person where to answer, without waiting or polling. Otherwise, ask them here.
- Questions answered, traces without a `human_value`: fill them in.
- Traces filled in, no drafted rubric: draft the rubric.
- Rubric drafted, traces not all labeled: in the app, point the person to the session. Otherwise, settle the rest with more questions and draft again as in "Run it in this chat".
- Latest round verifying or verified (`rounds[-1].verification`): report its `backtest`. If the person wants to keep refining, start the next round.
- Session reviewed or dismissed: it is closed. Open a new one only if the person asks.

## Open a session

1. Call `get_judge` with `version: "production"` for the rubric and labels, so you start from what is live and not an unpromoted draft. Quote it exactly later, so read it closely.
2. Call `get_judge_alignment_report` to see how often the judge agrees with the people who labeled it, per version, and the newest cases they disagreed on. Then pull recent verdicts with their reasons (`discover_schema`, then `sql_query`), count labels per value, and read a few traces of each value, rarest first.
   If the judge has too few recent verdicts to review, for example because it runs on demand, offer to score recent targets with an eval backfill: call `preview_eval_backfill`, then `start_eval_backfill` with `judge_ids` set to only this judge, a small `max_targets` such as 20, no `rules`, and `apply_judge_scope: true`, so it scores only targets the judge would score online. Show the preview's count and Judgment Unit estimate and say the run spends Judgment Units. Wait until `get_eval_backfill` shows the run `completed` before you continue.
3. Find where the rubric is silent, vague, or contradicted by what the judge did. Each question gauges the person's opinion on the standard, which they can answer from what they already believe without reading anything: "Should a fix the reviewer already approved still need a reply in a later thread?", not "In this conversation, did the agent reply in thread 2?". It is not a reading test about one trace; the traces are for labeling, and your job is to apply their answer to them. Skip anything the rubric already settles and anything a person cannot decide.
4. Write at most 5 questions, most important first. For each:
   - `title`: one plain question about the standard, at most 12 words, that a person can answer from their own judgment. Use everyday words, never rubric jargon such as "establish", "evaluation point" or "material requirement". A yes/no question is best.
   - `finding`: at most 30 words of markdown: why the answer matters, in one sentence, with at most one short example as an illustration and the key term in **bold**. The person must be able to answer without opening it. Never write ids or "trace 3".
   - `rubric_before`: the rubric's own words, copied exactly.
   - `options`: 2 or 3 readings. Prefer "Yes" and "No", or the judge's own label names, as the `label`; the policy goes in `rubric_after`. `label` is at most 5 plain words; `rubric_after` is one markdown sentence of at most 20 words that the rubric would say. Do not mark one as recommended.
   - `evidence`: optional, up to 3 spans that illustrate the question, with a plain label each. It is background for a person who wants it, never something they must read to answer.
5. Pick about 8 traces to review, rare verdicts and closer-look cases first. Each needs a `title` of at most 10 words and the judge's actual `judge_value` from the result, plus a `reasoning_summary` of at most 20 words.
   Put 1 to 3 of the judge's own `<citation ...>label</citation>` elements, copied exactly as written, inside the `reasoning_summary` sentence. They become clickable links to the cited span or message, and their markup does not count toward the word limit. Never write one the judge did not make.
   For a conversation judge, review conversations instead: give `conversation_id` (not `trace_id`) on each item, and cite a message as evidence with `conversation_id` and `item_hash` (the item hashes in the judge's own `<citation>` elements).
   For a judge that scores each step of a conversation (its scope is `item`), review steps instead: each item is one step the judge scored, so also give that score's `item_hash` and `copy_number` (`conversations.scores`), and the `judge_value` it gave that step. Pick steps from several conversations, and name the step in the `title`, not the whole conversation. Verifying counts a step the draft no longer scores as a disagreement.
   For a session judge (`online.session_scoring` is true), review sessions instead. Take each session's latest score of the judge (`telemetry.scores` with `evaluation_scope = 'session'`) and give that score's `trace_id` on the item: it stands for the session up to that trace, which is what the judge graded and what verifying grades again. Read the whole session before writing the item's `title`, and cite evidence from any of its traces.
6. Call `create_alignment_session`. In the app, give the person the link to the judge's Alignment tab and stop. Otherwise, start asking the questions here.

## Fill in the traces

After the questionnaire is answered, call `prefill_alignment_session_items` with one label per trace without a `human_value`. You label on the person's behalf: each label is recorded as theirs, and they change the ones they disagree with.

- Apply the person's answers exactly. If an answer does not decide a trace, leave that trace out.
- `agent_value` must be one of the judge's labels.
- `agent_reason` is one markdown sentence of at most 25 words that names which answer decided it, with the label in **bold**. Reuse a citation from the judge's reasoning when it shows why.

## Draft the rubric

Call `propose_alignment_session_rubric` with the whole rubric, starting from the latest round's `base_judge_version` and changing only what the answers require. Keep every other word, because the person reads the difference. Never present a before and after score you did not measure. Verifying it (on the session page, or in this chat as in "Run it in this chat") saves the rubric as a new draft version of the judge, grades the cases they labeled with it, and shows the measured result on the session. Production does not change until they promote that version.

Tell the person what changed in two sentences, and that verifying tests it as a draft they can then promote or keep refining.

## Refine after verifying

When the latest round is verified and the person wants to keep going:

1. Read its test run with `get_test_suite_run_results` (the round's `verification.test_suite_id` and `run_id`), and find the labeled traces where the draft still disagrees with the person.
2. Read the draft with `get_judge` at the round's `verification.judge_version`; the next round quotes it.
3. Call `add_alignment_session_questions` with at most 5 new questions, only about those disagreements. This opens the next round on the draft. Do not repeat a question the person already answered.
4. Once they answer, draft again with `propose_alignment_session_rubric`, starting from that draft. Their labels carry over, so do not ask them to relabel.

When the draft matches every label but the person wants to check it on more, add up to 5 recent traces or conversations the session does not have with `add_alignment_session_items`, rare verdicts and ones the draft's rules are most likely to change first, with the judge's actual verdict as `judge_value`. Pre-fill the ones their answers decide, and draft again only after they label the rest. In this chat, settle the rest with more questions as in "Run it in this chat" instead.

## Run it in this chat

When the person cannot see the session page, they answer only questions about the standard, never questions about a trace. You label every trace from their answers. With N questions, ask N times, plus a follow-up only when a reply is unclear, they ask something back, or traces are left that their answers do not decide. You still never answer a question for them.

Ask with your client's own tool for asking the person a question with options when it has one, such as `AskUserQuestion` in Claude Code or `request_user_input` in Codex: the `title` as the question, the `finding` as its context, and each option's `label` as a choice. Otherwise ask in plain text, with the options numbered.

1. Before the first question, say in one sentence that you will label the traces from their answers and then grade the drafted rubric on those labels as a draft version, which spends Judgment Units.
2. Ask the questions one at a time. Record each reply with `answer_alignment_session_question`, quoting their words in `person_said`.
3. Fill in the traces from their answers as above, without showing them the traces. If their answers leave a trace undecided, find what about the standard it turns on, add that as a question with `add_alignment_session_questions` (written like the others, never about the trace itself), ask it, and fill in again. Repeat until every trace has a label.
4. Draft the rubric as above, then call `verify_alignment_session` without asking again. When resuming a session, if you have not said so in this chat, first say that grading spends Judgment Units and wait for a yes.
5. Grading runs on its own. Read the session with `get_alignment_session` when the person asks, or once a few minutes later if you are still working, and report the agreement before and after from the latest round's `backtest`, with the rubric change in two sentences. While its `verification.status` is `running`, say it is still grading.
6. Ask whether to promote the draft or keep refining. To promote, call `promote_judge_version` with the round's `verification.judge_version`, then `complete_alignment_session` with status `reviewed`. To keep refining, follow "Refine after verifying". If they want to drop the session, use `dismissed`.

If the person volunteers that a trace's label is wrong, record their label with `answer_alignment_session_items`, quoting their words in `person_said`, before you verify.

## Without alignment sessions

If the alignment session tools, such as `create_alignment_session`, are not available, follow `without-alignment-sessions.md` in this skill's folder instead of the steps above.
