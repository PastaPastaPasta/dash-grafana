# dash-grafana

Grafana dashboards for Dash Core mainnet and testnet nodes, fed by `dashd`'s built-in statsd output through Graphite.

| Service | Image | Role |
|---|---|---|
| `nginx-proxy`, `acme-companion` | `nginxproxy/*` | TLS on 80/443 for `GRAFANA_DOMAIN` |
| `grafana` | `grafana/grafana:13.2` | Dashboards, datasource and dashboards provisioned from `grafana/` |
| `graphite` | `graphiteapp/graphite-statsd` | statsd → whisper; web UI on `127.0.0.1:8080` only |
| `dashcore-mainnet`, `dashcore-testnet` | `dashpay/dashd:latest` | Nodes sending stats with prefixes `dashcore.mainnet` / `dashcore.testnet` |

Only 80/443 are published. All state lives in `./data/` (git-ignored).

## Install

```sh
git clone https://github.com/PastaPastaPasta/dash-grafana /opt/dash-grafana
cd /opt/dash-grafana
cp .env.example .env   # set GRAFANA_DOMAIN and LETSENCRYPT_EMAIL
mkdir -p data/grafana data/mainnet data/testnet
chown 472:0 data/grafana && chown 1000:1000 data/mainnet data/testnet
docker compose up -d
systemctl link /opt/dash-grafana/host/dash-grafana-update.service /opt/dash-grafana/host/dash-grafana-update.timer
mkdir -p /etc/systemd/journald.conf.d /etc/systemd/system/docker.service.d
cp host/journald-size.conf /etc/systemd/journald.conf.d/
cp host/docker-stop-timeout.conf /etc/systemd/system/docker.service.d/
systemctl daemon-reload && systemctl restart systemd-journald
systemctl enable --now dash-grafana-update.timer
```

## Migrating from the volume-based layout

Earlier versions kept state in Docker volumes. Before the first `docker compose up -d` from this layout, stop the old stack and move each volume's `_data` into `./data`: `grafana_data` → `data/grafana`, `graphite_data` → `data/graphite/storage`, `graphite_conf` → `data/graphite/conf`, `graphite_logs` → `data/graphite/log`, `certs` → `data/certs`, `vhostd` → `data/vhost.d`, `html` → `data/html`, and each node's `/home/dash/.dashcore` → `data/mainnet` / `data/testnet`. `mv` within the same filesystem keeps ownership and is instant.

## Operations

- Every service restarts on failure, and container logs are capped at 60 MB each. `dashd` logs to the console only, so there is no growing `debug.log`.
- `dash-grafana-update.timer` runs `host/update.sh` daily: it fast-forwards this checkout, pulls images and recreates changed containers. Merging to `main` deploys within a day. `dashd` tracks the latest stable release so mandatory network upgrades are picked up; other images track a minor version.
- Dashboards are provisioned from `grafana/dashboards/`. UI edits are kept until the matching file changes in git, so export edits back to the repo.
- Graphite web: `ssh -L 8080:127.0.0.1:8080 <host>`, then `http://localhost:8080`.
- Disk: whisper files are preallocated per metric; the chains grow over time. Check `df -h /` when adding metrics or resizing.
