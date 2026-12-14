#!/usr/bin/env bash
_cs_boot="${COMMUNITY_SCRIPTS_CORE_DIR:-$(dirname "${BASH_SOURCE[0]}")/../../core}/core/build.func"
source "$_cs_boot" 2>/dev/null || source <(curl -fsSL "${COMMUNITY_SCRIPTS_CORE_URL:-https://raw.githubusercontent.com/community-scripts/core/main}/core/build.func")
# Copyright (c) 2021-2026 tteck
# Copyright (c) 2026 Alexander Saynisch
# Author: Alexander Saynisch
# License: MIT | https://github.com/community-scripts/DevScripts/raw/main/LICENSE
# Source: https://www.smtp2graph.com/
# Github: https://github.com/SMTP2Graph/SMTP2Graph

APP="SMTP2Graph"
var_tags="${var_tags:-mail;relay}"
var_cpu="${var_cpu:-1}"
var_ram="${var_ram:-512}"
var_disk="${var_disk:-8}"
var_os="${var_os:-debian}"
var_version="${var_version:-13}"
var_arm64="${var_arm64:-no}"
var_unprivileged="${var_unprivileged:-1}"

header_info "$APP"
variables
color
catch_errors

function update_script() {
  header_info
  check_container_storage
  check_container_resources
  if [[ ! -x /opt/smtp2graph/smtp2graph || ! -f /etc/systemd/system/smtp2graph.service ]]; then
    msg_error "No SMTP2Graph installation found"
    exit 1
  fi
  if check_for_gh_release "smtp2graph" "SMTP2Graph/SMTP2Graph"; then
    # Download before stopping the relay. The running binary and data are separate.
    fetch_and_deploy_gh_release "smtp2graph" "SMTP2Graph/SMTP2Graph" "prebuild" "latest" "/opt/smtp2graph" "smtp2graph-linux-x64.zip"
    chmod 0755 /opt/smtp2graph/smtp2graph-linux-x64

    local was_active=0
    if systemctl is-active --quiet smtp2graph; then
      was_active=1
      msg_info "Stopping Service"
      systemctl stop smtp2graph
      msg_ok "Stopped Service"
    fi

    msg_info "Updating Binary"
    install -m 0755 /opt/smtp2graph/smtp2graph-linux-x64 /opt/smtp2graph/smtp2graph.new
    mv -f /opt/smtp2graph/smtp2graph.new /opt/smtp2graph/smtp2graph
    msg_ok "Updated Binary"

    if ((was_active)); then
      msg_info "Starting Service"
      systemctl start smtp2graph
      msg_ok "Started Service"
    fi
    msg_ok "Updated successfully!"
  fi
  exit
}

start
build_container
description

msg_ok "Completed successfully!\n"
echo -e "${CREATING}${GN}${APP} setup has been successfully initialized!${CL}"
echo -e "${INFO}${YW}Configure /etc/smtp2graph/config.yml inside the container before starting the service.${CL}"
echo -e "${INFO}${YW}Then run: systemctl enable --now smtp2graph${CL}"
echo -e "${GATEWAY}${BGN}SMTP endpoint after configuration: ${IP}:25${CL}"
