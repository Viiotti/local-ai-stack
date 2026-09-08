#!/usr/bin/env bash
set -euo pipefail

OLLAMA_URL="${OLLAMA_URL:-http://localhost:11434}"

BOLD="\033[1m"
GREEN="\033[0;32m"
CYAN="\033[0;36m"
RESET="\033[0m"

echo -e "${BOLD}=== Pulling Local Baseline Models ===${RESET}\n"

# Recommended embedding models (high MTEB score, low VRAM)
EMBED_MODEL="nomic-embed-text"
# Recommended generation model (fast inference, good reasoning)
LLM_MODEL="llama3.2:3b"

echo -e "${CYAN}1. Pulling Embedding Model: ${EMBED_MODEL}...${RESET}"
docker compose exec -T ollama ollama pull "${EMBED_MODEL}"

echo -e "\n${CYAN}2. Pulling Instruction Model: ${LLM_MODEL}...${RESET}"
docker compose exec -T ollama ollama pull "${LLM_MODEL}"

echo -e "\n${GREEN}=== Active Models in Ollama ===${RESET}"
docker compose exec -T ollama ollama list
