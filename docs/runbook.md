# 📖 Operational Runbook — Disaster Recovery & Maintenance

Procedures for operating, troubleshooting, and restoring the local AI infrastructure stack.

---

## 1. Routine Health & Inspection

### Service Latency Probing
```bash
./scripts/healthcheck.sh
```

### Inspect Container Logs
```bash
# View real-time Ollama inference logs
docker compose logs -f ollama

# View Qdrant search queries and indexing activity
docker compose logs -f qdrant
```

---

## 2. Disaster Recovery: Qdrant Snapshot Restore

If a collection becomes corrupted or requires rolling back to a known-good state:

### Step 1: List Available Snapshots
```bash
curl http://localhost:6333/collections/{collection_name}/snapshots
```

### Step 2: Restore from Local Snapshot File
```bash
curl -X POST "http://localhost:6333/collections/{collection_name}/snapshots/recover" \
    -H 'Content-Type: application/json' \
    -d '{
        "location": "http://localhost:6333/collections/{collection_name}/snapshots/{snapshot_name}"
    }'
```

---

## 3. Database Maintenance: PostgreSQL / Langfuse

### Manual Database Dump
```bash
docker compose exec -T postgres pg_dump -U postgres langfuse > ./backups/manual_dump.sql
```

### Database Restore
```bash
docker compose exec -T postgres dropdb -U postgres langfuse
docker compose exec -T postgres createdb -U postgres langfuse
docker compose exec -T postgres psql -U postgres langfuse < ./backups/manual_dump.sql
```

---

## 4. Rolling Updates & Zero Downtime Restarts

When updating container images:

```bash
# 1. Pull latest images
docker compose pull

# 2. Recreate stateful services gracefully
docker compose up -d --no-deps --remove-orphans qdrant
docker compose up -d --no-deps --remove-orphans ollama
docker compose up -d --no-deps --remove-orphans langfuse-server

# 3. Reload Nginx without dropping client connections
docker compose exec nginx nginx -s reload
```
