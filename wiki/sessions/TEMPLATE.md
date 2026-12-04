# Session: SESSION_ID

> Target: [MACHINE_NAME](../targets/MACHINE_NAME.md)
> Date: YYYY-MM-DD
> Duration: HH:MM
> Outcome: IN_PROGRESS

---

## Loop Iterations

### Iteration 1 — Phase: RECON

**Observe:** Fresh target, no prior data.

**Hypotheses:**
1. Web service running → directory bruteforce viable [HIGH]
2. SSH exposed → version-based vuln or weak creds [MED]
3. SMB exposed → anonymous share or EternalBlue [LOW]

**Plan:** Two-stage nmap: all-port sweep, then service scan on open ports only.

**Command:**
```bash
./tools/scan.sh TARGET
# Stage 1: sudo nmap -p- -Pn --open --min-rate 5000 -oA raw/SESSION_ID_nmap_allports TARGET
# Stage 2: sudo nmap -sV -sC -Pn -p<open ports> -oA raw/SESSION_ID_nmap_services TARGET
```

**Raw Output:** → `../../raw/SESSION_ID_nmap_allports.*`, `../../raw/SESSION_ID_nmap_services.*`

**Result:** _Pending_

**Wiki Update:** Will update `targets/MACHINE_NAME.md` with open ports.

---

### Iteration 2 — Phase: ENUM
_Pending next iteration_

---

## Key Findings

- _None yet_

## Blockers / Dead Ends

- _None yet_

## Observation Checkpoints (every 10 min)

> Plain-English notes written every 10 minutes; read top to bottom for the session timeline.
> Added by `python3 tools/state.py checkpoint "<what I did>" "<what I found>" "<what it means>" "<next>"`.
