# Report format

Write detailed findings first and the summary table last, so the summary sits
right above where the reader looks next. Number every finding across all tiers.

- 🔴 **Must fix** (heading): accepted at must-fix severity.
- 🟡 **Recommendation** (heading): accepted at recommendation severity.
- 🕰️ **Pre-existing** (Part B): accepted with a pre-existing origin.
- 🧭 Origin: introduced or worsened, with the merge-base proof.
- 📄 File location, `path/to/file.rb:42`, RIGHT-side line numbers.
- 🔧 Fix.
- 🗳️ Council vote.

## Order

All 🔴 findings come before all 🟡 findings. Within a tier, rank by impact:

1. Broken build, data loss, or data corruption.
2. Wrong behaviour for users or callers.
3. Security exposure.
4. Broken downstream consumers: callers, services, events, dashboards.
5. Everything else.

## Part A: findings

Start with a one-sentence overview that says how many findings this PR caused and how
many are pre-existing. Then give each accepted finding this PR introduced or worsened:

````
📋 **Overview**: [what the PR does and the council's verdict: N caused by this PR, M pre-existing]

---

### 🔴 1. Refund total ignores partial refunds

📄 `app/services/refund_calculator.rb:31-34`

```ruby
def refundable_amount
  order.total - order.refunds.first&.amount.to_i
end
```

Only the first refund is subtracted, so an order with two partial refunds can be
refunded past its total. `RefundsController#create` (app/controllers/refunds_controller.rb:18)
trusts this value as the upper bound.

🧭 **Origin**: introduced. The merge base summed every refund
(app/services/refund_calculator.rb:28).

🔧 **Fix**:
```ruby
def refundable_amount
  order.total - order.refunds.sum(:amount)
end
```

🗳️ **Council**: 8/8 agree · raised by Correctness, Testing · amended by Performance
````

Write the explanation as plain prose under the code: what is wrong and who pays for
it. Show the fix as code when it is five lines or fewer, and as prose otherwise.

When the members split on origin, add the vote: "worsened (6 introduced, 2 worsened)".

## Part B: pre-existing (chat only)

List each accepted pre-existing finding in one or two lines, serious ones first. Say
what the merge base had and what happens if nobody fixes it, so the user can decide
whether they are comfortable leaving it:

```
---

### 🕰️ Pre-existing: not caused by this PR

- **3. Refund model has no currency check** (`app/models/refund.rb:12`), minor. The
  merge base has the same code at line 12. If left: no change from today. 8/8 agree.
```

Mark a serious one with ⚠️ and suggest a separate ticket for it. When there are none,
write "The council found no pre-existing problems worth your attention."

## Part C: not agreed (chat only)

After the pre-existing findings, list each finding the council did not accept:

```
---

### ⚖️ Not agreed

- **Missing index on `refunds.order_id`** (`db/migrate/20261028_add_refunds.rb:5`):
  6 agree, 2 object. Architecture: "the index exists in the previous migration,
  db/migrate/20260901_create_refunds.rb:9." Performance: "agree with Architecture;
  the index is already there."
```

Give the vote split and each objector's reason in its own words. When every finding
was accepted, leave this part out.

## Part D: summary table (last)

```
---

## 📊 Summary

| #  | Sev | Origin       | File                     | Finding                              | Raised by            |
|----|-----|--------------|--------------------------|--------------------------------------|----------------------|
| 1  | 🔴 | introduced   | refund_calculator.rb:31  | Refund total ignores partial refunds | Correctness, Testing |
| 2  | 🟡 | worsened     | refunds_controller.rb:18 | Refund failure is not reported       | Observability        |
| 3  | 🕰️ | pre-existing | refund.rb:12             | Refund model has no currency check   | Correctness          |

Council: 8 members · 3 rounds · 5 proposed · 3 accepted (2 from this PR, 1 pre-existing) · 1 not agreed
```

The table holds accepted findings only. Under the table, give the counts line, then
the offer to post from Step 5 of the skill.

## When nothing is accepted

Write the overview, then: "The council found no issues it agreed on." Add the
⚖️ Not agreed part if it has entries, and the counts line. The council does not
invent findings to fill the report.

When every accepted finding is pre-existing, write: "This PR introduces no problems the
council agreed on." Then give Parts B to D.
