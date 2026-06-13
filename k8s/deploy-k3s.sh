#!/bin/bash

# K3s Deployment Script for Zero-Downtime Deployment
# This demonstrates rolling update strategy with Kubernetes

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}BooksLib K3s Zero-Downtime Deployment${NC}"
echo -e "${GREEN}========================================${NC}"

# Check if kubectl is available
if ! command -v kubectl &> /dev/null; then
    echo "kubectl not found. Please install kubectl first."
    exit 1
fi

# Apply namespace
echo -e "${YELLOW}Creating namespace...${NC}"
kubectl apply -f namespace.yaml

# Deploy PostgreSQL first
echo -e "${YELLOW}Deploying PostgreSQL...${NC}"
kubectl apply -f postgres-deployment.yaml

# Wait for postgres to be ready
echo -e "${YELLOW}Waiting for PostgreSQL to be ready...${NC}"
kubectl wait --for=condition=ready pod -l app=postgres -n bookslib --timeout=120s

# Deploy all microservices (rolling update will handle zero-downtime)
echo -e "${YELLOW}Deploying Auth Service...${NC}"
kubectl apply -f auth-service-deployment.yaml

echo -e "${YELLOW}Deploying Books Service...${NC}"
kubectl apply -f books-service-deployment.yaml

echo -e "${YELLOW}Deploying Reviews Service...${NC}"
kubectl apply -f reviews-service-deployment.yaml

echo -e "${YELLOW}Deploying Frontend...${NC}"
kubectl apply -f frontend-deployment.yaml

# Wait for all deployments to be ready
echo -e "${YELLOW}Waiting for all services to be ready...${NC}"
kubectl wait --for=condition=available deployment --all -n bookslib --timeout=300s

# Show deployment status
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Deployment Status:${NC}"
echo -e "${GREEN}========================================${NC}"
kubectl get pods -n bookslib
kubectl get services -n bookslib

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}✓ Zero-Downtime Deployment Complete${NC}"
echo -e "${GREEN}========================================${NC}"

# Show how to access the application
FRONTEND_URL=$(kubectl get svc frontend -n bookslib -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || echo "localhost")
echo -e "${GREEN}Access application at: http://${FRONTEND_URL}:3000${NC}"
