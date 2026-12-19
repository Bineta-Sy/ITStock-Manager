#!/usr/bin/env bash
# Fonctions communes aux tests ; exécution depuis la VM avec Minikube démarré.
set -Eeuo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NS=itstock
MINIKUBE_IP="$(minikube ip --profile=minikube)"
BACKEND="http://$MINIKUBE_IP:30080"
FRONTEND="http://$MINIKUBE_IP:30081"
TMP="$(mktemp -d)"
BODY="$TMP/body"
HEADERS="$TMP/headers"
TEST_ID=""
start_report() {
  mkdir -p "$ROOT/rapports"
  exec > >(tee "$ROOT/rapports/$1") 2>&1
  echo "Date : $(date -Iseconds)"
  echo "Cluster : $(kubectl config current-context)"
  echo "Namespace : $NS"
}
request() {
  local expected="$1" method="$2" url="$3" data="${4-}" code
  local args=(-sS --connect-timeout 5 --max-time 25 -o "$BODY" -D "$HEADERS" -w '%{http_code}' -X "$method")
  if [[ -n "$data" ]]; then args+=(-H 'Content-Type: application/json' --data "$data"); fi
  code="$(curl "${args[@]}" "$url")"
  printf '%s %s -> HTTP %s (attendu %s)\n' "$method" "$url" "$code" "$expected"
  if [[ "$code" != "$expected" ]]; then cat "$BODY"; return 1; fi
}
assert_body() {
  if ! grep -Eq "$1" "$BODY"; then echo "Réponse inattendue :"; cat "$BODY"; return 1; fi
}
extract_id() {
  sed -nE 's/.*"id"[[:space:]]*:[[:space:]]*([0-9]+).*/\1/p' "$BODY" | head -n 1
}
wait_health() {
  for _ in {1..90}; do
    if curl -fsS --connect-timeout 3 --max-time 5 "$BACKEND/api/health" >/dev/null 2>&1; then return; fi
    sleep 3
  done
  echo "API non disponible après plusieurs tentatives."; return 1
}
cleanup() {
  local status=$?
  if [[ -n "$TEST_ID" ]]; then
    curl -fsS --connect-timeout 4 --max-time 10 -X DELETE "$BACKEND/api/equipments/$TEST_ID" >/dev/null 2>&1 || true
  fi
  rm -rf "$TMP"
  if [[ "$status" -ne 0 ]]; then echo "ÉCHEC (code $status). Ne pas présenter ces résultats comme un succès."; fi
}
trap cleanup EXIT
