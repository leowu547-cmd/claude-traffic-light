#!/usr/bin/env python3
"""
Smart traffic light hook — reads hook JSON from stdin, sets the right state.
- AskUserQuestion → red (needs user)
- Any other tool → thinking (working)
- Called from Stop hook with --stop flag → green (idle)
"""

import sys
import json
import urllib.request

PORT = 19876


def set_light(state):
    try:
        urllib.request.urlopen(f"http://127.0.0.1:{PORT}/{state}", timeout=1)
    except Exception:
        pass  # Widget not running, ignore


def main():
    args = sys.argv[1:]

    # Stop hook mode
    if "--stop" in args:
        set_light("green")
        return

    # Read hook input from stdin
    try:
        raw = sys.stdin.read()
        if raw.strip():
            data = json.loads(raw)
            tool_name = data.get("tool_name", "") or data.get("tool", "") or ""
        else:
            tool_name = ""
    except (json.JSONDecodeError, Exception):
        tool_name = ""

    if tool_name == "AskUserQuestion":
        set_light("red")
    elif tool_name:
        set_light("thinking")


if __name__ == "__main__":
    main()
