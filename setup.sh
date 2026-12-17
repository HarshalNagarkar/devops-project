#!/usr/bin/env bash
# Reproduces the server setup on a fresh Ubuntu 24.04 VM. Safe to re-run.
# Usage: sudo ./setup.sh
set -euo pipefail
trap 'echo "ERROR: setup failed at line $LINENO" >&2' ERR

[[ $EUID -eq 0 ]] || { echo "Run with sudo" >&2; exit 1; }
cd "$(dirname "$(readlink -f "$0")")"
for f in app/app.py config/{config.json,app.env,webapp.service,nginx-webapp.conf}; do
    [[ -f $f ]] || { echo "Missing file: $f" >&2; exit 1; }
done
step() { echo; echo "==> $*"; }

step "Installing packages"
apt-get update
apt-get install -y nginx openssh-server ufw git curl python3 dnsutils

step "Creating service user and directories"
id webapp &>/dev/null || useradd --system --no-create-home --shell /usr/sbin/nologin webapp
install -d -o root -g webapp -m 750 /opt/webapp /opt/webapp/app /opt/webapp/config
install -d -o webapp -g webapp -m 750 /opt/webapp/logs

step "Deploying app and configs"
install -o root -g webapp -m 640 app/app.py /opt/webapp/app/
install -o root -g webapp -m 640 config/config.json config/app.env /opt/webapp/config/
install -m 644 config/webapp.service /etc/systemd/system/webapp.service
install -m 644 config/nginx-webapp.conf /etc/nginx/sites-available/webapp
ln -sf /etc/nginx/sites-available/webapp /etc/nginx/sites-enabled/webapp
rm -f /etc/nginx/sites-enabled/default
systemctl daemon-reload
systemctl enable webapp nginx
systemctl restart webapp
nginx -t
systemctl restart nginx

step "Hardening SSH"
admin_home=$(getent passwd "${SUDO_USER:-root}" | cut -d: -f6)
if [[ -s $admin_home/.ssh/authorized_keys ]]; then
    printf 'PubkeyAuthentication yes\nPasswordAuthentication no\nKbdInteractiveAuthentication no\n' \
        > /etc/ssh/sshd_config.d/00-hardening.conf
    mkdir -p /run/sshd
    sshd -t
    systemctl enable ssh
    systemctl restart ssh
else
    echo "WARNING: no SSH key found, password login left ON to avoid lockout."
    echo "Add your public key to $admin_home/.ssh/authorized_keys and re-run."
fi

step "Configuring firewall"
ufw default deny incoming
ufw default allow outgoing
for port in 22 80 443; do ufw allow "$port/tcp"; done
ufw --force enable

step "Verifying"
curl -fsS --retry 5 --retry-delay 1 --retry-all-errors http://localhost/health
echo
echo "Setup complete."
