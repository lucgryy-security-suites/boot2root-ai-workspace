#!/bin/bash
# PHANTOM nmap wrapper — two-stage TCP scan.
#   Stage 1: sweep all 65535 ports fast        (sudo nmap -p- -Pn --open --min-rate RATE)
#   Stage 2: fingerprint only the open ports   (sudo nmap -sV -sC -Pn -p<open ports>)
# Usage: ./tools/scan.sh [TARGET]            (defaults to $TARGET)
# Env:   RATE=5000     stage 1 packets/sec. VPN drops packets above ~5000 -> missed ports.
#        SESSION=<id>  raw/ file prefix (defaults to session_id in state/session.json)

set -e
cd "$(dirname "$0")/.."

TARGET=${1:-$TARGET}
RATE=${RATE:-5000}

if [ -z "$TARGET" ]; then
    echo "[✗] No target. Usage: ./tools/scan.sh <IP|hostname>  (or export TARGET)"
    exit 1
fi

if [ -z "$SESSION" ]; then
    SESSION=$(python3 -c "import json; print(json.load(open('state/session.json')).get('session_id') or '')" 2>/dev/null || true)
fi
SESSION=${SESSION:-scan_$(date +%Y%m%d_%H%M%S)}

# Root gives the SYN scan (-sS). Without it nmap falls back to the slower, noisier connect scan (-sT).
SUDO=""
if [ "$EUID" -ne 0 ]; then
    if ! sudo -n true 2>/dev/null && [ ! -t 0 ]; then
        echo "[✗] nmap needs root and sudo wants a password, but there is no terminal to type it."
        echo "    Run 'sudo -v' first (in Claude Code: '! sudo -v'), then re-run."
        exit 1
    fi
    SUDO="sudo"
fi

mkdir -p raw
ALL="raw/${SESSION}_nmap_allports"
SVC="raw/${SESSION}_nmap_services"

echo "[*] Stage 1: all TCP ports on $TARGET (min-rate $RATE)"
$SUDO nmap -p- -Pn --open --min-rate "$RATE" -oA "$ALL" "$TARGET"

PORTS=$(grep -oP '\d+(?=/open/tcp)' "$ALL.gnmap" | sort -un | paste -sd, || true)

if [ -z "$PORTS" ]; then
    echo "[!] No open TCP ports found."
    echo "    The VPN may have dropped packets at rate $RATE. Retry slower: RATE=2000 ./tools/scan.sh $TARGET"
    exit 1
fi
echo "[+] Open ports: $PORTS"

# -Pn again: without it nmap pings first and skips a box that blocks ping as "down".
echo "[*] Stage 2: services + default scripts on $PORTS"
$SUDO nmap -sV -sC -Pn -p"$PORTS" -oA "$SVC" "$TARGET"

# Record open ports in state/session.json (state.py skips duplicates and logs to wiki/log.md).
python3 - "$SVC.xml" <<'PYEOF'
import sys
import xml.etree.ElementTree as ET

sys.path.insert(0, "tools")
import state

for port in ET.parse(sys.argv[1]).getroot().iter("port"):
    st = port.find("state")
    if st is None or st.get("state") != "open":
        continue
    svc = port.find("service")
    name = svc.get("name", "unknown") if svc is not None else "unknown"
    version = " ".join(filter(None, [svc.get("product"), svc.get("version")])) if svc is not None else ""
    state.add_port(port.get("portid"), port.get("protocol"), name, version or "unknown")
PYEOF

echo ""
echo "[✓] Raw output: $ALL.{nmap,gnmap,xml}  $SVC.{nmap,gnmap,xml}"
echo "    Next: fill the Open Ports table on the target page from $SVC.nmap"
