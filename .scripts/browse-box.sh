#!/usr/bin/env bash
# An always-on browser for browse (opencode.ai/product/browse) on this box, so agents keep a browser
# while the laptop is asleep or offline. neko (github.com/m1k1o/neko) runs Chromium on its own X
# server in a container and streams it over WebRTC; browse's extension is installed from the Chrome
# Web Store by policy, so it updates itself, and it pairs with this user's relay on its default
# port, 19988:
#
#   neko container, on its own Docker network (browse-box, bridge br-browse)
#     Chromium + browse extension -> 127.0.0.1:19988 in the container
#       -> socat -> host-gateway:19988, the relay <- agents' browse MCP
#     neko :8080 -> 127.0.0.1:18088 on the host <- tailscale serve :10443
#     WebRTC media on UDP 59100-59149, published on the tailnet address only
#
# Chromium runs without its sandbox in neko's container, so the container gets no host network:
# from it, only the relay is reachable on the host (the firewall lets br-browse reach 19988 and
# nothing else), not the services that listen on the host's 127.0.0.1.
#
# Pairing opens the extension's onboarding page with #code=<code> in the running Chromium, which is
# how `browse install` hands a code to a browser on this computer.
#
# A laptop browser can pair with the same relay too; new sessions go to the first browser connected,
# which is this one, and an agent picks another with session_new's `browser`. Idempotent.
set -euo pipefail

BASE_IMAGE=ghcr.io/m1k1o/neko/chromium:3.2.0
IMAGE=browse-box-neko:3.2.0
NETWORK=browse-box
BRIDGE=br-browse
RELAY_PORT=19988
NAME=browse-neko
UNIT=browse-neko.service
STORE_ID=mfnicocicmmlkpjnaffgihfjhdgjkdjg
CONF=$HOME/.config/browse-box
UNITS=$HOME/.config/systemd/user
PROFILE_VOLUME=browse-box-profile
HTTP_PORT=18088
SERVE_PORT=10443
EPR=59100-59149
# browse's own wait for an extension to reconnect: its 30 s reconnect alarm plus 5 s
# (extensionReconnectWaitMs, cli/src/relay/lifecycle.ts).
CONNECT_WAIT_S=35

say() { printf '\n== %s\n' "$*"; }
fail() {
  echo "browse-box.sh: $*" >&2
  exit 1
}

say "retire the Xvfb, x11vnc and noVNC units"
for old in browse-xvfb.service browse-chrome.service browse-vnc.service browse-novnc.service browse-box-update.timer browse-box-update.service; do
  if [ -e "$UNITS/$old" ]; then
    systemctl --user disable --now "$old" 2>/dev/null || true
    rm -f "$UNITS/$old"
  fi
done
rm -rf "$HOME/.local/share/browse-box" "$CONF/vnc.pass" "$CONF/vnc.plain"

say "neko config"
mkdir -p "$CONF" "$UNITS"
changed=""
put() { # put <mode> <dest>: stdin to <dest> when it differs
  local tmp
  tmp=$(mktemp)
  cat >"$tmp"
  if cmp -s "$2" "$tmp"; then
    rm -f "$tmp"
  else
    install -m "$1" "$tmp" "$2"
    rm -f "$tmp"
    changed+=" $(basename "$2")"
  fi
}
if [ ! -s "$CONF/neko.env" ]; then
  pass=$(head -c 64 /dev/urandom | tr -dc 'A-Za-z0-9' | head -c 32)
  # neko's own users: an admin to watch and take control, and no plain user password anyone knows.
  {
    echo "NEKO_MEMBER_PROVIDER=multiuser"
    echo "NEKO_MEMBER_MULTIUSER_ADMIN_PASSWORD=$pass"
    echo "NEKO_MEMBER_MULTIUSER_USER_PASSWORD=$(head -c 64 /dev/urandom | tr -dc 'A-Za-z0-9' | head -c 32)"
  } | put 600 "$CONF/neko.env"
fi
put 644 "$CONF/policies.json" <<EOF
{
  "ExtensionInstallForcelist": ["$STORE_ID;https://clients2.google.com/service/update2/crx"],
  "ExtensionInstallAllowlist": ["$STORE_ID"],
  "ExtensionInstallBlocklist": ["*"],
  "BrowserSignin": 0,
  "SyncDisabled": true,
  "PasswordManagerEnabled": false,
  "DefaultNotificationsSetting": 2,
  "CommandLineFlagSecurityWarningsEnabled": false
}
EOF
# neko's own chromium.conf, without --bwsi, --force-dark-mode and --disable-file-system.
put 644 "$CONF/chromium.conf" <<'EOF'
[program:chromium]
environment=HOME="/home/%(ENV_USER)s",USER="%(ENV_USER)s",DISPLAY="%(ENV_DISPLAY)s"
command=/usr/bin/chromium --no-sandbox --window-position=0,0 --display=%(ENV_DISPLAY)s --user-data-dir=/home/neko/.config/chromium --no-first-run --start-maximized --disable-gpu --disable-software-rasterizer --disable-dev-shm-usage
stopsignal=INT
autorestart=true
priority=800
user=%(ENV_USER)s
stdout_logfile=/var/log/neko/chromium.log
stdout_logfile_maxbytes=100MB
stdout_logfile_backups=10
redirect_stderr=true

[program:openbox]
environment=HOME="/home/%(ENV_USER)s",USER="%(ENV_USER)s",DISPLAY="%(ENV_DISPLAY)s"
command=/usr/bin/openbox --config-file /etc/neko/openbox.xml
autorestart=true
priority=300
user=%(ENV_USER)s
stdout_logfile=/var/log/neko/openbox.log
stdout_logfile_maxbytes=100MB
stdout_logfile_backups=10
redirect_stderr=true
EOF
put 644 "$UNITS/$UNIT" <<EOF
[Unit]
Description=neko: Chromium for browse, streamed over the tailnet (browse-box.sh)
After=docker.service

[Service]
ExecStartPre=-/usr/bin/docker rm -f $NAME
ExecStart=/usr/bin/docker run --rm --name $NAME --network $NETWORK --add-host host.docker.internal:host-gateway --shm-size 2g \\
  -p 127.0.0.1:$HTTP_PORT:8080 -p $(tailscale ip -4):$EPR:$EPR/udp \\
  --env-file $CONF/neko.env \\
  -e NEKO_DESKTOP_SCREEN=1920x1080@30 \\
  -e NEKO_WEBRTC_EPR=$EPR -e NEKO_WEBRTC_ICELITE=1 -e NEKO_WEBRTC_NAT1TO1=$(tailscale ip -4) \\
  -e NEKO_SESSION_IMPLICIT_HOSTING=true \\
  -v $PROFILE_VOLUME:/home/neko/.config/chromium \\
  -v $CONF/policies.json:/etc/chromium/policies/managed/policies.json:ro \\
  -v $CONF/chromium.conf:/etc/neko/supervisord/chromium.conf:ro \\
  $IMAGE
ExecStop=/usr/bin/docker stop $NAME
Restart=always
RestartSec=3

[Install]
WantedBy=default.target
EOF
docker volume inspect "$PROFILE_VOLUME" >/dev/null 2>&1 || docker volume create "$PROFILE_VOLUME" >/dev/null
docker network inspect "$NETWORK" >/dev/null 2>&1 ||
  docker network create -o com.docker.network.bridge.name="$BRIDGE" "$NETWORK" >/dev/null
# The extension holds its relay token for 127.0.0.1:19988, so the container keeps that address and
# socat carries it to the relay on the host.
build=$(mktemp -d)
cat >"$build/Dockerfile" <<DOCKERFILE
FROM $BASE_IMAGE
RUN apt-get update && apt-get install -y --no-install-recommends socat && rm -rf /var/lib/apt/lists/*
RUN printf '%s\\n' '[program:relay]' 'command=/usr/bin/socat TCP-LISTEN:$RELAY_PORT,bind=127.0.0.1,fork,reuseaddr TCP:host.docker.internal:$RELAY_PORT' 'autorestart=true' 'priority=100' 'user=neko' 'stdout_logfile=/var/log/neko/relay.log' 'redirect_stderr=true' > /etc/neko/supervisord/relay.conf
DOCKERFILE
before=$(docker image inspect -f '{{.Id}}' "$IMAGE" 2>/dev/null || true)
docker build -q -t "$IMAGE" "$build" >/dev/null
rm -rf "$build"
[ "$(docker image inspect -f '{{.Id}}' "$IMAGE")" = "$before" ] || changed+=" image"
# ufw lets only tailscale0 in; br-browse may reach the relay and nothing else on the host.
sudo ufw status | grep -q "^$RELAY_PORT/tcp on $BRIDGE" ||
  sudo ufw allow in on "$BRIDGE" to any port "$RELAY_PORT" proto tcp comment "browse-box: neko to the browse relay" >/dev/null
systemctl --user daemon-reload
systemctl --user enable --quiet "$UNIT"
if [ -n "$changed" ]; then
  echo "changed:$changed"
  systemctl --user restart "$UNIT"
else
  systemctl --user start "$UNIT"
fi

say "tailnet: https://$(tailscale status --json | python3 -c 'import json,sys; print(json.load(sys.stdin)["Self"]["DNSName"].rstrip("."))'):$SERVE_PORT"
# serve, never funnel: the screen is a signed-in browser.
tailscale serve --bg --https="$SERVE_PORT" "http://127.0.0.1:$HTTP_PORT" >/dev/null

say "relay"
# "<relay running: yes or no> <this browser's extension version, or - while it isn't connected>".
box_state() {
  { browse status --json 2>/dev/null || true; } | python3 -c '
import json, sys
s = json.load(sys.stdin)
want = sys.argv[1]
mine = [b for b in s["extension"]["browsers"] if b["id"] == want and b["connected"]]
print("yes" if s["relay"]["running"] else "no", mine[0]["version"] if mine else "-")
' "$(cat "$CONF/browser-id" 2>/dev/null || echo -)" || echo "no -"
}
wait_connected() {
  local deadline=$((SECONDS + CONNECT_WAIT_S)) extension
  while [ "$SECONDS" -lt "$deadline" ]; do
    read -r _ extension <<<"$(box_state)"
    [ "$extension" = - ] || return 0
    sleep 1
  done
  return 1
}
if ! wait_connected; then
  say "pairing"
  paired_ids() { browse pair --list | awk '/^[^ ]/ {print $1}' | sort; }
  before=$(paired_ids)
  # pair prints its one-time code, then waits for a browser to redeem it and exits 0 once one has.
  browse pair --wait-seconds "$CONNECT_WAIT_S" | while IFS= read -r line; do
    printf '%s\n' "$line"
    case $line in
      "Pairing code: "*)
        docker exec -u neko -e DISPLAY=:99.0 "$NAME" chromium --user-data-dir=/home/neko/.config/chromium \
          "chrome-extension://$STORE_ID/onboarding.html#code=${line#Pairing code: }" >/dev/null 2>&1
        ;;
    esac
  done || fail "neko's Chromium didn't pair in ${CONNECT_WAIT_S} s; docker logs $NAME, and the relay log that browse status names"
  comm -13 <(echo "$before") <(paired_ids) >"$CONF/browser-id"
  [ "$(wc -l <"$CONF/browser-id")" = 1 ] || fail "pairing added these browsers, not exactly one: $(cat "$CONF/browser-id")"
fi
# The store updates the extension and browse updates the CLI, as on any other computer.
browse settings set autoUpdate=on >/dev/null

read -r _ extension <<<"$(box_state)"
[ "$extension" != - ] || fail "browser $(cat "$CONF/browser-id") isn't connected to the relay"
title=$(browse execute --rm 'await page.goto("https://example.com"); return await page.title()' | head -n 1)
[ "$title" = "Example Domain" ] || fail "neko's Chromium loaded example.com with title '$title'"
echo "browse: $(cat "$CONF/browser-id") (extension $extension) connected and loading pages"
