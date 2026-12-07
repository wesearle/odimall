#!/usr/bin/env bash
# Calls the demo endpoint and prints each benign step the PHP app ran.
set -euo pipefail

NAMESPACE="${NAMESPACE:-odimall}"
CONTEXT="${CONTEXT:-$(kubectl config current-context)}"
EGRESS_HOST="${EGRESS_HOST:-1.1.1.1}"
LOCAL_PORT="${LOCAL_PORT:-18080}"

echo "==> Port-forwarding ${CONTEXT}/${NAMESPACE}/svc/php-app -> localhost:${LOCAL_PORT}"
kubectl --context "$CONTEXT" -n "$NAMESPACE" port-forward svc/php-app "${LOCAL_PORT}:80" >/tmp/php-ebpf-detect-pf.log 2>&1 &
PF_PID=$!
cleanup() { kill "$PF_PID" 2>/dev/null || true; }
trap cleanup EXIT

for _ in $(seq 1 30); do
  if curl -sf "http://127.0.0.1:${LOCAL_PORT}/health" >/dev/null; then
    break
  fi
  sleep 0.5
done

URL="http://127.0.0.1:${LOCAL_PORT}/demo/post-exploit?egress_host=${EGRESS_HOST}"
echo "==> GET ${URL}"
echo
RESP="$(curl -sS "$URL")"
python3 -c '
import json,sys
doc=json.loads(sys.argv[1])
print(f"mode: {doc.get(\"mode\")}")
print(f"egress_url: {doc.get(\"egress_url\")}")
print()
for step in doc.get("steps", []):
    print(f"[{step[\"label\"]}]")
    print(f"  command : {step[\"command\"]}")
    print(f"  exit    : {step[\"exit_code\"]}")
    out=(step.get("stdout") or "").strip()
    if out:
        for line in out.splitlines()[:8]:
            print(f"  stdout  : {line}")
    print()
' "$RESP"
