#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
start_report persistance.txt
wait_health
NAME="Persistence-$(date +%s)-$$"
DATA="{\"name\":\"$NAME\",\"category\":\"Test\",\"quantity\":42,\"minStock\":5,\"location\":\"VM\",\"description\":\"Preuve PVC\"}"
request 201 POST "$FRONTEND/api/equipments" "$DATA"
TEST_ID="$(extract_id)"
[[ "$TEST_ID" =~ ^[0-9]+$ ]]
request 200 GET "$BACKEND/api/equipments/$TEST_ID"
echo "AVANT :"; cat "$BODY"; echo
OLD_POD="$(kubectl get pods -n "$NS" -l app=database -o jsonpath='{.items[0].metadata.name}')"
[[ -n "$OLD_POD" ]]
echo "Ancien pod : $OLD_POD"
kubectl get pvc -n "$NS"
kubectl delete pod -n "$NS" "$OLD_POD"
kubectl rollout status deployment/database -n "$NS" --timeout=300s
NEW_POD=""
for _ in {1..90}; do
  NEW_POD="$(kubectl get pods -n "$NS" -l app=database -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || true)"
  if [[ -n "$NEW_POD" && "$NEW_POD" != "$OLD_POD" ]]; then
    if kubectl wait --for=condition=Ready "pod/$NEW_POD" -n "$NS" --timeout=10s; then break; fi
  fi
  sleep 3
done
[[ -n "$NEW_POD" && "$NEW_POD" != "$OLD_POD" ]]
kubectl wait --for=condition=Ready "pod/$NEW_POD" -n "$NS" --timeout=120s
echo "Nouveau pod : $NEW_POD"
wait_health
request 200 GET "$BACKEND/api/equipments/$TEST_ID"
assert_body "$NAME"
assert_body '"quantity"[[:space:]]*:[[:space:]]*42([,}[:space:]])'
echo "APRÈS :"; cat "$BODY"; echo
kubectl get pods,pvc -n "$NS" -o wide
echo "SUCCÈS : même référence et même quantité après recréation de PostgreSQL."
echo "Suppression de la référence temporaire de test."
request 204 DELETE "$BACKEND/api/equipments/$TEST_ID"
TEST_ID=""
