# PHP runtime detection demo (`php-app`)

Benign PHP workload used by the OdiMall **Red Team** console to exercise
post-compromise runtime signals (process exec, sensitive-file read, shell spawn,
unexpected egress). No real exploit.

Included in the standard OdiMall deploy (`k8s/deploy.sh` / Helm).

## What you get

| Piece | Detail |
| --- | --- |
| Image | `wsearle/odimall:php-ebpf-detect` (built via `./build-push.sh`) |
| Workload | Deployment + Service `php-app` in the `odimall` namespace |
| Endpoints | `GET /health`, `GET /demo/post-exploit` |
| Red Team | Storefront → Red Team → **Run PHP runtime detect** (`/lab/php/demo/post-exploit`) |

## Deploy

Normal OdiMall install already applies this service. After `./k8s/deploy.sh` or Helm:

1. Open the storefront Red Team panel.
2. Click **Run PHP runtime detect**.
3. In Odigos, ensure `php-app` is instrumented (Helm creates Source `instrument-php-app`).

Rebuild/push the image when you change this directory:

```bash
# from repo root — builds all services including php-ebpf-detect
./build-push.sh
```

## Local image / kind (optional)

```bash
docker build -t php-ebpf-detect:local ./php-ebpf-detect
# load into kind / retag to your registry, then apply k8s/php-ebpf-detect.yaml
# (edit image if not using wsearle/odimall:php-ebpf-detect)
```

Standalone helpers (optional): `scripts/kind-up.sh`, `scripts/trigger.sh`.

## Runtime signals (`/demo/post-exploit`)

| Step | Command | Signal |
| --- | --- | --- |
| `process_identity` | `id` | process exec |
| `sensitive_file_read` | `head -n 5 /etc/passwd` | sensitive-file read |
| `shell_spawn` | `/bin/sh -c '…'` | shell spawn |
| `network_egress` | `curl` to `EGRESS_URL` | unexpected egress |
