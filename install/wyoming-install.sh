#!/usr/bin/env bash

# Copyright (c) 2021-2026 community-scripts ORG
# License: MIT | https://github.com/community-scripts/ProxmoxVE/raw/main/LICENSE
# Source: https://github.com/OHF-Voice (Wyoming protocol services)

source /dev/stdin <<<"$FUNCTIONS_FILE_PATH"
color
verb_ip6
catch_errors
setting_up_container
network_check
update_os

# ---- Einstellungen (hier anpassen) -----------------------------------------
WHISPER_MODEL="small"          # tiny | base | small | medium
WHISPER_LANG="de"
PIPER_VOICE="de_DE-thorsten-medium"
WAKEWORD="Alexa"
# -----------------------------------------------------------------------------

msg_info "Installing Dependencies"
$STD apt install -y \
  python3 \
  python3-venv \
  python3-pip \
  ffmpeg \
  curl
msg_ok "Installed Dependencies"

msg_info "Creating Python Environments"
mkdir -p /opt/wyoming /var/lib/wyoming/{whisper,piper,openwakeword}
for svc in faster-whisper piper openwakeword; do
  python3 -m venv /opt/wyoming/$svc
  $STD /opt/wyoming/$svc/bin/pip install --upgrade pip wheel
done
msg_ok "Created Python Environments"

msg_info "Installing wyoming-faster-whisper"
$STD /opt/wyoming/faster-whisper/bin/pip install wyoming-faster-whisper
msg_ok "Installed wyoming-faster-whisper"

msg_info "Installing wyoming-piper"
$STD /opt/wyoming/piper/bin/pip install wyoming-piper
msg_ok "Installed wyoming-piper"

msg_info "Installing wyoming-openwakeword"
$STD /opt/wyoming/openwakeword/bin/pip install wyoming-openwakeword
msg_ok "Installed wyoming-openwakeword"

msg_info "Creating Services"
cat <<EOF >/etc/systemd/system/wyoming-whisper.service
[Unit]
Description=Wyoming Faster Whisper (STT)
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=/opt/wyoming/faster-whisper/bin/python3 -m wyoming_faster_whisper \\
  --uri tcp://0.0.0.0:10300 \\
  --model ${WHISPER_MODEL} \\
  --language ${WHISPER_LANG} \\
  --compute-type int8 \\
  --device cpu \\
  --data-dir /var/lib/wyoming/whisper \\
  --download-dir /var/lib/wyoming/whisper
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

cat <<EOF >/etc/systemd/system/wyoming-piper.service
[Unit]
Description=Wyoming Piper (TTS)
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=/opt/wyoming/piper/bin/python3 -m wyoming_piper \\
  --uri tcp://0.0.0.0:10200 \\
  --voice ${PIPER_VOICE} \\
  --data-dir /var/lib/wyoming/piper \\
  --download-dir /var/lib/wyoming/piper
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

cat <<EOF >/etc/systemd/system/wyoming-openwakeword.service
[Unit]
Description=Wyoming openWakeWord
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=/opt/wyoming/openwakeword/bin/python3 -m wyoming_openwakeword \\
  --uri tcp://0.0.0.0:10400 \\
  --preload-model ${WAKEWORD}
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

systemctl enable -q --now wyoming-whisper wyoming-piper wyoming-openwakeword
msg_ok "Created Services"

motd_ssh
customize
cleanup_lxc
