### Staging verification YYYY-MM-DD

Fix `<sha>` (PR #<n>), staging deploy run [<run id>](<run url>). Train PR #<n> <open/merged>.

**Result: <one sentence verdict>.**

**Before the deploy (HH:MMZ)**, <hosts>:

```
<raw request + decisive headers>
```

Bug reproduced. Screenshot `<KEY>-01-...`.

**After the deploy (HH:MMZ)**:

| Check | Expected | Observed | Evidence |
|---|---|---|---|
| `GET ...` | 404 text/plain | 404 text/plain, no-store | `<KEY>-after.txt` |
| <How-to-test step 2> | ... | ... | `<KEY>-02-....png` |

**Scenarios** (Behavioral Spec / Test Strategy):

| Scenario | Result | Evidence |
|---|---|---|
| 1. ... | pass | ... |
| 5. ... | not observable in staging: <why> | ... |

**Findings:** <surprises, root-cause notes, suggested follow-ups>.

**Not tested / left:** <prod check after train, Sentry watch window, prod_verification line>.

Attached: `<KEY>-staging-verification.md`, `<KEY>-before.txt`, `<KEY>-after.txt`, screenshots 01-NN.
