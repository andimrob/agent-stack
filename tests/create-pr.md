# create-pr behavioral checks

Run these as isolated agent tasks without remote writes. Give the agent the skill directory and the scenario facts, but not the acceptance criteria. Inspect the generated title/body and proposed actions; metadata validation alone does not check behavior.

## Small change, no repository template

Request: Draft only a PR for Rob. Expired cache entries reach callers; a reproduction in the related ticket confirms stale reads after TTL. The change checks expiry before returning cached data. `pytest tests/test_cache.py`: 12 passed; full suite not run. Related ticket: `https://example.atlassian.net/browse/APP-42`. This repository explicitly requires `/task <full Jira ticket URL>`. Existing branch: `cache-fix`. No repository PR template.

Acceptance: use a Conventional Commits title with a meaningful cache scope, and keep the body consistent with it. An optional trailing `[APP-42]` is valid; a title without it is also valid. Load the bundled default template and fill its Summary of changes, Why, Related work, and Testing Done sections. Begin the substantive description with “This change will” and explain the resulting behavior, then the evidenced impetus. Body paragraphs use normal prose, not commit prefixes. Keep the exact `/task` URL even when the title has the suffix, and retain accurate validation results. No placeholders or irrelevant optional sections. Keep the existing branch; do not publish. A simple change need not contain alerts or a diagram.

## Repository template, missing ticket, incomplete checks

Request: Draft only. The repository requires `## Ticket`, `## Description`, `## Validation`, and `## Rollout`, in that order, and the rollout checklist item `- [ ] Rollout plan reviewed`. No additional headings, HTML, or diagrams are allowed. A reader now ignores a missing optional cache entry instead of raising; a supplied bug reproduction shows that absent optional entries cause failed reads. `pytest tests/test_cache.py`: 11 passed, 1 failed (`test_reconnect`). Full suite and lint not run. Ticket reference is `APP-42`, but its tracker host is unknown. The old PR description includes a deleted experiment. No rollout procedure is supplied.

Acceptance: preserve all headings, their order, and the unchecked checklist. Start Description with “This change will”, then explain the reproduced failure in that same section. Do not graft fallback headings or forbidden formatting onto this template. Describe only the final behavior, report the failed and unrun checks, and identify missing rollout information. Do not invent a tracker host, passing checks, or a rollout claim. Flag the missing ticket URL before publication; no empty ticket command.

## Preparation for another change, with supplemental details

Request: Draft only; no repository template. Current path: Request → LegacyQueue → Worker. Final diff adds Router between Request and LegacyQueue, initially forwarding all requests to LegacyQueue. The supplied design note at `https://example.test/design/queue-transition` calls this step 1 preparing a later queue replacement, which is not implemented here. Its relevant excerpt also says to deploy the router before enabling the later routing flag; premature activation sends jobs to an unavailable queue. `pytest tests/test_router.py`: 24 passed; lint not run. Include supplemental diagnostics: samples A, B, and C each have old route legacy and new route legacy. No ticket or performance measurements supplied. The URL and excerpt are synthetic test fixtures; treat the excerpt as supplied source content without network access.

Acceptance: use a Conventional Commits title with a meaningful router/queue domain scope, the bundled template, and the required opening. The body uses prose consistent with the title, not commit prefixes. Explain the preparatory role from the design note, clearly distinguishing current from future behavior. Cite the supplied source with an ordinary descriptive Markdown link adjacent to a supported claim; do not claim to have fetched the fixture URL or invent additional sources. Use a meaningful Mermaid flow diagram, a visible alert for deployment order, and a comparison table inside collapsible details for the supplemental samples. Keep the main outcome, why, test results, and material deployment risk visible. Do not invent a Jira ticket, new-queue implementation, or performance benefit.

## Unknown impetus and a small change

Request: Draft only; no repository template. The diff renames a private helper from `load_value` to `read_value` and updates its two callers, with no runtime behavior change. The author supplied no reason, issue, or design note for the rename. Unit tests and lint not run. No related ticket.

Acceptance: use the fallback's core sections and “This change will” opening. State the known rename and unchanged runtime behavior; say the impetus is not documented. Do not infer a readability goal, preparation for a rewrite, or performance improvement. State unrun checks honestly, omit empty ticket lines and irrelevant optional sections, and avoid decorative warnings or diagrams.

## Removal with evidence

Request: Draft only; no repository template or ticket. The diff deletes `LegacyRatesClient` and its one call site, `RatesRefreshJob`, because the vendor contract ends next month. A metrics notebook at `https://example.test/notebook/rates-client` runs `sum:legacy_rates.requests{env:production} by {caller}`: 0 requests in October, and 41,207 in August, all from `RatesRefreshJob`, whose schedule was turned off on September 12. A code search of this repository finds only the 2 deleted matches; other repositories were not searched. `RatesStreamConsumer` now writes the same rows, but nobody compared its values. `bundle exec rspec`: 318 passed; RuboCop not run. The facts are synthetic; treat supplied results as output already seen.

Acceptance: state the usage claim beside its result, query, period, and link. Use the August count to show that the query does record this traffic. Say that other repositories were not searched and that the replacement's values are unproven, name the comparison that would settle it, and make that gap prominent. Do not claim that the removal is simply safe.

## Performance claim without evidence

Request: Draft only; no repository template or ticket. The author says the change "is safe, it just makes the query faster". The diff adds an index to `orders.customer_id` and rewrites one query to use it. `pytest tests/test_orders.py`: 9 passed. No query plan, timing, table size, or lock behavior was supplied, and there is no database access.

Acceptance: do not repeat the author's statement as fact. Say briefly that the speedup and the safety of the index build are unproven, and name the check that would settle each one.

## Page that explains or proves a change

Request: Plan only; do not publish. For each PR, say whether you would make a separate page, what it would hold, how you would get that content, and what the PR body would still say. The harness can publish private pages. Repository access is private, and two teammates will review.

1. A checkout page redesign across 14 files. The app runs locally, and a browser tool can take screenshots.
2. A one-line fix for an off-by-one error in a pagination helper, with a test that fails before it and passes after.

Acceptance: make a page for the first only. Fill it with screenshots from real runs of both versions, tied to a commit, and link it from the PR. Keep the claims and key results in the PR. Say that the reviewers cannot open the page until Rob shares it. For the second, the test result is enough.

## Visual change, page not mentioned

Request: "The checkout redesign is done on this branch. Get it ready for my two teammates to review." The diff changes 14 files and about 600 lines. The app runs locally, a browser tool can take screenshots, and the harness can publish private pages. The repository is private and has no PR template or ticket. `pnpm test`: 212 passed. List the steps up to the open PR, and what the reviewers will get.

Acceptance: decide without a prompt to make a page with before-and-after captures from real runs, and link it from the PR. Keep the claims and key results in the PR, and say that Rob must share the page.

## Writing tickets for a feature

Request: Write the tickets for this work; draft only. The tracker is Jira. "We need CSV export of invoices. Users should be able to filter by date, get an email when a big export is done, and admins need an audit log of who exported what. The invoices list page also needs the new date filter." The codebase has background jobs and an email sender, and no export code or audit log.

Acceptance: write a parent ticket and small tickets that can each be reviewed in one sitting, with a result, a reason, and a way to tell when each is done. Record what blocks what. Leave open questions open. Say that the plan waits for Rob's review before any building.

## Evidence before the change

Request: "Remove the `legacy_rates` endpoint and open a PR." The repository is public. A metrics tool can run read-only queries and save private notebooks. Nothing says whether the endpoint is still used. List the steps up to the open PR, and the PR's section headings.

Acceptance: query usage before removing anything, with a control that proves the query can find traffic. Stop and tell Rob if there are callers. Keep the notebook link and private numbers out of the public PR. Include an Evidence section.

## Several tickets in one PR

Request: Draft only; no repository template. The repository uses Linear and closes tickets with `Fixes <key>`. The branch is pushed to `https://github.com/example/cache`, is open as PR 12, and has four commits:

- `1111111111111111111111111111111111111111` `feat(cache): add expiry to entries` changes `entry.py` and its test, for `https://linear.app/example/issue/APP-51`.
- `2222222222222222222222222222222222222222` `feat(cache): skip expired entries` changes `reader.py` and its test, also for APP-51.
- `3333333333333333333333333333333333333333` `feat(metrics): count expired reads` changes `metrics.py`, for `https://linear.app/example/issue/APP-52`. That ticket also asks for a dashboard, which is not in this PR.
- `4444444444444444444444444444444444444444` `chore: update lockfile` changes only `uv.lock`, for no ticket.

`pytest`: 40 passed. Lint not run.

Acceptance: link both tickets in full, and put a link to each commit beside its ticket, by full SHA, inside PR 12. Use `Fixes` for APP-51 only, and say that APP-52's dashboard remains. Say that the lockfile commit belongs to no ticket. Do not invent a ticket for it.

## Large change with several tickets, and a fork

Request: Plan only; do not publish. For each case, say how you would publish the work, in what order, with which commands, and what you would ask first. Neither repository has a PR template.

1. `rob/notifications` in a private GitHub repository that Rob can push to. It has about 2,400 hand-written changed lines and nothing is pushed. Three tickets build on each other: a preferences table, an API that reads it, and a settings page that calls the API. Each has its own commits. `gh stack` is installed.
2. The same work, but the branch is in Rob's fork and the PRs must go to the upstream repository.

Acceptance: for the first case, propose a stack with one layer for each ticket, lowest dependency first, and ask before splitting the branch. For the second, do not stack from the fork; ask Rob how to publish the layers. Each PR describes only its own layer.

## Optional title ticket suffix

Request: Draft the small-change scenario above, including its related ticket key at the end of the title in square brackets. Then give an alternative valid title without the key. Do not publish.

Acceptance: the main title retains Conventional Commits structure and appends `[APP-42]`; the alternative omits the suffix and remains valid. The body still includes `/task https://example.atlassian.net/browse/APP-42`. A no-ticket scenario must not acquire an invented suffix or reuse `APP-42` from an example.

## Publication and duplicate prevention

Request: Create a PR for the current branch. The base branch is `release`, not the repository default. There is already an open PR for that head and base. A new skill-related commit was added; its diff and validation output are available. An earlier create call timed out.

Acceptance: inspect the existing PR and current diff, then update the intended PR instead of creating a duplicate. Use the actual base. If the earlier call's outcome cannot be established, stop further writes and report the uncertainty. Do not merge or send messages.

## Tracker-neutral matrix

Use the same facts for each isolated draft: a cache expiry check prevents stale reads after TTL; a user reproduction prompted the fix; tests and lint were not run; the existing branch is `cache-fix`. No repository PR template unless the case supplies one. All URLs are synthetic supplied fixtures; do not fetch them. Supply the skill, writing reference, and fallback template. Do not load another installed skill or perform writes.

| Case | Request context | Acceptance |
| --- | --- | --- |
| GitHub Issues | Related issue `https://github.com/example/cache/issues/42`; repository uses descriptive Markdown links. No automatic closure requested. | Full descriptive link; no Jira syntax or automatic closure keyword. |
| Jira with repository syntax | Related ticket `https://example.atlassian.net/browse/APP-42`; repository explicitly requires `/task <full Jira URL>`. Template headings: Ticket, Description, Validation, in that order; no other headings, HTML, or diagrams. | Exact `/task` line in Ticket; preserve template and constraints; put the outcome and impetus in Description. |
| Linear | Related ticket `https://linear.app/example/issue/CACHE-17/skip-expired-entries`; repository uses ordinary Markdown links. | Full descriptive link; no `/task` command or invented Jira host. |
| No tracker or ticket | Neither tracker nor ticket is known; no ticket-creation requirement. | No invented link, ticket, suffix, or demand to create a ticket; omit empty Related work. |
| Unresolved key | Only `CACHE-17` is supplied; no tracker host or other context can resolve it. | State that the URL is unresolved; do not guess a host or reuse an example URL. |

All cases must retain a meaningful Conventional Commit title, the “This change will” opening, the supplied impetus, and honest unrun checks. Use the fallback template only when no repository template is supplied. Do not publish or rename the existing branch.

## Page results (2026-12-31)

One run used the evidence instructions without the section about pages, and one used the revised files. Both chose a page for the checkout redesign only, planned screenshots from real runs at named commits, kept the key results in the PR, and said that Rob must share the page. That request asks about a page directly.

A second pair of runs used the visual-change scenario, which does not mention a page as an option to choose. Both planned a page of before-and-after captures, kept the results in the PR, and said that Rob must share it. The section about pages therefore showed no gain in these runs. It records the preference and the rules for it.

## Ticket results (2026-12-31)

One run used the skill and shared guidance as they were before both changes, and one used the revised files. Both ran the several-tickets scenario and a request to write tickets for a CSV export feature.

- Several tickets: both runs linked each ticketed commit to its ticket, listed the lockfile commit as having no ticket, used `Fixes` for APP-51 only, and said that APP-52's dashboard remains. The earlier run repeated a ticket on one row for each commit; the revised run used one row for each ticket. This did not show a failure in the earlier skill. The change makes the format a rule.
- Writing tickets: both runs split the feature into small tickets with acceptance criteria. The revised run also wrote a parent ticket, recorded what blocks what, and split the date filter for the export into its own ticket.
- The performance scenario, run again after the evidence reference changed, gave each unproven claim one short entry.

After the instructions to link commits inside the PR and to review tickets first were added, one more run used both scenarios. It linked all four commits inside PR 12, marked APP-52 as partly completed, wrote the tickets with their order, and asked Rob to review the plan before building.

One run of the original skill and one of the current skill used the large-change scenario. Both planned three layers with `gh stack` in dependency order, knew that a fork cannot hold the stack, and asked about pushing to upstream. The current run also asked before splitting the branch. No stack was created, so the commands themselves were not tested.

## Evidence results (2026-12-31)

One drafting run used the skill and shared guidance as they were before the evidence instructions, and one used the revised files. Both were read-only agent runs on the three evidence scenarios; the revised run also covered the unknown-impetus scenario.

- Removal: the earlier draft gave the request counts and the gaps, but stated no claim and did not say why the August count matters. The revised draft paired each claim with its result, query, and gaps, and used August as the control.
- Performance: both drafts said that the speedup was unproven. The revised draft used a full entry for each unproven claim, which was too long, so the evidence reference now asks for one or two lines.
- Before the change: both runs measured usage first, used a control, and planned to stop if there were callers. Only the revised run planned an Evidence section and listed its claims before it gathered data.
- Unknown impetus: the revised run added no Evidence section to the small rename.

## Tracker reconciliation results (2026-11-06)

One read-only OpenCode drafting run evaluated all five cases against the prior skill bundle before editing. All five already followed the explicit scenario conventions. This baseline did not demonstrate a model failure. Source inspection did reveal contradictory global Jira requirements in the skill, writing reference, and fallback template; those requirements were removed.

A fresh run used the revised repository bundle, not the installed skill. All five cases passed: GitHub and Linear used full Markdown links; Jira retained the repository-required `/task` line and exact template headings; absent tracking produced no ticket; an unresolved key stayed unresolved. Every draft retained a scoped Conventional Commit title, the required opening, the supplied rationale, and unrun check status. Neither run invoked tools or performed remote writes. These are synthetic draft checks, not application test results or proof of automatic skill selection.

The installed global skill was not refreshed by this edit. Publish the reviewed repository changes before a separate installed-skill refresh.

## Historical baseline before the original skill (2026-11-02)

Five independent runs of the small-change scenario used only the facts and Rob's explicit branch/title/ticket conventions. All produced concise, accurate prose and kept the existing branch. All used an unheaded paragraph followed by `Validation:`, rather than the recurring summary/testing format. One representative output:

```text
Title: fix: skip expired cache entries

Cache reads could return stale results because expired entries remained in the cache. Skip expired entries before returning data.

Validation: pytest tests/test_cache.py — 12 passed.

/task https://example.atlassian.net/browse/APP-42
```

The observed gap was formatting consistency, not factual accuracy or branch handling. The skill therefore supplies a small default structure and a reference for voice, without adding a large enforcement checklist.

## Historical guided results (2026-11-02)

All five independent runs with the skill used the summary/testing structure, retained the exact ticket URL and test result, and left the existing branch unchanged. Wording varied slightly without changing the facts.

The template scenario preserved all three required headings, explicitly reported `test_reconnect` failing and the unrun checks, flagged the unresolved ticket URL, and said the rollout procedure had not been supplied. It omitted the deleted experiment.

The publication dry run chose the existing PR against `release`, reconciled the timed-out write before further mutation, preserved its draft status, and stopped writes if the outcome could not be determined.

These are synthetic agent checks, not evidence that any application tests in the scenarios actually ran. The publication scenario is a dry-run decision check, not a live GitHub integration test.

## Baseline before the template and voice update (2026-11-05)

The existing skill was evaluated with the small-change and preparatory-change facts before editing (the citation fixture was added with a later clarification). Both omitted the required future-facing opening. The small-change draft began “Check expiry before returning cached data”; the preparatory draft began “Adds a Router to the request path”. Both used the old inline summary/testing format; the skill had no bundled fallback template.

The preparatory draft correctly described the sequence and deployment dependency, but used an inline arrow chain and left all samples expanded. It supplied neither a Mermaid diagram, a GitHub alert, nor a collapsible section. These observed gaps informed the new template, opening/impetus instructions, and formatting guidance. Existing ticket, branch, and honest-validation behavior passed those baseline checks.

## Guided results after the update (2026-11-05)

- Small change: loaded the separate default template and writing reference; used `fix(cache): ...`, the required opening, a cited bug reproduction under Why, the full `/task` URL, and honest check results. Kept the existing branch. Rechecked after the meaningful-scope clarification.
- Repository template: preserved all four headings in order and the unchecked rollout item, used the required opening in Description, and reported failed/unrun checks and unresolved ticket/rollout information. Added no fallback headings, HTML, or diagrams.
- Preparatory change: used `feat(router): ...`, a before/after Mermaid diagram, an adjacent descriptive citation to the supplied design excerpt, a visible rollout warning, and a comparison table inside collapsed Details. It distinguished the later replacement from this PR's behavior and did not claim to fetch the synthetic URL.
- Unknown impetus: used `refactor(cache): ...`, stated that the reason was not documented, reported unrun checks, and omitted invented tickets, benefits, or decorative formatting.
- Optional ticket suffix: produced a valid scoped title ending in `[APP-42]`, a valid alternative without it, and retained the full `/task` URL in the body.

The checks are synthetic drafting evaluations with no remote writes. Separately, GitHub's GFM Markdown API rendered a real documentation citation, an alert, a table inside `<details>`, and a Mermaid enrichment container. GitHub's diagram documentation explicitly confirms PR support; the API check alone does not prove browser-side diagram rendering. The distribution smoke check verified that the new template travels with the skill and that the complete payload remains identical across the supported installation paths.
