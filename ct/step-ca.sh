#!/usr/bin/env bash
_CS_DEFAULT_URL="https://raw.githubusercontent.com/ComictypX/ProxmoxVED/main"
_cs_boot="${COMMUNITY_SCRIPTS_CORE_DIR:-$(dirname "${BASH_SOURCE[0]}")/../../core}/core/build.func"
source "$_cs_boot" 2>/dev/null || source <(curl -fsSL "${COMMUNITY_SCRIPTS_CORE_URL:-https://raw.githubusercontent.com/community-scripts/core/main}/core/build.func")
# Copyright (c) 2021-2026 community-scripts ORG
# Author: Joerg Heinemann (heinemannj)
# License: MIT | https://github.com/community-scripts/DevScripts/raw/main/LICENSE
# Source: https://github.com/smallstep/certificates

APP="step-ca"
var_tags="${var_tags:-certificate-authority;pki;acme-server}"
var_cpu="${var_cpu:-1}"
var_ram="${var_ram:-1024}"
var_disk="${var_disk:-4}"
var_os="${var_os:-debian}"
var_version="${var_version:-13}"
var_arm64="${var_arm64:-yes}"
var_unprivileged="${var_unprivileged:-1}"

export var_step_ca_db_mode="${var_step_ca_db_mode:-${STEP_CA_DB_MODE:-}}"

header_info "$APP"
variables
color
catch_errors

function update_script() {
  header_info
  check_container_storage
  check_container_resources

  if [[ ! -f /etc/step-ca/config/ca.json ]]; then
    msg_error "No step-ca installation found"
    exit 1
  fi

  if ! STEP_CA_FUNCTIONS="$(_cs_fetch_text "tools/lib/step-ca.func")" || [[ -z "$STEP_CA_FUNCTIONS" ]]; then
    msg_error "Could not load the step-ca update functions"
    exit 1
  fi
  source /dev/stdin <<<"$STEP_CA_FUNCTIONS"
  setup_step_ca
  write_update_entrypoint "$NSAPP" "$NSAPP"
  exit
}

if command -v pveversion >/dev/null 2>&1; then
  if ! STEP_CA_FUNCTIONS="$(_cs_fetch_text "tools/lib/step-ca.func")" || [[ -z "$STEP_CA_FUNCTIONS" ]]; then
    msg_error "Could not load the step-ca installer"
    exit 1
  fi
  export STEP_CA_FUNCTIONS
fi

start
build_container
description

msg_ok "Completed successfully!\n"
echo -e "${CREATING}${GN}${APP} setup has been successfully initialized!${CL}"
echo -e "${INFO}${YW}Access it using the following URL:${CL}"
echo -e "${GATEWAY}${BGN}https://${IP}/provisioners${CL}"
