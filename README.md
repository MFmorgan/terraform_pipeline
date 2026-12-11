# Data platform
This project is an end-to-end implementation of a production-grade Terraform pipeline, a CI/CD pipeline on top of it, and, if I have time, a data pipeline on top of everything.

### Architecture

```
                         ┌──────────────── GitHub ────────────────┐
  Developer ── PR ─────▶ │ Branch protection · required reviews   │
                         │ CODEOWNERS on infra/                   │
                         └──────────────┬─────────────────────────┘
                                        ▼
                         ┌──────── GitHub Actions ────────────────┐
                         │ CI: lint · unit tests · SAST · tf plan │ ── fail ──▶ stop, nothing deployed
                         │ Build image once → scan → sign → push  │
                         └──────────────┬─────────────────────────┘
                                        ▼
                         Container registry (images tagged by SHA, never overwritten)
                         app:<new> · app:<last-good> · app:<older>   ◀── manual rollback:
                                        │                                redeploy any earlier SHA
          ┌─────────────────────────────┼─────────────────────────────────┐
          ▼                             ▼                                 ▼
   ┌─────────────┐   gates pass  ┌─────────────┐  approval + gates ┌─────────────┐
   │     DEV     │ ────────────▶ │   STAGING   │ ────────────────▶ │    PROD     │
   │ 1× VPS      │  smoke tests  │ prod layout │  integration +    │ LB → 2× VPS │
   │ blue/green  │               │ blue/green  │  load tests       │ blue/green  │
   └──────┬──────┘               └──────┬──────┘                   └──────┬──────┘
          │ unhealthy → auto-rollback   │ unhealthy → auto-rollback       │ unhealthy → auto-rollback
          │ to last-good, stop          │ to last-good, stop              │ to last-good, alert
          └─────────────────────────────┴─ metrics · logs · alerts ───────┘
                                        ▼
                      Observability (Prometheus · Grafana · Loki · alerting)
```

### Deploy and rollback (in every environment)

```
  new image app:<sha>
           │
           ▼
  ┌──────────────────┐
  │ Deploy to idle   │
  │ slot (green)     │
  └────────┬─────────┘
           ▼
  ┌──────────────────┐   fail    ┌───────────────────────────────┐
  │ Health/readiness │ ────────▶ │ ROLLBACK: tear down green     │
  │ checks on green  │           │ Traffic never left blue       │
  └────────┬─────────┘           │ Fail pipeline · alert         │
           │ pass                └───────────────────────────────┘
           ▼
  ┌──────────────────┐
  │ Proxy switches   │
  │ traffic → green  │
  │ blue kept warm   │
  └────────┬─────────┘
           ▼
  ┌──────────────────┐  errors   ┌───────────────────────────────┐
  │ Watch error rate │ ────────▶ │ ROLLBACK: switch back to blue │
  │ + latency N min  │   rise    │ In seconds, no redeploy       │
  └────────┬─────────┘           │ Fail pipeline · alert         │
           │ healthy             └───────────────────────────────┘
           ▼
  ┌──────────────────┐
  │ Mark SHA as      │
  │ last-good ·      │
  │ retire blue      │
  └────────┬─────────┘
           ▼
  Promote to next environment
```

