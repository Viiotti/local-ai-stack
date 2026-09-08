#!/usr/bin/env bash
set -uo pipefail

BOLD="\033[1m"
GREEN="\033[0;32m"
RED="\033[0;31m"
RESET="\033[0m"

echo -e "${BOLD}=== Local AI Stack — Health Status & Latency Check ===${RESET}\n"

check_endpoint() {
    local name="$1"
    local url="$2"
    local expected_code="${3:-200}"

    local start_time
    start_time=$(date +%s%N)
    
    local http_code
    http_code=$(curl -s -o /dev/null -w "%{http_code}" --max-time 3 "$url" || echo "000")
    
    local end_time
    end_time=$(date +%s%N)
    local elapsed_ms=$(( (end_time - start_time) / 1000000 ))

    if [ "$http_code" -eq "$expected_code" ]; then
        printf "%-20s %b%-10s%b %4d ms  (HTTP %s)\n" "$name" "$GREEN" "ONLINE" "$RESET" "$elapsed_ms" "$http_code"
    else
        printf "%-20s %b%-10s%b %4d ms  (HTTP %s - expected %s)\n" "$name" "$RED" "OFFLINE" "$RESET" "$elapsed_ms" "$http_code" "$expected_code"
    fi
}

check_endpoint "Nginx Gateway"   "http://localhost:8080/healthz" 200
check_endpoint "Qdrant Vector DB" "http://localhost:6333/healthz" 200
check_endpoint "Ollama LLM API"  "http://localhost:11434/api/tags" 200
check_endpoint "Langfuse Server" "http://localhost:3000/api/public/health" 200
check_endpoint "Prometheus TSDB" "http://localhost:9090/-/healthy" 200

echo -e "\n${BOLD}Container states:${RESET}"
docker compose ps --format "table {{.Service}}\t{{.Status}}\t{{.Ports}}"
