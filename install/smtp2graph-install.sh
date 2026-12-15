#!/usr/bin/env bash

# Copyright (c) 2021-2026 tteck
# Copyright (c) 2026 Alexander Saynisch
# Author: Alexander Saynisch
# License: MIT | https://github.com/community-scripts/DevScripts/raw/main/LICENSE
# Source: https://www.smtp2graph.com/
# Github: https://github.com/SMTP2Graph/SMTP2Graph

source /dev/stdin <<<"$FUNCTIONS_FILE_PATH"
color
verb_ip6
catch_errors
setting_up_container
network_check
update_os

fetch_and_deploy_gh_release "smtp2graph" "SMTP2Graph/SMTP2Graph" "prebuild" "latest" "/opt/smtp2graph" "smtp2graph-linux-x64.zip"
install -m 0755 /opt/smtp2graph/smtp2graph-linux-x64 /opt/smtp2graph/smtp2graph

msg_info "Creating Service Account and Data Directories"
if ! id smtp2graph >/dev/null 2>&1; then
  useradd --system --user-group --home-dir /var/lib/smtp2graph --shell /usr/sbin/nologin smtp2graph
fi
install -d -o root -g smtp2graph -m 0750 /etc/smtp2graph
install -d -o smtp2graph -g smtp2graph -m 0750 /var/lib/smtp2graph
msg_ok "Created Service Account and Data Directories"

msg_info "Creating Configuration"
if [[ ! -e /etc/smtp2graph/config.yml ]]; then
  (umask 077; cat <<'CONFIG' >/etc/smtp2graph/config.yml
# Replace the placeholders before enabling the service.
# For certificate authentication, replace secret with the certificate settings
# documented in https://github.com/SMTP2Graph/SMTP2Graph/blob/main/config.example.yml
mode: full
send:
  appReg:
    tenant: "REPLACE_TENANT_ID"
    id: "REPLACE_CLIENT_ID"
    secret: "REPLACE_CLIENT_SECRET"
  retryLimit: 10
  retryInterval: 5
receive:
  port: 25
  # Keep local-only until firewall, client access and TLS are configured.
  listenAddress: "127.0.0.1"
  ipWhitelist:
    - "127.0.0.1"
  allowedFrom:
    - "relay@example.invalid"
  requireAuth: true
  allowInsecureAuth: false
  users:
    - username: "relay"
      password: "REPLACE_SMTP_PASSWORD"
  # Configure TLS before allowing remote clients:
  # tlsKeyPath: /etc/smtp2graph/server.key
  # tlsCertPath: /etc/smtp2graph/server.crt
  # secure: false # STARTTLS, rather than implicit TLS
CONFIG
  )
fi
chown root:smtp2graph /etc/smtp2graph/config.yml
chmod 0640 /etc/smtp2graph/config.yml
ln -sfn /etc/smtp2graph/config.yml /var/lib/smtp2graph/config.yml
msg_ok "Created Configuration"

msg_info "Creating Service"
cat <<'UNIT' >/etc/systemd/system/smtp2graph.service
[Unit]
Description=SMTP2Graph - SMTP to Microsoft Graph relay
Wants=network-online.target
After=network-online.target

[Service]
Type=simple
User=smtp2graph
Group=smtp2graph
WorkingDirectory=/var/lib/smtp2graph
ExecStartPre=/bin/sh -c '! grep -q "REPLACE_" /etc/smtp2graph/config.yml'
ExecStart=/opt/smtp2graph/smtp2graph --baseDir=/var/lib/smtp2graph --config=/etc/smtp2graph/config.yml
Restart=on-failure
RestartSec=5
UMask=0077
AmbientCapabilities=CAP_NET_BIND_SERVICE
CapabilityBoundingSet=CAP_NET_BIND_SERVICE
NoNewPrivileges=true
ProtectSystem=strict
ProtectHome=true
ReadWritePaths=/var/lib/smtp2graph
PrivateTmp=true

[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
# Do not enable or start an unconfigured SMTP relay.
msg_ok "Created Service (not enabled; configuration required)"

if systemctl is-active --quiet postfix.service || systemctl is-enabled --quiet postfix.service; then
  msg_info "Freeing port 25 for SMTP2Graph"
  systemctl disable --now postfix.service
  msg_ok "Stopped and disabled Postfix"
fi

motd_ssh
customize
cleanup_lxc
