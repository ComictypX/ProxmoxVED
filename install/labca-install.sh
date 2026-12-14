#!/usr/bin/env bash

# Copyright (c) 2021-2026 community-scripts ORG
# Author: MickLesk (CanbiZ)
# License: MIT | https://github.com/community-scripts/DevScripts/raw/main/LICENSE
# Source: https://github.com/hakwerk/labca

source /dev/stdin <<<"$FUNCTIONS_FILE_PATH"
color
verb_ip6
catch_errors
setting_up_container
network_check
update_os

LABCA_STEP_CA_LOCAL="no"
LABCA_DB_CONN='""'

if [[ -f /etc/step-ca/config/ca.json ]]; then
  ensure_dependencies jq
  LABCA_STEP_CA_DB_MODE="$(jq -r '.db.type // "" | ascii_downcase' /etc/step-ca/config/ca.json || true)"
  case "$LABCA_STEP_CA_DB_MODE" in
  mysql)
    LABCA_STEP_CA_LOCAL="yes"
    msg_ok "Found LabCA-compatible local step-ca with MySQL/MariaDB backend"
    ;;
  badger | badgerv1 | badgerv2)
    msg_warn "Found local step-ca with ${LABCA_STEP_CA_DB_MODE} backend"
    msg_warn "LabCA standalone requires a MySQL/MariaDB-backed step-ca instance. Existing BadgerDB instances are not migrated automatically."
    ;;
  *)
    msg_warn "Found local step-ca with unknown database backend"
    msg_warn "LabCA standalone requires a MySQL/MariaDB-backed step-ca instance."
    ;;
  esac
elif [[ "${var_labca_install_step_ca:-no}" == "yes" ]]; then
  if [[ -z "${STEP_CA_FUNCTIONS:-}" ]]; then
    msg_error "The step-ca setup functions were not provided for LabCA"
    exit 1
  fi
  source /dev/stdin <<<"$STEP_CA_FUNCTIONS"
  STEP_CA_DB_MODE="mysql" setup_step_ca
  LABCA_STEP_CA_LOCAL="yes"
  LABCA_DB_CONN="$(jq -Rn --arg conn "${MARIADB_DB_USER}:${MARIADB_DB_PASS}@tcp(127.0.0.1:3306)/${MARIADB_DB_NAME}?parseTime=true" '$conn')"
fi

fetch_and_deploy_gh_release "labca-gui" "hakwerk/labca" "binary"

msg_info "Configuring LabCA"
mkdir -p /etc/labca
if [[ ! -f /etc/labca/config.json ]]; then
  (
    umask 077
    cat <<EOF >/etc/labca/config.json
{
  "backend": "step-ca",
  "config": {
    "complete": false
  },
  "db": {
    "conn": ${LABCA_DB_CONN},
    "type": "mysql"
  },
  "keys": {
    "auth": "$(openssl rand -base64 32)",
    "enc": "$(openssl rand -base64 32)"
  },
  "server": {
    "addr": "0.0.0.0",
    "port": 3000,
    "session": {
      "maxage": 3600
    }
  },
  "standalone": true
}
EOF
  )
fi
msg_ok "Configured LabCA"

msg_info "Creating Service"
LABCA_SERVICE_AFTER="network-online.target"
LABCA_SERVICE_REQUIRES=""
if [[ "$LABCA_STEP_CA_LOCAL" == "yes" ]]; then
  LABCA_SERVICE_AFTER="network-online.target step-ca.service"
  LABCA_SERVICE_REQUIRES="Requires=step-ca.service"
fi

cat <<EOF >/etc/systemd/system/labca.service
[Unit]
Description=LabCA GUI Service
After=${LABCA_SERVICE_AFTER}
Wants=network-online.target
${LABCA_SERVICE_REQUIRES}
StartLimitIntervalSec=30
StartLimitBurst=3

[Service]
Type=simple
ExecStart=/usr/bin/labca-gui -config /etc/labca/config.json -port 3000
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

systemctl enable -q --now labca
msg_ok "Created Service"

motd_ssh
customize
cleanup_lxc
