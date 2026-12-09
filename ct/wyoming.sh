#!/usr/bin/env bash

# >>> HIER ANPASSEN: dein GitHub-Benutzername und Repo-Name <<<
export COMMUNITY_SCRIPTS_URL="https://raw.githubusercontent.com/Sleepy46/proxmox-wyoming/main"

# Das Framework (Engine) kommt weiterhin von community-scripts
source <(curl -fsSL "https://raw.githubusercontent.com/community-scripts/core/main/core/build.func")

# License: MIT
# Source: https://github.com/OHF-Voice (Wyoming protocol services)

APP="Wyoming"
var_tags="${var_tags:-voice;homeassistant}"
var_cpu="${var_cpu:-4}"
var_ram="${var_ram:-3072}"
var_disk="${var_disk:-8}"
var_os="${var_os:-debian}"
var_version="${var_version:-12}"
var_unprivileged="${var_unprivileged:-1}"

header_info "$APP"
variables
color
catch_errors

function update_script() {
  header_info
  check_container_storage
  check_container_resources
  if [[ ! -d /opt/wyoming ]]; then
    msg_error "No ${APP} Installation Found!"
    exit
  fi

  msg_info "Updating ${APP}"
  for svc in faster-whisper piper openwakeword; do
    /opt/wyoming/$svc/bin/pip install --quiet --upgrade "wyoming-$svc"
  done
  systemctl restart wyoming-whisper wyoming-piper wyoming-openwakeword
  msg_ok "Updated ${APP}"
  exit
}

start
build_container
description

msg_ok "Completed successfully!\n"
echo -e "${CREATING}${GN}${APP} setup has been successfully initialized!${CL}"
echo -e "${INFO}${YW} Wyoming-Ports in Home Assistant eintragen:${CL}"
echo -e "${TAB}${GATEWAY}${BGN}Whisper:      ${IP}:10300${CL}"
echo -e "${TAB}${GATEWAY}${BGN}Piper:        ${IP}:10200${CL}"
echo -e "${TAB}${GATEWAY}${BGN}openWakeWord: ${IP}:10400${CL}"
