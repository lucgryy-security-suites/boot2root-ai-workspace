# Skill: /report — Generate Pentest Report

## Trigger
User types `/report` after machine is fully compromised.

## What This Skill Does
Reads entire wiki for current target.
Synthesizes into structured markdown report.
Files report back into wiki (queries compound as wiki pages).

---

## Report Template

```markdown
# Penetration Test Report: MACHINE_NAME

**Date:** YYYY-MM-DD
**Tester:** PHANTOM (Claude Code HTB/THM Agent)
**Platform:** HTB / THM
**Target:** IP_ADDRESS (hostname.thm if THM)
**Difficulty:** EASY/MED/HARD
**Result:** USER ✓ | ROOT ✓

---

## Executive Summary

MACHINE_NAME is a DIFFICULTY Linux/Windows box involving BRIEF_ATTACK_CHAIN.
Initial access via INITIAL_VECTOR. Privilege escalation via PRIVESC_VECTOR.

---

## Attack Chain

```
[Recon] → [Service/Vuln] → [Initial Access] → [PrivEsc] → [Root]
   ↓              ↓               ↓               ↓           ↓
 nmap        VERSION/CVE      EXPLOIT       TECHNIQUE    root.txt
```

---

## Findings

### Finding 1: VULNERABILITY_NAME
- **Severity:** Critical/High/Medium/Low
- **Service:** PORT/SERVICE
- **Description:** What the vulnerability is
- **Evidence:** Tool output / screenshot path
- **Exploitation:** How it was exploited

### Finding 2: ...

---

## Flags

| Flag | Value | Location |
|------|-------|----------|
| User | `HASH` | /home/USER/user.txt |
| Root | `HASH` | /root/root.txt |

## Task Answers (THM only)

Omit this section for HTB boxes. For THM rooms, list each solved task.

| Task | Question | Answer |
|------|----------|--------|
| 1 | What is ... | `answer` |
| 2 | ... | `THM{...}` |

---

## Tools Used

| Tool | Purpose | Command |
|------|---------|---------|
| nmap | Port scan | `nmap -p- -Pn --min-rate 5000` → `nmap -sV -sC -Pn -p<open ports>` |
| dirsearch | Web enum | `dirsearch -u http://TARGET ...` |
| ... | ... | ... |

---

## Remediation

1. **VULN_1:** Patch to version X.Y.Z / disable service / restrict permissions
2. **VULN_2:** ...

---

## Lessons Learned / Techniques

Cross-reference: [[techniques/TECHNIQUE]] — filed for future use.
```

---

## Post-Report Wiki Operations

After generating report:
1. Add row to `wiki/index.md` → Targets table
2. Add row to `wiki/index.md` → Flags Captured table
3. Check if any new techniques discovered → create `wiki/techniques/NEW.md`
4. Append to `wiki/log.md` → report generated entry
5. Update `state/session.json` → phase = COMPLETE

---

## Caveman Report Mode

For quick personal notes (not formal report):
```
MACHINE: TargetName
USER: found via LFI→logpoison→RCE
ROOT: sudo -l showed /usr/bin/vim NOPASSWD → vim GTFOBin
FLAGS: user=abc123 root=xyz789
TECHNIQUES: LFI log poison, GTFOBins sudo bypass
```
