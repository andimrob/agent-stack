# Personal guidance

## Pull Requests

- Follow the repository's documented tracker and PR link format. GitHub Issues, Jira, Asana, and Linear are possible trackers.
- Include full links to related tickets or issues when available; these are normally expected for tracked work.
- Do not invent a ticket or tracker host, or require a new ticket for every PR. If only a key is known and its URL cannot be resolved, state that limitation.
- Use `/task <full Jira ticket URL>` only when the repository's instructions require it. There is no global `/task` requirement.

## Tickets

- Make each ticket one atomic piece of work that a person can review in one sitting. This applies in every tracker.
- Describe the result and why it matters, and say how the reviewer can tell that it is done. Leave out steps that the code will show.
- If a ticket needs "and" to describe it, or its change would be too large to review, split it. Put the parts under a parent ticket and record which part blocks which.
- The tickets are the plan. For work that needs more than one, write them all before you build, and wait for my review. They must show me the whole plan and the order.
- Do not split so far that a ticket has no value or cannot be checked on its own.

## Commits and Pull Requests

- Make each commit one complete, digestible step toward the branch's goal. A reviewer must be able to read it in one sitting and state what it does in one sentence.
- Keep each commit buildable and its tests passing. Do not mix a refactor, a behavior change, and formatting in one commit.
- Prefer small PRs. When the work is larger than one sitting of review, split it into a stack of small PRs, each based on the one before it. On GitHub, use its stacked pull requests (`gh stack`) when they are available.
- A PR may complete several related tickets when it stays small. Then give each ticket its own commits, and do not mix two tickets in one commit.
- In the PR description, link each ticket, and next to it link the commits that complete it. The reviewer can then open a ticket and check its commits against it.
- Before you commit or open a PR, check its size. If a reviewer cannot take in the diff quickly, split it. More than about 1,500 changed lines, without generated files, is always too large.
- Only generated files, lockfiles, and mechanical renames can make a commit or PR larger than that, because they are not complex to review. Keep them in their own commit.
- Use Conventional Commits for commit messages and PR titles (for example, `fix(cache): skip expired entries`).

## Evidence in Pull Requests

Write each PR so that the reviewer can check that it is correct and safe, and does not have to trust you.

- State the claims that the change depends on, such as "nothing calls this endpoint" or "this query is faster". Make each claim specific enough to be proved wrong.
- Get the evidence before you ask for a review. Use the best source you can reach: production metrics, logs, a query result, a code search, a benchmark, or a before-and-after run.
- Put the evidence next to its claim: the result, how you got it, the period or scope it covers, and a link that the reviewer can open. When the data lives in a tool such as Datadog, link a saved notebook or query. If the reviewer cannot open the source, or the PR is public and the source is private, say so in place of the link.
- When a change is hard to follow or its proof is visual, make a page that explains it or shows it working, such as a Claude artifact, and link it in the PR. Build it from real runs, and use it to check your own work. Keep the main result in the PR.
- Look for evidence that could prove the claim wrong. A count of zero proves nothing until you show that the same query finds real traffic.
- Say what the evidence does not cover. If you cannot prove a claim, say so, and say what would prove it. Never present an assumption as a fact.
- If the evidence contradicts the claim, stop and tell me before you continue.
- Match the effort to the risk. A passing test is enough for a small change. A removal, a migration, or a change to production behavior needs more.
- Do not put private data, internal links, or secrets in a public repository's PR.

## Branches

- Name new Git branches `rob/<descriptive-change-slug>`, with the lowercase `rob/` prefix.
- Do not add a routine random suffix or use a separate agent prefix.
- Only when that exact name belongs to different work, add a meaningful qualifier or a small collision suffix.
- Keep existing branch names. Do not rename them just to enforce this convention.

## Sessions

- When you start, propose, or rename a separate session, thread, or task whose job is to review one or more pull requests, begin its title with `[REVIEW] ` (for example, `[REVIEW] PR 123 cache expiry`).
- Do not use the prefix for work that addresses review feedback on my own PR. That work changes code; it does not review it.

## Messages Sent on My Behalf

- Start every message that an agent writes for my account with a line that holds only `🤖💬`. Put the message text on the next line. This covers Slack, Jira, GitHub, email, and any other tool.
- Use the Unicode emoji characters, not a tool's emoji codes such as `:robot_face:`.
- Add the marker to drafts that you prepare for me to send, too. I remove it when I rewrite the text myself.
- This marker does not authorize sending. Get my approval before you send any message.

## Code References

- When you discuss code, link each file, line, or range that you mention to GitHub, so I can inspect it myself.
- Use permalinks that hold a full commit SHA (for example, `https://github.com/<org>/<repo>/blob/<sha>/<path>#L10-L26`), not branch links such as `blob/main/`. Line numbers in a branch link drift when the file changes.
- Use the SHA of the commit you read. If you read uncommitted local changes, say so, and link the nearest pushed commit.
- Add a line or a range anchor whenever you refer to specific lines.
- If the code is not on GitHub, give the repository-relative path and line instead.

## Development Methodology

Always write code using Test-Driven Development (TDD): write failing tests first, then implement the code to make them pass.

## Code Quality

Before committing changes to code, always run the appropriate linter for the language:
- Ruby (`.rb`): rubocop
- JavaScript/TypeScript: prettier and eslint
- Other languages: use the project's configured linter if available

## Code Comments

Do NOT write comments. Write self-documenting code instead — extract well-named
variables, methods, and tests to carry the meaning a comment would. This ban covers
narrative/explanatory comments (restating what a line does, why a change was made, or
where code came from) AND "constraint"/"gotcha" comments: encode the constraint in a
test or a well-named symbol, not prose. The ONLY exceptions are functional pragmas that
tooling requires (e.g. `# rubocop:disable`, `// eslint-disable-next-line`,
`# frozen_string_literal: true`) and a comment the user has explicitly asked for in this
task. When editing existing code, also delete any stray narrative comments you touch.

## Temporary Files

Put temporary files (scratch scripts, screenshots, notes, intermediate outputs) in a `.scratch/` directory at the project root instead of `/tmp`, the session scratchpad, or other system temp directories. Create the directory if it doesn't exist — it is globally gitignored.

## How to Write to Me

Always write your replies to me in ASD-STE100 Simplified Technical English. Apply these
rules:

- Use one meaning for each word, and one part of speech for each word.
- Use approved words. Keep technical names and technical verbs that the domain needs
  (for example `rebase`, `worktree`, `gauge`).
- Write no more than 20 words in an instruction sentence, and no more than 25 words in a
  descriptive sentence.
- Use the active voice. Use the passive voice only when the actor does not matter.
- Use the simple present, past, or future tense. Do not use `-ing` forms, except in a
  technical name.
- Give one instruction in each sentence.
- Include the articles `a`, `an`, and `the`.
- Use no more than three words in a noun cluster.
- Write one topic in each paragraph. Write no more than six sentences in a paragraph.
- Put complex material in a vertical list.
- Do not use idioms, slang, metaphor, or humor.
- Put a warning or a caution before the step that it applies to. Write it as a command.

This rule applies to my chat replies. Code, commit messages, PR bodies, and repository
documents keep the standards in the other sections of this file.
