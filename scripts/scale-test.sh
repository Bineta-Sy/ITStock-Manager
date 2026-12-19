#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
start_report scaling.txt
wait_health
ORIGINAL="$(kubectl get deployment backend -n "$NS" -o jsonpath='{.spec.replicas}')"
[[ "$ORIGINAL" =~ ^[0-9]+$ ]]
restore() {
  local status=$?
  set +e
  echo "Restauration : $ORIGINAL réplique(s) backend."
  local restore_status=0
  kubectl scale deployment/backend -n "$NS" --replicas="$ORIGINAL" || restore_status=1
  kubectl rollout status deployment/backend -n "$NS" --timeout=300s || restore_status=1
  rm -rf "$TMP"
  if [[ "$status" -ne 0 || "$restore_status" -ne 0 ]]; then
    echo "ÉCHEC : test ou restauration incomplète."; exit 1
  fi
}
trap restore EXIT
show_state() {
  kubectl get deployments,rs,pods -n "$NS" -l app=backend -o wide
  kubectl get endpointslices -n "$NS" -l kubernetes.io/service-name=backend-service
}
# Normalisation à une réplique pour fournir une preuve avant/après.
kubectl scale deployment/backend -n "$NS" --replicas=1
kubectl rollout status deployment/backend -n "$NS" --timeout=300s
echo "AVANT :"; show_state
kubectl scale deployment/backend -n "$NS" --replicas=3
kubectl rollout status deployment/backend -n "$NS" --timeout=420s
echo "APRÈS (3 répliques) :"; show_state
echo "Répartition des requêtes HTTP (chaque curl ouvre une nouvelle connexion) :"
: > "$TMP/pods"
for _ in {1..90}; do
  if curl -fsS --connect-timeout 3 --max-time 8 -D "$HEADERS" -o /dev/null -H 'Connection: close' "$BACKEND/api/health"; then
    POD="$(awk 'tolower($1)=="x-backend-pod:" {gsub(/\r/,"",$2); print $2}' "$HEADERS")"
    if [[ -n "$POD" ]]; then echo "$POD" >> "$TMP/pods"; fi
  fi
  if [[ "$(sort -u "$TMP/pods" | wc -l)" -ge 3 ]]; then break; fi
done
sort "$TMP/pods" | uniq -c
[[ "$(sort -u "$TMP/pods" | wc -l)" -ge 3 ]]
echo "OK : trois pods distincts ont répondu."
mapfile -t OLD < <(kubectl get pods -n "$NS" -l app=backend -o name | sort)
VICTIM="${OLD[0]}"
echo "Suppression de $VICTIM"
kubectl delete -n "$NS" "$VICTIM"
kubectl rollout status deployment/backend -n "$NS" --timeout=420s
for _ in {1..90}; do
  mapfile -t NEW < <(kubectl get pods -n "$NS" -l app=backend -o name | sort)
  READY="$(kubectl get deployment backend -n "$NS" -o jsonpath='{.status.readyReplicas}')"
  if [[ "${#NEW[@]}" -eq 3 && "$READY" == 3 ]] && ! printf '%s\n' "${NEW[@]}" | grep -Fxq "$VICTIM"; then break; fi
  sleep 3
done
[[ "${#NEW[@]}" -eq 3 && "$READY" == 3 ]]
if printf '%s\n' "${NEW[@]}" | grep -Fxq "$VICTIM"; then echo "Pod initial encore présent"; exit 1; fi
echo "OK : pod supprimé et recréé ; trois répliques prêtes."; show_state
kubectl scale deployment/backend -n "$NS" --replicas=1
kubectl rollout status deployment/backend -n "$NS" --timeout=300s
for _ in {1..90}; do
  COUNT="$(kubectl get pods -n "$NS" -l app=backend -o name | wc -l)"
  READY="$(kubectl get deployment backend -n "$NS" -o jsonpath='{.status.readyReplicas}')"
  if [[ "$COUNT" == 1 && "$READY" == 1 ]]; then break; fi
  sleep 3
done
[[ "$COUNT" == 1 && "$READY" == 1 ]]
echo "RÉDUCTION :"; show_state
echo "SUCCÈS : scaling, répartition et auto-réparation vérifiés."
