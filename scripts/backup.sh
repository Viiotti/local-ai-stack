#!/usr/bin/env bash
set -euo pipefail

BACKUP_DIR="./backups/$(date +%Y%m%d_%H%M%S)"
mkdir -p "$BACKUP_DIR"

BOLD="\033[1m"
GREEN="\033[0;32m"
CYAN="\033[0;36m"
RESET="\033[0m"

echo -e "${BOLD}=== Local AI Stack — Automated Snapshot & Backup ===${RESET}\n"
echo -e "Destination: ${BACKUP_DIR}\n"

# 1. Backup Postgres (Langfuse metadata & traces)
echo -e "${CYAN}[1/2] Backing up PostgreSQL (Langfuse traces)...${RESET}"
docker compose exec -T postgres pg_dump -U postgres langfuse | gzip > "${BACKUP_DIR}/langfuse_postgres.sql.gz"
echo -e "${GREEN}✓ Postgres backup created: $(ls -lh "${BACKUP_DIR}/langfuse_postgres.sql.gz" | awk '{print $5}')${RESET}\n"

# 2. Trigger Qdrant Collections Snapshot
echo -e "${CYAN}[2/2] Triggering Qdrant storage snapshot...${RESET}"
COLLECTIONS=$(curl -s http://localhost:6333/collections | grep -o '"name":"[^"]*"' | cut -d'"' -f4 || true)

if [ -z "$COLLECTIONS" ]; then
    echo "No collections found in Qdrant to snapshot."
else
    for col in $COLLECTIONS; do
        echo -n "  Snapshotting collection '$col'... "
        SNAPSHOT_NAME=$(curl -s -X POST "http://localhost:6333/collections/${col}/snapshots" | grep -o '"name":"[^"]*"' | head -1 | cut -d'"' -f4 || true)
        echo -e "${GREEN}Created ($SNAPSHOT_NAME)${RESET}"
    done
fi

echo -e "\n${BOLD}${GREEN}Backup completed successfully!${RESET}"
