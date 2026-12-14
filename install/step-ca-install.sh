#!/usr/bin/env bash

# Copyright (c) 2021-2026 community-scripts ORG
# Author: Joerg Heinemann (heinemannj)
# License: MIT | https://github.com/community-scripts/DevScripts/raw/main/LICENSE
# Source: https://github.com/smallstep/certificates

source /dev/stdin <<<"$FUNCTIONS_FILE_PATH"
color
verb_ip6
catch_errors
if [[ -z "${STEP_CA_FUNCTIONS:-}" ]]; then
  msg_error "The step-ca setup functions were not provided"
  exit 1
fi
source /dev/stdin <<<"$STEP_CA_FUNCTIONS"
setting_up_container
network_check
update_os

STEP_CA_DB_MODE="${var_step_ca_db_mode:-${STEP_CA_DB_MODE:-}}"
if [[ -z "$STEP_CA_DB_MODE" ]]; then
  if prompt_confirm "Install step-ca with MariaDB backend for LabCA compatibility?" n; then
    STEP_CA_DB_MODE="mysql"
  else
    STEP_CA_DB_MODE="badger"
  fi
fi

setup_step_ca

motd_ssh
customize
cleanup_lxc
