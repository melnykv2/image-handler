# ADR 0005: arm64 and 1024 MB for the image handler, chosen by measurement

- Status: accepted
- Date: 2026-12-10

## Context

The assignment asks for:
- a deliberate choice of runtime and architecture, with `sharp` compiled for that platform,
- memory and timeout chosen by measurement.

Lambda's CPU share grows with memory. More memory can make a function both faster and cheaper, up to a point.

## Decision

- **Runtime Node.js 24:** the upstream image handler's runtime at v8.1.3.
- **Architecture `arm64` (Graviton):**
  - about 20 % cheaper per GB-second than `x86_64`,
  - `sharp` publishes prebuilt `linux-arm64` binaries, so no native compilation is needed.

  `build.sh` installs sharp with `--os=linux --cpu=arm64 --libc=glibc` into the bundle, so the zip built on any machine works on Lambda.
- **Memory 1024 MB,** measured with **AWS Lambda Power Tuning** (v4.4.0):
  - 20 calls per memory size,
  - one realistic request: a 1200×800 JPEG resized to 600×400 WebP,
  - strategy `balanced`.

| Memory | Avg. time | Cost per 1 M calls (compute only) |
|---|---|---|
| 256 MB | 530 ms | $1.81 |
| 512 MB | 301 ms | $2.05 |
| **1024 MB** | **147 ms** | **$2.01** |
| 1536 MB | 124 ms | $2.55 |
| 2048 MB | 101 ms | $2.77 |
| 3008 MB | 113 ms | $4.55 |

Interactive chart: [lambda-power-tuning.show](https://lambda-power-tuning.show/#AAEAAgAEAAYACMAL;v2QERM1ElkMzUxNDCpf3QkveyUIwNuJC;ElHyNcJbCTakEwc2qyArNtQvOjYk0Zg2)

- **Timeout 29 s:** the maximum integration timeout of API Gateway REST. A longer Lambda timeout would be useless because the API would already have answered `504`. Normal requests take about 150 ms. The p95-duration alarm fires at 80 % of the timeout.

## Consequences

- **From 256 to 1024 MB,** each doubling of memory roughly halves the duration, so the cost per call stays almost the same. **1024 MB is 3.6× faster than 256 MB for 11 % more cost.**
- **Above 1024 MB,** the cost rises faster than the duration falls. At 3008 MB, it's even slower, because the work can't use the extra CPU.
- **Limits of the measurement:**
  - warm invocations only, one image size, 20 calls per size;
  - measured on a temporary **copy** of the function with plain-text logs. Power Tuning v4.4.0 fails to parse JSON-formatted Lambda logs (`Invalid JSON log does not contain initDurationMs`), so a copy with the same code, architecture and role was measured instead.

  The tool lives in `terragrunt/tools/power-tuning` and is applied only for a measurement, then destroyed. Rerun it after significant upstream updates.
- **The other functions** (upload API 128 MB, processor 256 MB) are light, I/O-bound and run rarely. Their memory was set to a small default and isn't worth tuning.
