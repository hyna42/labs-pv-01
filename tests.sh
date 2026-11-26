#!/usr/bin/env bash
# Tests de recette du stor-lab — NE PAS MODIFIER
NS=stor-lab
ok=0; ko=0

pass() { echo "[OK] $1"; ok=$((ok+1)); }
fail() { echo "[KO] $1"; ko=$((ko+1)); }

phase() {   # phase <ns> <pvc>
  kubectl get pvc "$2" -n "$1" \
    -o jsonpath='{.status.phase}' 2>/dev/null
}
ready() {   # ready <ns> <deploy>
  kubectl get deploy "$2" -n "$1" \
    -o jsonpath='{.status.readyReplicas}' 2>/dev/null
}

check() {   # check <label> <ns> <pvc> <deploy> <replicas>
  if [ "$(phase "$2" "$3")" = "Bound" ] &&
     [ "$(ready "$2" "$4")" = "$5" ]; then
    pass "$1"
  else
    fail "$1"
  fi
}

check "T1 uploader : PVC uploads Bound + 1 Pod prêt" \
  $NS uploads uploader 1
check "T2 reports : PVC reports-data Bound + 1 Pod prêt" \
  $NS reports-data reports 1
check "T3 archive-viewer : PVC archive Bound + 1 Pod prêt" \
  $NS archive archive-viewer 1
check "T4 media : PVC shared-media Bound + 2 Pods prêts" \
  $NS shared-media media 2

# Non-régression : l'équipe legacy garde son volume et ses données
vol=$(kubectl get pvc archive -n legacy \
  -o jsonpath='{.spec.volumeName}' 2>/dev/null)
data=$(kubectl exec -n legacy deploy/archiver -- \
  cat /data/archive.txt 2>/dev/null)
if [ "$(phase legacy archive)" = "Bound" ] &&
   [ "$vol" = "archive-pv" ] &&
   [ "$data" = "legacy-data" ]; then
  pass "Legacy intact : archive -> archive-pv, données OK"
else
  fail "Legacy intact : archive -> archive-pv, données OK"
fi

echo "---"
echo "$ok [OK] / $ko [KO]"
