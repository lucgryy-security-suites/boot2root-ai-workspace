# Technique: Port Scanning (Two-Stage Nmap)

> Category: Recon | Tags: nmap, ports, tcp, udp
> Source: User methodology, HTB/THM experience

---

## Default: Two-Stage TCP Scan

```bash
./tools/scan.sh $TARGET              # does both stages, saves to raw/, records ports in state
```

Manual:
```bash
# Stage 1 — sweep all 65535 ports, fast
sudo nmap -p- -Pn --open --min-rate 5000 -oA raw/${SESSION}_nmap_allports $TARGET

# Pull open ports → "22,80,8080"
ports=$(grep -oP '\d+(?=/open/tcp)' raw/${SESSION}_nmap_allports.gnmap | sort -un | paste -sd,)

# Stage 2 — versions + default scripts on open ports only
sudo nmap -sV -sC -Pn -p"$ports" -oA raw/${SESSION}_nmap_services $TARGET
```

Why two stages: `-sV -sC` on all ports is slow. Sweep first, fingerprint only what is open.
Covers high ports a top-1000 scan misses.

---

## Rules

| Rule | Why |
|------|-----|
| `-Pn` on every scan, stage 2 included | Boxes (Windows especially) block ping. Without `-Pn` nmap reports "host seems down" and scans nothing. |
| `sudo` on every scan | Root = SYN scan (`-sS`). No root → nmap falls back to connect scan (`-sT`): slower, noisier. |
| `--min-rate` 3000–5000 | VPN drops packets at higher rates. Dropped probes = ports silently missed. |
| `-oA raw/...` | Keeps `.nmap` (read), `.gnmap` (grep), `.xml` (parse). raw/ is never modified. |

In Claude Code: Bash tool cannot type a sudo password. Run `! sudo -v` first.

---

## Thin Results?

1. Re-run stage 1 slower: `RATE=2000 ./tools/scan.sh $TARGET`
2. Check UDP — SNMP (161), TFTP (69), IPMI (623) can be the way in:
   ```bash
   sudo nmap -sU --top-ports 100 -Pn $TARGET
   ```

---

## Related Pages

- [[privesc-linux]] — after foothold
- [[web-enum]] — next step when 80/443/8080 open
