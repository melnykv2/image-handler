# Runbook: Lambda throttles

**Symptom:** the alarm `<function>-throttles` fires: calls were rejected because the reserved concurrency was used up. Users get `429`/`5xx`, or uploads are delayed.

**Diagnosis:**
1. On the dashboard, compare `ConcurrentExecutions` with the limit (`aws lambda get-function-concurrency --function-name <function>`).
2. Saved query `…/top-paths`: is it real traffic, or one client generating variants?

**Resolution:**
- **Real growth:** raise `*_reserved_concurrency` (and the API throttling) in `env.hcl`.
- **Abuse:** lower that client's usage plan. Prod already requires signed URLs.
- **Slower code after a release:** roll back.
