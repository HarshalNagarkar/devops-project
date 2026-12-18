# DevOps Demo Project

Python web app behind an nginx reverse proxy on Ubuntu 24.04.

## Purpose
Deploy, secure and monitor a small web app so a teammate can review and reproduce it. See `docs/` for the report.

## Architecture
Client -> nginx (port 80) -> app (127.0.0.1:8000, systemd service, user `webapp`)

| Path | Purpose | Owner and mode |
|---|---|---|
| /opt/webapp/app | Code | root:webapp, 750 |
| /opt/webapp/config | Config and environment file | root:webapp, 750 |
| /opt/webapp/logs | Writable log folder | webapp:webapp, 750 |

## Security
- SSH key login only; password login disabled
- UFW denies incoming traffic except ports 22, 80 and 443
- The app runs as a non-login user and listens only on localhost

## Setup
Add your SSH public key to `~/.ssh/authorized_keys` first, otherwise the script leaves password login on.

```
git clone https://github.com/HarshalNagarkar/devops-project.git
cd devops-project
sudo ./setup.sh
```

## Run and check
```
systemctl status webapp nginx
curl http://localhost/health
./scripts/health_check.sh
```

## Scripts
- `setup.sh`: reproduces the server setup; safe to re-run
- `scripts/health_check.sh`: checks disk, memory, CPU (limit 80%) and /health, and logs to `logs/health.log`. Exit codes: 0 healthy, 1 warning, 2 script error

## Troubleshooting log
| Stage | Detail |
|---|---|
| Break | `sudo systemctl stop webapp` |
| Symptom | `curl http://localhost/health` returned 502 Bad Gateway |
| Diagnosis | nginx active, webapp inactive, nothing on port 8000, nginx log showed `Connection refused` |
| Fix | `sudo systemctl start webapp` |
| Verify | `/health` returned 200 OK |
