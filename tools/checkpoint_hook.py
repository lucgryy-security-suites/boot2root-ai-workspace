#!/usr/bin/env python3
"""
Claude Code hook: remind the agent to write an observation checkpoint.

Registered in .claude/settings.json for PostToolUse (Bash) and UserPromptSubmit.
Usage: checkpoint_hook.py <PostToolUse|UserPromptSubmit>   (hook JSON arrives on stdin, ignored)

When a session is active and PHANTOM_CHECKPOINT_MIN (default 10) minutes have passed since
the last checkpoint, prints hook JSON whose additionalContext tells Claude to write one.
Read-only, and always exits 0, so it can never break a tool call.
"""

import json
import sys
from pathlib import Path


def main():
    event = sys.argv[1] if len(sys.argv) > 1 else "PostToolUse"
    try:
        sys.stdin.read()
    except Exception:
        pass

    sys.path.insert(0, str(Path(__file__).resolve().parent))
    import state

    due, mins, n, phase = state.checkpoint_due()
    if not due:
        return

    reminder = (
        f"PHANTOM checkpoint #{n} due: {mins} min since the last observation note (phase {phase}). "
        "Before the next action run: python3 tools/state.py checkpoint "
        '"<what I did>" "<what I found>" "<what it means>" "<next>". '
        "Write for a human reader: plain full sentences, no caveman shorthand, abbreviations "
        "spelled out, facts from tool output only, cite the raw/ files as evidence."
    )
    print(json.dumps({"hookSpecificOutput": {"hookEventName": event, "additionalContext": reminder}}))


if __name__ == "__main__":
    try:
        main()
    except Exception:
        pass
    sys.exit(0)
