# Skill: /recon — Phase 1 Reconnaissance

## Trigger
User types `/recon` or agent enters Phase 1.

## What This Skill Does
Runs systematic reconnaissance against HTB target.
Token-efficient output. Wiki-updated after each tool.

---

## Pre-flight Check

```bash
# Verify connectivity
ip a show tun0 | grep inet   # HTB / THM-VPN; skip on THM AttackBox
ping -c 1 $TARGET            # no reply is OK: many boxes block ping, scans use -Pn

# Check tools available
which nmap dirsearch ffuf nikto enum4linux smbclient

# nmap runs under sudo. Bash tool cannot type a password:
sudo -n true && echo "sudo OK"
```

If tun0 not up: tell user to connect VPN. Stop. (Exception: `PLATFORM=THM` + AttackBox — tun0
check is skipped; AttackBox is already on the network.)
If TARGET not set: ask for IP. Stop.
If `sudo -n true` fails (and not root): tell user to run `! sudo -v`. Stop until done.

### THM hostname (if PLATFORM=THM)
Rooms often serve content on a `.thm` vhost. Add it before web enum:
```bash
echo "$TARGET ${MACHINE_NAME,,}.thm" | sudo tee -a /etc/hosts
# Then enumerate BOTH $TARGET and the hostname (vhost routing differs).
```

---

## Steps 1–2 in one command

```bash
./tools/scan.sh $TARGET              # slower: RATE=2000 ./tools/scan.sh $TARGET
```

Runs Step 1 + Step 2 below, saves `raw/${SESSION}_nmap_{allports,services}.{nmap,gnmap,xml}`,
records each open port via `state.py port`. Manual equivalent below.

## Step 1: All-Port Sweep

```bash
sudo nmap -p- -Pn --open --min-rate 5000 -oA raw/${SESSION}_nmap_allports $TARGET
ports=$(grep -oP '\d+(?=/open/tcp)' raw/${SESSION}_nmap_allports.gnmap | sort -un | paste -sd,)
```

Rules:
- `-Pn` always. Box may block ping; without it nmap calls host down and skips it.
- `sudo` always. Root = SYN scan. No root → slower, noisier connect scan.
- `--min-rate` 3000–5000. Higher drops packets over VPN → missed ports.
  No ports, or result looks thin → re-run at `--min-rate 2000` before trusting it.

## Step 2: Service Scan on Open Ports

```bash
sudo nmap -sV -sC -Pn -p"$ports" -oA raw/${SESSION}_nmap_services $TARGET
```

Parse `raw/${SESSION}_nmap_services.nmap`:
- Extract: open ports, services, versions, scripts output
- Write to: `wiki/targets/${TARGET_NAME}.md` → Open Ports table
- State: `python3 tools/state.py port <port> tcp <service> "<version>"` (scan.sh does this already)
- Log: `wiki/log.md` → `## [TIMESTAMP] recon | nmap two-stage scan`

## Step 3: Service-Specific Enum

For each open port found in Step 2:

### HTTP/HTTPS (80, 443, 8080, 8443)
```bash
dirsearch -u http://$TARGET -o raw/${SESSION}_dirsearch.txt --format plain
curl -s -I http://$TARGET   # grab headers
nikto -h http://$TARGET -o raw/${SESSION}_nikto.txt
# Deeper web method: wiki/techniques/web-enum.md
```

### SMB (445, 139)
```bash
enum4linux -a $TARGET | tee raw/${SESSION}_enum4linux.txt
smbclient -L \\$TARGET -N
sudo nmap -Pn --script 'smb-vuln*' -p 445 $TARGET
```

### FTP (21)
```bash
ftp $TARGET  # try anonymous:anonymous
sudo nmap -Pn --script ftp-anon,ftp-bounce -p 21 $TARGET
```

### SSH (22)
```bash
sudo nmap -Pn --script ssh-auth-methods,ssh-hostkey -p 22 $TARGET
# Note version for CVE lookup
```

### SMTP (25, 587)
```bash
sudo nmap -Pn --script smtp-enum-users,smtp-commands -p 25 $TARGET
```

---

## Output: Wiki Update Template

After completing Steps 1-3, update wiki:

```markdown
# Target: MACHINE_NAME (TARGET_IP)
> Status: ENUM_PENDING

## Open Ports
| Port | Protocol | Service | Version |
|------|----------|---------|---------|
| 22   | tcp      | ssh     | OpenSSH 7.9 |
| 80   | tcp      | http    | Apache 2.4.38 |
...
```

---

## Response Format (Caveman Mode)

```
Ports open: 22(ssh), 80(http), 445(smb)
SSH: OpenSSH 7.9 — check CVE-2023-38408
HTTP: Apache 2.4.38 — running web enum
SMB: anonymous enabled — enum4linux running
Next: web recon + smb shares
```
