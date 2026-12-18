# 🏠 Local AI Stack

> **Self-Hosted AI Infrastructure:** Local LLM inference, vector retrieval (Qdrant), observability (Langfuse), edge routing (Nginx), and automated capacity planning. Zero third-party API dependencies.

Practical, runnable synthetic demos: [Practical uses](https://github.com/Viiotti#-practical-uses-run-locally).

[![Docker Compose](https://img.shields.io/badge/Docker%20Compose-v2.20+-2496ED?style=flat-square&logo=docker&logoColor=white)]()
[![Qdrant](https://img.shields.io/badge/Qdrant-v1.12-DC244C?style=flat-square&logo=qdrant&logoColor=white)]()
[![Ollama](https://img.shields.io/badge/Ollama-Latest-000000?style=flat-square&logo=ollama&logoColor=white)]()
[![Langfuse](https://img.shields.io/badge/Langfuse-v2-000000?style=flat-square)]()
[![License](https://img.shields.io/badge/License-MIT-blue?style=flat-square)]()

---

## 🎯 Why This Exists

Most AI deployments start from a model prompt in a notebook and encounter reliability, egress cost, and compliance hurdles in production. 

This stack approaches AI from an **operations-first** perspective:
- **Zero Data Leakage:** All vector embeddings and LLM generations remain strictly on premise.
- **Cost Predictability:** Predictable hardware footprint with zero per-token billing.
- **Derived State Philosophy:** Vector indexes and caches are treated as rebuildable state with snapshot and restore automation.
- **Observability Built-In:** Full generation tracing, latency measurement, and Prometheus telemetry.

---

## 🏗️ Architecture Overview

```
                      ┌───────────────────────────────────────────────┐
                      │              Edge Gateway (Nginx)             │
                      │               Port 8080 / Reverse Proxy       │
                      └───────┬──────────────┬───────────────┬────────┘
                              │              │               │
                 /qdrant/     │      /ollama/│               │ / (UI)
                              ▼              ▼               ▼
                      ┌──────────────┐ ┌──────────────┐ ┌──────────────┐
                      │ Qdrant v1.12 │ │    Ollama    │ │Langfuse v2.0 │
                      │  Vector DB   │ │ Inference Engine│ (Observability)│
                      │ (Port 6333)  │ │ (Port 11434) │ │ (Port 3000)  │
                      └──────┬───────┘ └──────────────┘ └──────┬───────┘
                             │                                 │
                             ▼                                 ▼
                     Persistent Storage                PostgreSQL 16
                     (WAL / Snapshots)                 (Traces / Spans)
                             │
                             ▼
                     Prometheus TSDB (Port 9090)
```

---

## 📦 Stack Components

| Service | Role | Ports | Healthcheck |
| :--- | :--- | :--- | :--- |
| **Nginx Gateway** | Reverse proxy, rate limiting, token streaming | `8080` | `GET /healthz` |
| **Qdrant** | High-performance HNSW vector database with mmap | `6333`, `6334` | `GET /healthz` |
| **Ollama** | Local LLM inference & embeddings engine (CPU / CUDA) | `11434` | `ollama list` |
| **Langfuse** | LLM tracing, evaluation, latency, & session tracking | `3000` | `GET /api/public/health` |
| **PostgreSQL** | Relational datastore backing Langfuse metadata | `5432` | `pg_isready` |
| **Prometheus** | Metrics scraper monitoring vector QPS and system usage| `9090` | `GET /-/healthy` |

---

## ⚡ Quick Start

### 1. Bootstrap Environment
```bash
git clone https://github.com/Viiotti/local-ai-stack.git
cd local-ai-stack

# Verify Docker, memory thresholds, and generate secure keys
./scripts/setup.sh
```

### 2. Start the Stack
```bash
docker compose up -d
```

### 3. Pull Baseline Models
Pulls `nomic-embed-text` (dense embeddings) and `llama3.2:3b` (compact generation):
```bash
./scripts/pull-models.sh
```

### 4. Verify Health
```bash
./scripts/healthcheck.sh
```

Sample output:
```text
=== Local AI Stack — Health Status & Latency Check ===

Nginx Gateway        ONLINE         1 ms  (HTTP 200)
Qdrant Vector DB     ONLINE         3 ms  (HTTP 200)
Ollama LLM API       ONLINE         4 ms  (HTTP 200)
Langfuse Server      ONLINE         8 ms  (HTTP 200)
Prometheus TSDB      ONLINE         2 ms  (HTTP 200)
```

---

## 🧪 End-to-End Verification Test

Run the included Python smoke test to test the full pipeline (connection → embedding → indexing → similarity retrieval → LLM answer synthesis):

```bash
cd examples/python
pip install -r requirements.txt
python rag_smoke_test.py
```

---

## 🛠️ Operations & Maintenance

- **Automated Snapshots:** Run `./scripts/backup.sh` to trigger instant Qdrant vector snapshots and a gzipped PostgreSQL dump.
- **Disaster Recovery:** See [docs/runbook.md](docs/runbook.md) for step-by-step restore workflows.
- **Hardware Sizing:** See [docs/capacity-planning.md](docs/capacity-planning.md) for VRAM, RAM, and disk formulas.

---

## 💻 Hardware Requirements

- **Minimum (CPU Mode):** 4 vCPUs, 8 GB RAM, 20 GB SSD storage.
- **Recommended (GPU Passthrough):** 8 vCPUs, 16 GB+ RAM, NVIDIA GPU with $\ge 8\text{ GB}$ VRAM (e.g. RTX 3060/4060 or better).

To enable GPU acceleration, uncomment the `deploy.resources.reservations.devices` block in `docker-compose.yml`.

---

## 📝 License

Distributed under the [MIT License](LICENSE).
