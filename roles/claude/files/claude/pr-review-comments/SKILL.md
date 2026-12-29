---
name: pr-review-comments
description: "Works through open PR review comments one at a time, with TDD when applicable. Runs tests itself via run-tests (exception to the global no-running-tests rule, scoped to this skill). Replies to and resolves threads on request; never commits or pushes — the human does those."
keywords: pr review, review comments, address feedback, review threads
allowed-tools: Bash(pr-list-comments), Bash(pr-show-comment *), Bash(pr-reply-comment *), Bash(pr-resolve-comment *), Bash(git diff *), Bash(git log *), Bash(current-ticket), Bash(pr-current-ticket-description-file), Bash(run-tests *), Read, Grep, Glob, AskUserQuestion, Skill
---

# PR Review Comments

Process open review comments on the current PR, **one at a time**.

## Ground rules (non-negotiable)

- **One comment per turn.** Fix exactly one comment, then STOP. Wait for the commit confirmation before moving to the next.
- **TDD whenever applicable.** Red → green → refactor, by the book — and **the red phase is a hard gate**: write/adjust the failing test, run it, confirm the failure is the expected one, and do NOT write any implementation in the same turn. Never write the failing test and its implementation in the same turn. If not applicable (pure refactor, config, styles), say so in one line and proceed.
- **This skill runs its own tests via `run-tests`.** This is the one exception to the global "never run tests" rule — it applies only while working review comments, not to implementation work outside this skill. Never call pytest, yarn, dc exec, or any raw test command; always `run-tests <paths>` (via the /run-tests skill when available). Backend and frontend test runs are **sequential**, never in parallel.
- **Never touch git history.** No add/commit/push, no rebase/merge. The human does all of these manually. Replying to and resolving review threads is allowed, but **only** after the option is picked in step 6 — never unprompted.
- **Never use new patterns.** Reuse the conventions the target file/module already uses.
- **One atomic commit per fix.** When the fix is done, suggest a commit message — in English, short and descriptive (imperative mood, e.g. `Fix off-by-one in invoice total calculation`). Do not run the commit.

## Steps

1. **List open comments**:
   ```bash
   pr-list-comments
   ```
   This lists unresolved review threads, each starting with its thread id in brackets — `[PRRT_...]` (use it for the commands below), plus `[outdated]` if the comment is outdated and `[N comments]` if the thread has replies, then author, `file:line`, body, URL. Only the first comment is shown; use `pr-show-comment` for the full thread.

   **Bot review bodies.** Whole-review posts from bots appear as `[REVIEW-<id>] [bot review]` entries — a review *body* with multiple findings inside, not an inline thread. There is no per-finding thread to resolve: the review body is hidden/minimized as "resolved" only **after every finding in it has been addressed**. Until then it stays visible. Process its findings one at a time like normal comments; track which findings are done (the bot review body has a "Findings" and an "Open questions" section — enumerate them once when first read, and keep a running list of remaining ones). `pr-show-comment`/`pr-reply-comment` do not work on `[REVIEW-...]` ids — the body is fetched via `pr-list-comments` itself. To close a fully-addressed review body, ask Denis (step 6 flow) and, on confirmation, run `pr-resolve-comment REVIEW-<id>` — it minimizes the review body as RESOLVED. Never minimize a review body with unaddressed findings.

2. **Pick the comment to work on**. Take the next unresolved one (top to bottom), unless Denis asked for a specific one. Confirm with Denis which one you are starting if it's ambiguous.

   **Group related comments.** If a single change resolves two or more comments (same root cause, same code area), address them together in one turn as one group. Show which comments are in the group and why. One atomic commit covers the whole group — one suggested commit message, one test command set. In the handoff (step 7), show **each** grouped thread in full for Denis's decision on what to do with them.

3. **Read the full context**:
   - The full thread with replies:
     ```bash
     pr-show-comment <thread-id>
     ```
   - The file(s) at `path:line` from the comment
   - The surrounding call chain and related tests

4. **Triage the comment first**. Not every comment is a change request. After reading the full thread, classify it:
   - **Code change** → proceed to step 5 (fix with TDD)
   - **Question, optional suggestion, or informational note** → do NOT touch the code. Instead, draft a reply (see below) and go to step 6. For an optional suggestion, lay out what implementing it would imply and **ask Denis before implementing** — never implement on your own.

   **Reply drafting rules**:
   - Succinct and short — a few lines at most
   - In English
   - Human-sounding: write it as Denis would type it. Avoid characters a human wouldn't type (arrows like `→`, emoji, markdown decorations). Plain text.
   - Answer the question directly, or give a clear position on the suggestion with brief reasoning

5. **Fix with TDD** (when applicable):
   1. Write or adjust the failing test, run it yourself via `run-tests <paths>`, and verify the failure is the expected one (e.g. `AttributeError: no attribute 'filter_by_provider_type_name'`). Do not write any production code in this turn — end it with the handoff block (step 7), reporting the red as the summary.
   2. In the next turn, make the code change, run the full relevant test set again (green), and hand off with tests + commit message. If the red run failed for an unexpected reason, report it and stop — do not force the fix through.
   3. Then suggest a cleanup pass only if the tests would still pass.

6. **Ask what to do with the thread.** After the fix (or the drafted reply for non-code comments) is complete, show the thread **in full** (original comment + all replies, verbatim — re-run `pr-show-comment <thread-id>` if needed), then ask via the `AskUserQuestion` tool. Always ask — never assume, never act unprompted. Options (exactly these, in this order):
   - **Nothing**
   - **Reply** — post the drafted reply (per step 4 rules):
     ```bash
     pr-reply-comment <thread-id> "<drafted reply>"
     ```
     The thread is resolved manually after the reviewer responds. Never reply and resolve together — posting a reply and immediately closing the thread defeats the point of replying.
   - **Resolve only** — resolve the thread, no reply:
     ```bash
     pr-resolve-comment <thread-id>
     ```

   Replies are posted with the user's `gh` account, so they appear as the author — that's expected and fine. Only act on the option picked.

   **AskUserQuestion format** — one question, `header: "Thread"`, `multiSelect: false`:
   - `question`: "What should we do with this thread?" plus a one-line recap of the thread (author + file:line)
   - Options: `Nothing`, `Reply`, `Resolve only` (with descriptions above). If the thread was already answered on GitHub, drop the `Reply` option.
   - The `Other` option is added automatically — it can be used to give custom instructions (e.g. a different reply text).

7. **Hand off**. End every turn with the **fixed handoff block**, always in this exact order and shape (skip the commit line for non-code turns; skip the tests line when the agent already ran them and reported the result in `Summary`):

   ```
   Thread:    <thread-id> — <author> — <file>:<line>
   Summary:   <one line: what changed and why>
   Tests:     run-tests <paths>            (two commands, backend then frontend, when both changed)
   Commit:    <suggested message, imperative, English>
   ```

   - `Tests` must use this exact format: one `run-tests <paths>` command covering all test files (space-separated). If both backend and frontend changed, **two commands**, run sequentially (never in parallel):
     `run-tests api/...`
     `run-tests client/next_js/...`
   - Keep `Summary` to one line — no extra paragraphs around the block.

8. **Wait.** Do not start the next comment until the commit is confirmed. When it is, go back to step 1 (re-list, since threads may have been resolved or new ones added).

9. **When all comments are resolved**, before updating the PR description, show the **full regression command set**: one `run-tests` command (or two, backend then frontend, never in parallel) covering every test file touched during this session's fixes, so everything relevant runs once.

10. **Then update the PR description.** Run the `/pr-update-description` skill directly (it fetches the description, compares against `git diff origin/master...HEAD`, edits, and pushes via `pr-update-description`). No extra proposal step — the skill's own flow governs; only stop if the description turns out to be accurate, in which case say so in one line.
