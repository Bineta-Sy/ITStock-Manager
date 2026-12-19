#!/usr/bin/env bash
set -Eeuo pipefail
cd "$(dirname "$0")/.."
MINIKUBE_PROFILE=minikube
kubectl config use-context "$MINIKUBE_PROFILE"
eval "$(minikube docker-env --profile="$MINIKUBE_PROFILE")"
docker build -t itstock-backend:1.0 ./backend
docker build -t itstock-frontend:1.0 ./frontend
kubectl apply -f k8s/namespace.yaml
kubectl apply -f k8s/database.yaml
kubectl rollout status deployment/database -n itstock --timeout=600s
kubectl apply -f k8s/backend.yaml
kubectl rollout restart deployment/backend -n itstock
kubectl rollout status deployment/backend -n itstock --timeout=600s
kubectl apply -f k8s/frontend.yaml
kubectl rollout restart deployment/frontend -n itstock
kubectl rollout status deployment/frontend -n itstock --timeout=300s
kubectl get all,pvc,secret -n itstock
