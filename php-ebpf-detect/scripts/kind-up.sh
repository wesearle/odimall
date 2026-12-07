#!/usr/bin/env bash
# Optional local bootstrap: build image and apply into the current kubectl context (odimall ns).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
REPO="$(cd "$ROOT/.." && pwd)"

if ! kubectl get ns odimall >/dev/null 2>&1; then
  echo "namespace odimall not found — deploy OdiMall first (k8s/deploy.sh), or create it."
  exit 1
fi

echo "==> Building php-ebpf-detect:local"
docker build -t php-ebpf-detect:local "$ROOT"

CTX="$(kubectl config current-context)"
if [[ "$CTX" == kind-* ]]; then
  CLUSTER="${CTX#kind-}"
  echo "==> Loading image into kind cluster ${CLUSTER}"
  kind load docker-image php-ebpf-detect:local --name "$CLUSTER"
fi

echo "==> Applying local-image overlay"
sed 's|image: wsearle/odimall:php-ebpf-detect|image: php-ebpf-detect:local|; s|imagePullPolicy: Always|imagePullPolicy: IfNotPresent|' \
  "$REPO/k8s/php-ebpf-detect.yaml" | kubectl apply -f -

kubectl -n odimall set env deploy/frontend PHP_HARNESS_URL=http://php-app:80
kubectl -n odimall rollout status deploy/php-app --timeout=120s
kubectl -n odimall rollout status deploy/frontend --timeout=120s

echo
echo "Ready. Red Team → Run PHP runtime detect, or: $ROOT/scripts/trigger.sh"
