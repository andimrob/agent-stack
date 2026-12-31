# Evidence for a pull request

The goal is a description that lets a reviewer confirm the change, not one that asks for trust.

## Find the claims

Ask what would have to be true for this change to be correct and safe to merge. Each answer is a claim. Write it so that evidence could prove it wrong: "no production caller has used this client since September 12", not "this is safe to remove".

Leave out claims that the diff already makes obvious. One or two that matter are worth more than a long list.

## Choose the evidence

| Change | Claims to prove | Useful evidence |
| --- | --- | --- |
| Remove code, an endpoint, or a job | Nothing uses it; its replacement, if it has one, does the work | Production request counts by caller, a code search across repositories, a comparison with the replacement |
| Fix a bug | The bug was real; the change fixes it | A test or reproduction that fails before and passes after |
| Improve performance | It is faster under realistic load | The same measurement before and after, a query plan |
| Migrate or backfill data | No rows are lost or changed by mistake | Row counts, a comparison of samples, a dry run |
| Refactor | Behavior is unchanged | Existing tests that cover the moved code, matching output before and after |
| Change configuration or infrastructure | Only the intended resources change; it can be undone | A plan or dry-run output, a tested rollback |

Prefer production data to reasoning about code, and prefer reasoning about code to an assumption.

## Test the evidence

- **Could it have shown the opposite?** A count of zero may mean no traffic, or a broken query. Run the same query over a period or caller with known traffic and give that result too.
- **Is the scope wide enough?** Cover a full cycle of weekly or monthly jobs. Name the environments, repositories, and dates that you did not check.
- **Did you see it yourself?** Report only results you read. Attribute what somebody else told you.

If the evidence contradicts the claim, stop and report it. Do not narrow the claim until it fits.

## Show it in the PR

For each claim, give the result in the text, the query or command that produced it, the period or scope, and what it does not cover. Link the source when it has a stable address. For a local command or test, give the command and the relevant output instead. The reviewer should understand the result without opening anything, and be able to repeat it.

When the data lives in a monitoring or analytics tool, save the queries in a notebook or dashboard that the reviewer can open, and link it. Fix the time range, because a link to "the last 7 days" shows different data later. Save one only where you already have permission to; otherwise put the query in the PR.

Use the template's Evidence section. In a repository template, put the same entries in the existing field that fits best, such as validation, testing, or description, and add no heading that it does not allow. Put long output in collapsed details, and keep the claim and key result visible.

Before publishing to a public repository, leave out private data, internal links, customer names, and secrets. Summarize the result and say that the source is private.

## Make a page when the PR is not enough

A page, such as a Claude artifact, can explain or prove a change better than PR text. Use one when it saves the reviewer real effort:

- a walkthrough of a change that spans many files, in the order that makes sense to read
- before-and-after screenshots or recordings of a visible change
- charts or tables of measurements, or a comparison of old and new output
- a small demo that lets the reviewer try the behavior

Skip it for a change that the diff and a few sentences explain. If the harness cannot publish pages, use the PR's own tables, diagrams, and images.

Making the page is also a check on the work. Run the change and capture what it really does. Do not mock up a result or draw what you expect to see. If the page shows something that the PR does not claim, or the reverse, find out why before you publish either.

- Put the claims and key results in the PR too. A reviewer must be able to decide without opening the page.
- Name the commit that the page describes, and link its claims to code at that commit. Update the page when the change moves on.
- Mark which parts are measured and which are explanation.
- A new page is usually private to its author. Do not widen access yourself. Tell Rob that the reviewers need it, and say in the PR who can open it.
- A page linked from a public PR follows the same privacy rules as the PR.

Link it under the claim it supports, or in the summary when it explains the whole change.

## When there is no evidence

In one or two lines, say that the claim is unproven, why, and which check would settle it. Do not fill out the full entry for a claim with no evidence. If that check should happen before merging, say so in a visible alert. An honest gap is useful to a reviewer; a confident guess is not.

## Synthetic example

```markdown
**Claim:** No production caller has used `ExportClient` since its job was turned off on March 3.

- **Evidence:** 0 requests from March 4 to April 4, in [the export client notebook](https://example.test/notebook/export-client). The same query finds 12,480 requests in February, all from `ExportJob`, so the metric does record this traffic.
- **How to check:** `sum:export_client.requests{env:production} by {caller}`
- **Not covered:** staging, and callers that run less than once a month.
```
