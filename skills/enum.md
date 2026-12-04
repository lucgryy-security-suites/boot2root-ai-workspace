# Skill: /enum — Phase 2 Enumeration

## Trigger
User types `/enum`, or recon (Phase 1) is done and ports are recorded.

## Prerequisites
- `wiki/targets/<name>.md` (HTB) or `wiki/rooms/<name>.md` (THM) has the Open Ports table filled
- `state/session.json` phase is RECON or ENUM

> THM note: rooms often serve on a `.thm` vhost. Enumerate the IP **and** the hostname.

---

## What This Skill Does
Takes the open ports from Phase 1 and digs into each service until you have an
attack surface map and at least one HIGH-rated hypothesis. Caveman output. Wiki
updated after each tool.

Move state in first: `python3 tools/state.py phase ENUM`

---

## Per-Service Dispatch

Pick the block for each open port. Save every output to `raw/`. Record findings
with `state.py` (`cred`, `vuln`) as they appear.

### HTTP/HTTPS (80, 443, 8080, 8443) — usually the way in
Full method: [[web-enum]] (`wiki/techniques/web-enum.md`).
```bash
curl -s -I http://$TARGET                       # headers, redirects → hostname?
whatweb http://$TARGET
dirsearch -u http://$TARGET -o raw/${SESSION}_dirsearch.txt --format plain
nikto -h http://$TARGET -o raw/${SESSION}_nikto.txt
```
- Redirect to a hostname → add to `/etc/hosts`, re-run against both.
- CMS found → `wpscan` / `droopescan`. Custom app → note params for SQLi/LFI/SSTI.

### SMB (445, 139)
```bash
enum4linux -a $TARGET | tee raw/${SESSION}_enum4linux.txt
smbclient -L //$TARGET -N                        # list shares, null session
sudo nmap -Pn --script 'smb-vuln*' -p445 $TARGET
```
- Readable share → pull files, grep for creds/configs.

### FTP (21)
```bash
ftp $TARGET            # anonymous : anonymous
sudo nmap -Pn --script ftp-anon,ftp-bounce -p21 $TARGET
```
- Anonymous write + HTTP running → candidate webshell drop.

### SSH (22)
```bash
sudo nmap -Pn --script ssh-auth-methods,ssh-hostkey -p22 $TARGET
```
- Note version only (CVE lookup). Rarely the way in without creds.

### SMTP (25, 587)
```bash
sudo nmap -Pn --script smtp-enum-users,smtp-commands -p25 $TARGET
```
- Valid users → spray later.

### Other / unknown service
```bash
searchsploit <product> <version>
nc -nv $TARGET <port>                            # banner, poke it
```

---

## CVE Lookup (every versioned service)
```bash
searchsploit <product> <version>
```
Confirmed exploit path → `python3 tools/state.py vuln "<name>" <service> <sev> "<notes>"`

---

## Exit Criteria → Phase 3
Before `/exploit`:
- Target page Attack Surface Map filled (ports, web services, creds).
- At least one hypothesis rated HIGH.

Then: `python3 tools/state.py phase EXPLOIT`

---

## Response Format (Caveman Mode)
```
80/http: Apache 2.4.41, PHP. dirsearch → /admin (login), /backup (dir listing).
445/smb: null session OK. share 'data' readable → configs pulled.
Hypotheses: admin panel default creds [HIGH]; SMB config leak [MED]; SSH CVE [LOW].
Next: try admin:admin on /admin.
```
