# PHANTOM — HTB & THM Penetration Testing Agent

> Autonomous Claude Code agent for Hack The Box **and** TryHackMe.
> Blends: **autoresearch** recursive loops + **LLM Wiki** persistent knowledge + **caveman** token efficiency.

```
┌─────────────────────────────────────────────┐
│  RECON ──► ENUM ──► EXPLOIT ──► PRIVESC     │
│    ↑                              │          │
│    └──────── REFINE LOOP ─────────┘          │
│                                              │
│  Every iteration → wiki/ compounds           │
│  Zero hallucination. Facts only.             │
└─────────────────────────────────────────────┘
```

---

## Architecture

Inspired by three projects:

| Project | What we borrowed |
|---------|-----------------|
| [autoresearch](https://github.com/karpathy/autoresearch) | `program.md` schema pattern, recursive observe→hypothesize→execute loop, fixed-budget experiments |
| [LLM Wiki](https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f) | Persistent compounding wiki, `index.md` + `log.md`, raw → wiki → schema three layers |
| [caveman](https://github.com/JuliusBrussee/caveman) | Token-efficient output, drop filler words, keep technical precision |

### Three-Layer Architecture (LLM Wiki pattern)

```
raw/                    ← Immutable tool outputs (nmap, dirsearch, etc.)
wiki/                   ← LLM-maintained knowledge base (you read this)
  index.md              ← Master catalog
  log.md                ← Append-only audit trail
  targets/              ← One page per HTB box
  rooms/                ← One page per THM room (Tasks & Answers table)
  sessions/             ← One page per session
  techniques/           ← Reusable attack patterns
  flags/                ← Captured flags
CLAUDE.md               ← Agent schema (autoresearch: program.md)
skills/                 ← Claude Code skill files
state/session.json      ← Runtime state
tools/                  ← Helper scripts
```

---

## Quick Start

### 1. Install Claude Code
```bash
npm install -g @anthropic-ai/claude-code
```

### 2. Clone this repo
```bash
git clone https://github.com/0xb4bal/phantom-htb.git
cd phantom-htb
```

### 3. Connect to the platform

**HTB** (or **THM over VPN**):
```bash
sudo openvpn your_htb.ovpn     # HTB
sudo openvpn your_thm.ovpn     # THM
```

**THM via AttackBox:** nothing to connect — the in-browser AttackBox is already on the network.
`setup.sh` skips the `tun0` check when you choose AttackBox access.

### 4. Initialize a session
```bash
chmod +x tools/setup.sh
# Usage: ./tools/setup.sh [TARGET_IP] [PLATFORM: HTB|THM] [MACHINE/ROOM_NAME]
./tools/setup.sh 10.10.11.XXX HTB blue        # HTB box
./tools/setup.sh 10.10.1.XXX  THM myroom      # THM room (offers to add <room>.thm to /etc/hosts)
```

### 5. Start Claude Code
```bash
claude
```

### 6. Kick off the agent
```
Have a look at CLAUDE.md and start Phase 1 recon on the target.
```

That's it. The agent reads CLAUDE.md, follows the recursive loop, and updates wiki/ with every finding.

---

## Skills (Slash Commands)

| Command | Phase | What it does |
|---------|-------|--------------|
| `/recon` | Phase 1 | Nmap + web/smb/ftp enum |
| `/enum` | Phase 2 | Deep per-service enumeration |
| `/exploit` | Phase 3 | Exploitation attempts |
| `/privesc` | Phase 5 | Linux/Windows privilege escalation |
| `/report` | Post-pwn | Generate full report from wiki |
| `/state` | Any | Show current session state |
| `/caveman` | Any | Toggle token-efficient output |

---

## State Tracker

```bash
# Check current state
python3 tools/state.py status

# Set platform (HTB, or THM with access mode)
python3 tools/state.py platform HTB
python3 tools/state.py platform THM attackbox

# Update phase
python3 tools/state.py phase EXPLOIT

# Log a finding
python3 tools/state.py port 80 tcp http "Apache 2.4.38"
python3 tools/state.py cred ssh admin password123 "dirsearch found /admin"
python3 tools/state.py flag user "abc123def456..."

# THM: record a task answer (flags/answers are not just user/root)
python3 tools/state.py answer 3 "What is the flag?" "THM{...}" web
python3 tools/state.py flag web "THM{...}"

# Observation checkpoint (the agent writes one every 10 min; a hook reminds it)
python3 tools/state.py checkpoint "<what I did>" "<what I found>" "<what it means>" "<next>"
python3 tools/state.py checkpoint-due      # is one due?
```

### Observation Checkpoints

Every 10 minutes of testing, the agent writes a plain-English note: what it did, what it found,
what that means, and what it will do next. A Claude Code hook (`.claude/settings.json`) reminds
it when one is due. Read them top to bottom in the session page,
`wiki/sessions/<session>.md` → **Observation Checkpoints**, for a timeline of the session.
Change the interval with `PHANTOM_CHECKPOINT_MIN` (default 10).

---

## Recursive Loop (autoresearch-style)

The agent runs this loop autonomously. It never skips steps.

```
ITERATION N:
  1. OBSERVE    → Read last tool output + wiki state
  2. HYPOTHESIZE → 3 ranked attack vectors  
  3. PLAN       → Select highest probability → exact command
  4. EXECUTE    → Run tool → save to raw/
  5. REFINE     → 
     if null/error → update wiki → loop to OBSERVE
     if finding   → update wiki → escalate phase
```

---

## Wiki as Knowledge Base

The wiki compounds across machines. Techniques learned on machine A apply to machine B.

```
Machine A: Discovered LFI→log poisoning pattern
           → wiki/techniques/lfi-log-poison.md created

Machine B: Sees similar web stack
           → Agent reads wiki/techniques/ → tries LFI first
```

This is the core of the LLM Wiki pattern: **knowledge accumulates, not re-derived**.

---

## Token Efficiency

Caveman mode ON by default. Responses like:

```
Ports: 22,80,443
HTTP: Apache 2.4.38. Running dirsearch.
SSH: OpenSSH 8.2. No known RCE. Low priority.
Next: web enum, check /robots.txt, /admin
```

Not:
```
"I would recommend that we consider running dirsearch against the web 
server on port 80 to enumerate any hidden directories that might be 
present on the target system..."
```

---

## Contributing Techniques

When you pwn a machine, add the technique:
```bash
# Example:
cat > wiki/techniques/ssti-jinja2.md << 'EOF'
# Technique: SSTI Jinja2 RCE
Tags: ssti, jinja2, python, rce
Payload: {{7*'7'}} → 7777777 (confirmed Jinja2)
RCE: {{config.__class__.__init__.__globals__['os'].popen('id').read()}}
EOF
```

---

## File Structure

```
phantom-htb/
├── .claude/settings.json   ← Claude Code hooks (checkpoint reminder)
├── CLAUDE.md               ← Agent brain (read this first in Claude Code)
├── README.md               ← This file
├── skills/
│   ├── recon.md            ← Phase 1 instructions
│   ├── enum.md             ← Phase 2 per-service enumeration
│   ├── exploit.md          ← Phase 3 instructions  
│   ├── privesc.md          ← Phase 5 privilege escalation
│   └── report.md           ← Report generation
├── wiki/
│   ├── index.md            ← Master catalog (LLM-maintained)
│   ├── log.md              ← Audit trail
│   ├── targets/            
│   │   └── TEMPLATE.md     ← Copy for each HTB box
│   ├── rooms/
│   │   └── TEMPLATE.md     ← Copy for each THM room (Tasks & Answers)
│   ├── sessions/
│   │   └── TEMPLATE.md     ← Copy for each session
│   └── techniques/
│       ├── port-scanning.md
│       ├── web-enum.md
│       └── privesc-linux.md
├── state/
│   └── session.json        ← Runtime state
├── tools/
│   ├── setup.sh            ← Initialize session
│   ├── scan.sh             ← Two-stage nmap (-p- sweep → -sV -sC on open ports)
│   ├── checkpoint_hook.py  ← Reminds the agent to write a checkpoint every 10 min
│   └── state.py            ← State manager CLI
└── raw/                    ← Tool outputs go here
```

---

## Ethics

This agent is for authorized HTB boxes and THM rooms only.
Never use against systems you don't have explicit permission to test.
All actions are logged in wiki/log.md for accountability.
