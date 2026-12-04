#!/bin/bash
# PHANTOM Agent Setup Script
# Supports HTB boxes and THM rooms.
# Usage: ./tools/setup.sh [TARGET_IP] [PLATFORM: HTB|THM] [MACHINE/ROOM_NAME]
# Run once before starting a new machine/room.

set -e

echo "=== PHANTOM Agent — Setup ==="

# Get target IP
if [ -z "$1" ]; then
    read -p "Target IP: " TARGET
else
    TARGET=$1
fi

# Get platform
PLATFORM=$2
if [ -z "$PLATFORM" ]; then
    read -p "Platform [HTB/THM] (default HTB): " PLATFORM
fi
PLATFORM=${PLATFORM:-HTB}
PLATFORM=$(echo "$PLATFORM" | tr '[:lower:]' '[:upper:]')
if [ "$PLATFORM" != "HTB" ] && [ "$PLATFORM" != "THM" ]; then
    echo "[✗] Invalid platform: $PLATFORM (use HTB or THM)"
    exit 1
fi

# Access mode + VPN check
ACCESS_MODE="vpn"
if [ "$PLATFORM" = "THM" ]; then
    read -p "THM access [vpn/attackbox] (default vpn): " ACCESS_MODE
    ACCESS_MODE=${ACCESS_MODE:-vpn}
    ACCESS_MODE=$(echo "$ACCESS_MODE" | tr '[:lower:]' '[:upper:]' | tr '[:upper:]' '[:lower:]')
fi

VPN_IP=""
if [ "$ACCESS_MODE" = "attackbox" ]; then
    echo "[i] THM AttackBox mode — skipping tun0 check (AttackBox provides connectivity)."
    VPN_IP=$(ip a show 2>/dev/null | grep 'inet ' | grep -v '127.0.0.1' | awk '{print $2}' | cut -d/ -f1 | head -1)
elif ip a show tun0 &>/dev/null; then
    VPN_IP=$(ip a show tun0 | grep 'inet ' | awk '{print $2}' | cut -d/ -f1)
    echo "[✓] $PLATFORM VPN connected: tun0 = $VPN_IP"
else
    echo "[✗] tun0 not found. Connect $PLATFORM VPN first:"
    echo "    sudo openvpn your_${PLATFORM,,}_vpn.ovpn"
    exit 1
fi

# Validate IP format
if ! echo "$TARGET" | grep -qE '^[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}$'; then
    echo "[✗] Invalid IP: $TARGET"
    exit 1
fi

# Ping check
if ping -c 1 -W 2 "$TARGET" &>/dev/null; then
    echo "[✓] Target reachable: $TARGET"
else
    echo "[!] Target not responding to ping (may be filtered — continuing)"
fi

# Get machine/room name
if [ -n "$3" ]; then
    MACHINE_NAME=$3
else
    read -p "Machine name (HTB) / Room name (THM): " MACHINE_NAME
fi
MACHINE_NAME=${MACHINE_NAME:-"unknown_$(date +%s)"}

# THM: offer to add a .thm hostname to /etc/hosts
HOSTNAME_ENTRY=""
if [ "$PLATFORM" = "THM" ]; then
    THM_HOST="${MACHINE_NAME,,}.thm"
    read -p "Add '$TARGET $THM_HOST' to /etc/hosts? [y/N]: " ADD_HOST
    if [ "$ADD_HOST" = "y" ] || [ "$ADD_HOST" = "Y" ]; then
        if grep -qE "[[:space:]]$THM_HOST(\$|[[:space:]])" /etc/hosts 2>/dev/null; then
            echo "[i] $THM_HOST already in /etc/hosts — skipping."
        elif echo "$TARGET $THM_HOST" | sudo tee -a /etc/hosts >/dev/null 2>&1; then
            echo "[✓] Added to /etc/hosts: $TARGET $THM_HOST"
            HOSTNAME_ENTRY="$THM_HOST"
        else
            echo "[!] Could not write /etc/hosts (no sudo?) — add manually: $TARGET $THM_HOST"
        fi
    fi
fi

# Generate session ID
SESSION_ID="session_${MACHINE_NAME,,}_$(date +%Y%m%d_%H%M%S)"

# Export environment
export TARGET
export MACHINE_NAME
export SESSION_ID
export ATTACKER_IP=$VPN_IP

echo ""
echo "=== Session Initialized ==="
echo "TARGET=$TARGET"
echo "MACHINE=$MACHINE_NAME"
echo "SESSION=$SESSION_ID"
echo "ATTACKER=$ATTACKER_IP"
echo ""

# Create raw output directory for this session
mkdir -p raw/$SESSION_ID

# Create wiki pages from templates (THM rooms -> wiki/rooms, HTB boxes -> wiki/targets)
if [ "$PLATFORM" = "THM" ]; then
    mkdir -p wiki/rooms
    TARGET_PAGE="wiki/rooms/${MACHINE_NAME}.md"
    TEMPLATE_PAGE="wiki/rooms/TEMPLATE.md"
else
    TARGET_PAGE="wiki/targets/${MACHINE_NAME}.md"
    TEMPLATE_PAGE="wiki/targets/TEMPLATE.md"
fi
if [ ! -f "$TARGET_PAGE" ]; then
    sed "s/MACHINE_NAME/$MACHINE_NAME/g; s/IP_ADDRESS/$TARGET/g; s/SESSION_ID/$SESSION_ID/g; s/PLATFORM/$PLATFORM/g; s/ACCESS_MODE/$ACCESS_MODE/g; s/THM_HOSTNAME/${HOSTNAME_ENTRY:-none}/g" \
        "$TEMPLATE_PAGE" > "$TARGET_PAGE"
    echo "[✓] Created $TARGET_PAGE"
fi

if [ ! -f "wiki/sessions/${SESSION_ID}.md" ]; then
    sed "s/SESSION_ID/$SESSION_ID/g; s/MACHINE_NAME/$MACHINE_NAME/g" \
        wiki/sessions/TEMPLATE.md > wiki/sessions/${SESSION_ID}.md
    echo "[✓] Created wiki/sessions/${SESSION_ID}.md"
fi

# Update state/session.json
python3 - <<PYEOF
import json, datetime

with open('state/session.json', 'r') as f:
    state = json.load(f)

state['session_id'] = '$SESSION_ID'
state['platform'] = '$PLATFORM'
state['access_mode'] = '$ACCESS_MODE'
state['target']['ip'] = '$TARGET'
state['target']['hostname'] = '$MACHINE_NAME'
state['phase'] = 'RECON'
state['iteration'] = 1
_now = datetime.datetime.now().isoformat(timespec='seconds')
state['session_started'] = _now
state['last_checkpoint'] = _now
state['checkpoint_count'] = 0
_host = '$HOSTNAME_ENTRY'
if _host:
    state.setdefault('hostname_entries', [])
    if _host not in state['hostname_entries']:
        state['hostname_entries'].append(_host)

with open('state/session.json', 'w') as f:
    json.dump(state, f, indent=2)

print('[✓] state/session.json updated')
PYEOF

# Append to log
echo "" >> wiki/log.md
echo "## [$(date '+%Y-%m-%d %H:%M')] init | [$PLATFORM] Session started: $MACHINE_NAME ($TARGET)" >> wiki/log.md

echo ""
echo "=== Ready to Hunt ==="
echo "Platform: $PLATFORM${HOSTNAME_ENTRY:+ | Host: $HOSTNAME_ENTRY}"
echo "Run in Claude Code: 'Look at CLAUDE.md and start Phase 1 recon on $TARGET'"
echo "Observation checkpoints: every 10 min, written to wiki/sessions/${SESSION_ID}.md"
echo ""
echo "Quick start commands:"
echo "  ./tools/scan.sh $TARGET   # two-stage nmap: -p- sweep, then -sV -sC on open ports"
if [ -n "$HOSTNAME_ENTRY" ]; then
    echo "  # THM: also enumerate the hostname (vhost routing):"
    echo "  dirsearch -u http://$HOSTNAME_ENTRY -o raw/dirsearch_host.txt --format plain"
fi
echo "  export TARGET=$TARGET SESSION=$SESSION_ID PLATFORM=$PLATFORM"
