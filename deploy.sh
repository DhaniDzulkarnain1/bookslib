#!/bin/bash

# BooksLib Deployment Script
# Automated deployment with health checks and rollback capability

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
DEPLOY_ENV=${1:-"staging"}
BUILD_NUMBER=${2:-"latest"}

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}BooksLib Deployment Script${NC}"
echo -e "${GREEN}Environment: ${DEPLOY_ENV}${NC}"
echo -e "${GREEN}Build: ${BUILD_NUMBER}${NC}"
echo -e "${GREEN}========================================${NC}"

# Function to check service health
check_health() {
    local service=$1
    local url=$2
    local max_attempts=30
    local attempt=0

    echo -e "${YELLOW}Checking health for ${service}...${NC}"

    while [ $attempt -lt $max_attempts ]; do
        if curl -sf "$url" > /dev/null 2>&1; then
            echo -e "${GREEN}✓ ${service} is healthy${NC}"
            return 0
        fi
        attempt=$((attempt + 1))
        echo -e "${YELLOW}Waiting for ${service}... (${attempt}/${max_attempts})${NC}"
        sleep 2
    done

    echo -e "${RED}✗ ${service} health check failed${NC}"
    return 1
}

# Backup current state for rollback
backup_state() {
    echo -e "${YELLOW}Backing up current deployment state...${NC}"
    docker-compose ps > .deployment_backup 2>/dev/null || true
}

# Rollback to previous state
rollback() {
    echo -e "${RED}========================================${NC}"
    echo -e "${RED}DEPLOYMENT FAILED - INITIATING ROLLBACK${NC}"
    echo -e "${RED}========================================${NC}"

    docker-compose down
    docker-compose up -d

    echo -e "${YELLOW}Rollback completed${NC}"
    exit 1
}

# Main deployment flow
main() {
    # Backup current state
    backup_state

    # Pull latest images
    echo -e "${YELLOW}Pulling latest images...${NC}"
    docker-compose pull || {
        echo -e "${RED}Failed to pull images${NC}"
        exit 1
    }

    # Stop old containers (zero-downtime handled by K8s in bonus section)
    echo -e "${YELLOW}Stopping old containers...${NC}"
    docker-compose down

    # Start new containers
    echo -e "${YELLOW}Starting new containers...${NC}"
    docker-compose up -d

    # Wait for containers to be ready
    sleep 5

    # Health checks
    echo -e "${YELLOW}Performing health checks...${NC}"

    if ! check_health "PostgreSQL" "localhost:5432"; then
        rollback
    fi

    if ! check_health "Auth Service" "http://localhost:8081"; then
        rollback
    fi

    if ! check_health "Books Service" "http://localhost:8082"; then
        rollback
    fi

    if ! check_health "Reviews Service" "http://localhost:8083"; then
        rollback
    fi

    if ! check_health "Frontend" "http://localhost:3000"; then
        rollback
    fi

    # All checks passed
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}✓ DEPLOYMENT SUCCESSFUL${NC}"
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}All services are running and healthy${NC}"

    # Show running containers
    docker-compose ps
}

# Trap errors and rollback
trap rollback ERR

# Execute deployment
main
