# Runbook: Lambda slow

**Symptom:** the alarm `<function>-duration-p95` fires: p95 is above 80 % of the timeout. Soon after come `504`s and retries.

**Diagnosis:**
1. Saved query `…/slowest-invocations`: are large originals or heavy transformations the cause?
2. `…/cold-starts`, and X-Ray: is the time spent in the code, or in S3 / Secrets Manager?

**Resolution:**
- **New release:** roll back.
- **Memory too low:** re-measure with Power Tuning ([ADR 0005](../adr/0005-lambda-architecture-and-memory.md)), then change `memory_size`.
- **AWS dependency slow:** check the AWS Health Dashboard.
