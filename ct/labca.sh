#!/usr/bin/env bash
_CS_DEFAULT_URL="https://raw.githubusercontent.com/ComictypX/ProxmoxVED/main"
_cs_boot="${COMMUNITY_SCRIPTS_CORE_DIR:-$(dirname "${BASH_SOURCE[0]}")/../../core}/core/build.func"
source "$_cs_boot" 2>/dev/null || source <(curl -fsSL "${COMMUNITY_SCRIPTS_CORE_URL:-https://raw.githubusercontent.com/community-scripts/core/main}/core/build.func")
# Copyright (c) 2021-2026 community-scripts ORG
# Author: MickLesk (CanbiZ)
# License: MIT | https://github.com/community-scripts/DevScripts/raw/main/LICENSE
# Source: https://github.com/hakwerk/labca

APP="LabCA"
var_tags="${var_tags:-certificate-authority;pki;gui}"
var_os="${var_os:-debian}"
var_version="${var_version:-13}"
var_arm64="${var_arm64:-yes}"
var_unprivileged="${var_unprivileged:-1}"

header_info "$APP"
color

var_labca_install_step_ca="${var_labca_install_step_ca:-${LABCA_INSTALL_STEP_CA:-}}"
if [[ -z "$var_labca_install_step_ca" ]] && command -v pveversion >/dev/null 2>&1; then
  if prompt_confirm "Install a local MariaDB-backed step-ca for LabCA?" n; then
    var_labca_install_step_ca="yes"
  fi
fi

case "${var_labca_install_step_ca,,}" in
y | yes | true | 1)
  var_labca_install_step_ca="yes"
  var_cpu="${var_cpu:-2}"
  var_ram="${var_ram:-1024}"
  var_disk="${var_disk:-8}"
  ;;
"" | n | no | false | 0)
  var_labca_install_step_ca="no"
  ;;
*)
  msg_warn "Unknown LabCA step-ca option '${var_labca_install_step_ca}', using LabCA-only defaults"
  var_labca_install_step_ca="no"
  ;;
esac
export var_labca_install_step_ca

if [[ "$var_labca_install_step_ca" == "yes" ]] && command -v pveversion >/dev/null 2>&1; then
  if ! STEP_CA_FUNCTIONS="$(_cs_fetch_text "tools/lib/step-ca.func")" || [[ -z "$STEP_CA_FUNCTIONS" ]]; then
    msg_error "Could not load the step-ca installer for LabCA"
    exit 1
  fi
  export STEP_CA_FUNCTIONS
else
  var_cpu="${var_cpu:-1}"
  var_ram="${var_ram:-512}"
  var_disk="${var_disk:-2}"
fi

variables
catch_errors

function update_script() {
  header_info
  check_container_storage
  check_container_resources

  if [[ ! -f /usr/bin/labca-gui ]]; then
    msg_error "No LabCA installation found"
    exit 1
  fi

  write_update_entrypoint "$NSAPP" "$NSAPP"

  if check_for_gh_release "labca-gui" "hakwerk/labca"; then
    fetch_and_deploy_gh_release "labca-gui" "hakwerk/labca" "binary"

    msg_info "Restarting LabCA"
    systemctl restart labca
    msg_ok "Restarted LabCA"
  fi
  exit
}

start
build_container
description

msg_ok "Completed Successfully!\n"
echo -e "${CREATING}${GN}${APP} setup has been successfully initialized!${CL}"
echo -e "${INFO}${YW} Access it using the following URL:${CL}"
echo -e "${TAB}${GATEWAY}${BGN}http://${IP}:3000${CL}"
