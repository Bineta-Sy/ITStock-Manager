#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
start_report tests.txt
wait_health
request 200 GET "$FRONTEND/"
assert_body "ITStock Manager"
echo "OK : frontend Nginx"
request 200 GET "$BACKEND/api/health"
assert_body '"database"[[:space:]]*:[[:space:]]*"UP"'
request 200 GET "$FRONTEND/api/health"
assert_body '"status"[[:space:]]*:[[:space:]]*"UP"'
echo "OK : frontend -> API -> PostgreSQL"

NAME="Smoke-test-$(date +%s)-$$"
DATA="{\"name\":\"$NAME\",\"category\":\"Test\",\"quantity\":7,\"minStock\":3,\"location\":\"Laboratoire\",\"description\":\"Test temporaire\"}"
request 201 POST "$FRONTEND/api/equipments" "$DATA"
TEST_ID="$(extract_id)"
[[ "$TEST_ID" =~ ^[0-9]+$ ]]
echo "OK : création ID=$TEST_ID"
request 200 GET "$FRONTEND/api/equipments"
assert_body "$NAME"
request 200 GET "$FRONTEND/api/equipments/$TEST_ID"
assert_body '"quantity"[[:space:]]*:[[:space:]]*7([,}[:space:]])'
echo "OK : liste et consultation"
MODIFIED="{\"name\":\"$NAME\",\"category\":\"Test\",\"quantity\":11,\"minStock\":3,\"location\":\"Laboratoire\",\"description\":\"Modifié\"}"
request 200 PUT "$FRONTEND/api/equipments/$TEST_ID" "$MODIFIED"
assert_body '"quantity"[[:space:]]*:[[:space:]]*11([,}[:space:]])'
request 200 GET "$BACKEND/api/equipments/$TEST_ID"
assert_body '"quantity"[[:space:]]*:[[:space:]]*11([,}[:space:]])'
echo "OK : modification persistée"
request 400 POST "$FRONTEND/api/equipments" '{"name":"Invalide","category":"Test","quantity":-1,"minStock":3,"location":"Labo"}'
echo "OK : quantité négative refusée"
request 204 DELETE "$FRONTEND/api/equipments/$TEST_ID"
request 404 GET "$FRONTEND/api/equipments/$TEST_ID"
TEST_ID=""
echo "OK : suppression et réponse 404"
kubectl get pods,svc,pvc -n "$NS" -o wide
echo "SUCCÈS : tous les tests CRUD et de communication sont passés."
