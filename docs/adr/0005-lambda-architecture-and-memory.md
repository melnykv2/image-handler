# ADR 0005: arm64 and 1024 MB for the image handler

**Status:** accepted, 2026-12-10

**Decision:**
- **Node.js 24 on arm64:** about 20 % cheaper per GB-second. `build.sh` installs `sharp` for `linux-arm64`.
- **Timeout 29 s:** the API Gateway REST integration limit.
- **Memory 1024 MB:** measured with AWS Lambda Power Tuning (20 calls per size, 1200×800 JPEG → 600×400 WebP).

| Memory | Avg time | $ per 1 M calls |
|---|---|---|
| 256 MB | 530 ms | 1.81 |
| 512 MB | 301 ms | 2.05 |
| **1024 MB** | **147 ms** | **2.01** |
| 1536 MB | 124 ms | 2.55 |
| 2048 MB | 101 ms | 2.77 |
| 3008 MB | 113 ms | 4.55 |

[Chart](https://lambda-power-tuning.show/#AAEAAgAEAAYACMAL;v2QERM1ElkMzUxNDCpf3QkveyUIwNuJC;ElHyNcJbCTakEwc2qyArNtQvOjYk0Zg2)

**Consequences:**
- 1024 MB is 3.6× faster than 256 MB for 11 % more cost. Above it, cost rises faster than speed.
- The measurement ran on a copy with text logs, because Power Tuning 4.4.0 can't parse JSON logs (`terragrunt/tools/power-tuning`).
