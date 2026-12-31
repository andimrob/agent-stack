---
name: create-pr
description: Use when Rob asks to prepare, draft, create, or update a GitHub pull request or its title and description. Does not apply to reviewing someone else's PR or merging a PR.
---

# Create PR

Write for a reviewer who has not read the conversation. Read [writing-style.md](references/writing-style.md) when drafting; it separates observed voice from explicit conventions.

## Establish the actual change

Read applicable repository instructions and PR templates. Inspect the working tree, branch, remotes, intended base, commits, and full diff against that base. Check for an existing PR for the head/base before creating one. Use the intended base for stacked or release work; do not assume the default branch.

Describe the final change: the concrete problem, resulting behavior, and any tradeoff the reviewer needs to assess. Use current validation output. Report failures, skipped checks, and checks not run accurately. Run relevant checks when authorized and feasible; never turn a proposed test into a completed test.

## Prove the claims

A reviewer should be able to check that the change is correct and safe without trusting the author. Before drafting, list the claims the change depends on: what it does, and why it is safe to merge. Then gather evidence for each one, following [evidence.md](references/evidence.md). Put each claim beside its evidence in the body, and say what remains unproven. When a walkthrough, demo, or visual comparison would help more than text, make a page such as a Claude artifact and link it.

Scale this to the risk. For a small change, the test results can be the whole proof, with no separate section. Removals, migrations, performance work, and changes to production behavior need evidence beyond the test suite. If the evidence contradicts a claim, stop and tell Rob before publishing.

## Write the title and body

Every PR title uses Conventional Commits: `type(scope): summary`, for example `feat(router): add legacy queue routing` or `fix(cache): skip expired entries`. Use a standard type such as `feat`, `fix`, or `docs`; prefer a meaningful scope naming the affected domain or component, following repository conventions. Omit the scope only when no useful one is evident. A PR title may optionally end with a related ticket key in square brackets, such as `fix(cache): skip expired entries [APP-42]`. Use only an evidenced related key; the suffix is optional and supplements the body's full related-ticket or issue link. Commit messages use Conventional Commits too. Keep the body's outcome and rationale consistent with the title; commit syntax belongs in the title, not before every body paragraph. New branches use `rob/<descriptive-change-slug>` without routine random suffixes or a separate agent prefix. Only when the exact name belongs to different work, add a meaningful qualifier or small collision suffix. Keep existing branch names.

Always use the target repository's applicable PR template when one exists. Preserve its section order, headings, required fields, checklists, and constraints. Inspect template locations and repository instructions before deciding there is none. If several templates exist, choose the one applicable to this change using those instructions; resolve any material ambiguity before publication.

When the repository has no PR template, read and fill [the bundled default PR template](assets/default-pr-template.md). Keep its Summary of changes, Why, and Testing Done sections; add its Evidence section when the change needs proof beyond tests; include its conditional sections when relevant. Replace all drafting instructions and placeholders before publication. Do not apply this fallback's headings to an existing repository template.

Start the substantive description with **“This change will…”**, completing the sentence with what applying or merging the change will do. Then explain **why**: the evidenced bug or request that prompted it, the preparation it enables, or its place in a larger sequence. Ground that impetus in the request, issue, design, or inspected code; do not invent motivation or claim a future step is delivered here. If the impetus is unknown, say so. In a repository template, put these paragraphs in its description field and use its existing rationale field if present; preserve any required material that precedes the description.

Follow the repository's documented tracker and PR link format. Include full links to related tickets or issues when available; they are normally expected for tracked work. GitHub Issues, Jira, Asana, and Linear are all possible. Use `/task <full Jira ticket URL>` only when repository instructions require it; otherwise use the repository's format or descriptive Markdown links. Place links in the template's related-work or ticket field when it has one.

When the PR covers more than one ticket, show which commits complete each one: link the ticket, say in a few words what it delivers, and link each commit beside it, with the commit's subject as the link text. The reviewer should be able to open the ticket, read what it asks for, then open the commits that do it. Link to the commit inside the PR (`https://github.com/<org>/<repo>/pull/<number>/commits/<full SHA>`), where the reviewer can comment; add these links as soon as the PR has a number. Read the commits to build the list; do not infer it from their titles. Name any commit that belongs to no ticket, and any ticket that this PR only partly completes. Split a commit that mixes tickets before you publish the branch. If the branch is already shared, do not rewrite it; say which commit mixes which tickets. Push before linking commits, and update the list after any rebase or amend, because the SHAs change. Keep the tracker's closing word, such as `Fixes`, beside each ticket that the merge completes.

Omit ticket lines when there is no related ticket. Do not invent a ticket or require ticket creation for every PR. If only a ticket key is known, resolve its full URL from supplied or connected context; flag it as unresolved if that fails. Do not guess the tracker host, reuse an example URL, or leave an empty ticket command. Do not infer automatic issue closure from a related link.

Use GitHub-flavored Markdown generously to give the description structure and make it glanceable and comprehensible: tables for comparisons, notes/alerts for consequential notices, Mermaid diagrams for flows, citations supporting claims, collapsible details for supplemental material, and the usual headings, lists, emphasis, and code formatting. Follow [the formatting and citation guidance](references/writing-style.md#github-markdown). Use real, traceable sources and syntax supported in PR bodies. Keep the outcome, impetus, claims and their key results, test results, and material risks visible when details are collapsed. Honor the repository template's structure and formatting restrictions.

Scale detail to the change. Small changes can use short sections; complex changes may need bullets, comparisons, and diagrams. If scope changed, rewrite the title and description around the final diff. Preserve required repository fields and separately managed bot sections when updating an existing PR.

## Create or update

A request to draft ends with the title and body. A request to create or update authorizes that action within the specified repository and branch; complete preparation before asking about any genuinely unresolved target. This skill does not authorize merging, unrelated edits, or messages to other people.

When the change is too large to review in one sitting, or its tickets can be reviewed separately, propose a stack of small PRs instead of one. On GitHub, use [stacked pull requests](https://docs.github.com/en/pull-requests/get-started/about-stacked-prs): `gh stack init`, `gh stack add`, and `gh stack submit` create the branches and PRs in order. If the extension is not installed, base each PR on the branch below it and link the PRs to each other. Both ways need every branch in the same repository. For a PR from a fork, ask Rob how to publish the layers. Each PR describes only its own layer. Do not split a branch that Rob asked you to publish as one PR without asking.

Use a structured GitHub tool when available. With `gh`, write the exact body to a temporary UTF-8 file and pass `--body-file` to preserve Markdown and avoid shell interpolation. Verify repository, head, base, title, body, and draft status before writing. Honor a requested draft status; for an unspecified new PR, create a draft and say so.

After writing, read the PR back and report its URL. If a write times out, check whether it succeeded before retrying; if the outcome stays unknown, report that and stop further writes.
