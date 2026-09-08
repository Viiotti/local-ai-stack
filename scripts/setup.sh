#!/usr/bin/env bash
set -euo pipefail

BOLD="\033[1m"
GREEN="\033[0;32m"
YELLOW="\033[0;33m"
RED="\033[0;31m"
RESET="\033[0m"

echo -e "${BOLD}=== Local AI Stack — Setup & Environment Check ===${RESET}\n"

# 1. Check Docker & Compose
echo -n "Checking Docker... "
if ! command -v docker &> /dev/null; then
    echo -e "${RED}FAILED${RESET} (Docker is not installed)"
    exit 1
fi
echo -e "${GREEN}OK${RESET} ($(docker --version))"

echo -n "Checking Docker Compose... "
if ! docker compose version &> /dev/null; then
    echo -e "${RED}FAILED${RESET} (Docker Compose plugin not found)"
    exit 1
fi
echo -e "${GREEN}OK${RESET} ($(docker compose version --short))"

# 2. Check System Resources
echo -n "Checking Available RAM... "
AVAILABLE_RAM_KB=$(grep MemAvailable /proc/meminfo | awk '{print $2}')
AVAILABLE_RAM_GB=$((AVAILABLE_RAM_KB / 1024 / 1024))

if [ "$AVAILABLE_RAM_GB" -lt 8 ]; then
    echo -e "${YELLOW}WARNING${RESET} (${AVAILABLE_RAM_GB}GB available. Recommend >= 8GB for local 3B-7B models)"
else
    echo -e "${GREEN}OK${RESET} (${AVAILABLE_RAM_GB}GB available)"
fi

# 3. Environment configuration
if [ ! -f .env ]; then
    echo -e "\n${YELLOW}Creating .env from .env.example...${RESET}"
    cp .env.example .env
    # Generate secure random secret for NextAuth
    if command -v openssl &> /dev/null; then
        RANDOM_SECRET=$(openssl rand -base64 32)
        RANDOM_SALT=$(openssl rand -hex 16)
        sed -i "s|NEXTAUTH_SECRET=.*|NEXTAUTH_SECRET=${RANDOM_SECRET}|" .env
        sed -i "s|SALT=.*|SALT=${RANDOM_SALT}|" .env
        echo -e "${GREEN}Generated fresh cryptography keys in .env${RESET}"
    fi
else
    echo -e "${GREEN}.env file already exists.${RESET}"
fi

echo -e "\n${BOLD}${GREEN}Setup completed successfully!${RESET}"
echo -e "Next steps:"
echo -e "  1. Start the stack:     ${BOLD}docker compose up -d${RESET}"
echo -e "  2. Pull baseline models: ${BOLD}./scripts/pull-models.sh${RESET}"
echo -e "  3. Verify health:       ${BOLD}./scripts/healthcheck.sh${RESET}\n"
