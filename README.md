# 🚦 Claude Traffic Light

> A floating desktop widget that shows Claude Code's real-time working status — like a traffic light for your AI assistant.

![macOS](https://img.shields.io/badge/platform-macOS-lightgrey)
![Swift](https://img.shields.io/badge/swift-6.3-orange)
![License](https://img.shields.io/badge/license-MIT-green)

## What it does

A small, always-on-top traffic light that sits in the corner of your screen and reflects what Claude Code is doing:

| Light | State | Meaning |
|-------|-------|---------|
| 🟢 Green | Idle | Claude is waiting for your next message |
| 🟡💭 Yellow (pulsing) | Working | Claude is running tools, reading files, writing code |
| 🔴 Red | Blocked | Claude needs your approval or input (AskUserQuestion) |

The light changes **automatically** via Claude Code hooks — no manual control needed.

## Demo

```
Normal flow:
  🟢 "Hey Claude, refactor this file"
  🟡💭 (Claude reads files, makes edits...)
  🟢 "Done! Here's the refactored code."

Approval flow:
  🟢 "Deploy to production?"
  🟡💭 (Claude checks deployment status...)
  🔴 "This will affect 500 users. Proceed?"  ← needs your OK
  🟢 (After you approve, work done)
```

## Installation

### Prerequisites

- macOS (Apple Silicon or Intel)
- Xcode Command Line Tools (`xcode-select --install`)
- Claude Code (for hook integration)

### Quick Install

```bash
git clone https://github.com/YOUR_USERNAME/claude-traffic-light.git
cd claude-traffic-light
make install
```

This compiles the Swift app and installs everything to `~/.claude/traffic-light/`.

### Hook Setup (Automatic Mode)

Add to your `~/.claude/settings.json`:

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "",
        "hooks": [
          {
            "type": "command",
            "command": "python3 ~/.claude/traffic-light/hook.py"
          }
        ]
      }
    ],
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "python3 ~/.claude/traffic-light/hook.py --stop"
          }
        ]
      }
    ]
  }
}
```

### Start the Widget

```bash
~/.claude/traffic-light/traffic-light &
```

Or add it to your shell profile for auto-start:

```bash
# ~/.zshrc
~/.claude/traffic-light/traffic-light &
```

## Manual Control

You can also control the light manually:

```bash
python3 ~/.claude/traffic-light/ctl green     # Ready / idle
python3 ~/.claude/traffic-light/ctl yellow    # Attention
python3 ~/.claude/traffic-light/ctl red       # Blocked / error
python3 ~/.claude/traffic-light/ctl thinking  # Working (pulsing)
python3 ~/.claude/traffic-light/ctl off       # Turn off
python3 ~/.claude/traffic-light/ctl status    # Check state
python3 ~/.claude/traffic-light/ctl quit      # Close widget
```

## How It Works

```
┌─────────────────────────────────────────────┐
│  Claude Code                                │
│  ┌──────────┐    hook stdin (JSON)          │
│  │  Hook    │───▶────────────────────┐       │
│  │  System  │                        │       │
│  └──────────┘                        ▼       │
│                           ┌─────────────────┐│
│  PreToolUse ───────────▶  │   hook.py       ││
│  Stop ───────▶            │   reads tool    ││
│                           │   name, decides ││
│                           │   state         ││
│                           └────────┬────────┘│
│                                    │         │
│                           HTTP GET │         │
│                                    ▼         │
│                    ┌───────────────────────┐  │
│                    │  traffic-light.app    │  │
│                    │  (Swift + AppKit)     │  │
│                    │  Floating NSPanel     │  │
│                    │  Port 19876           │  │
│                    └───────────────────────┘  │
└─────────────────────────────────────────────┘
```

- **TrafficLight.swift** — Native macOS floating panel with AppKit
- **hook.py** — Reads Claude Code hook JSON from stdin, calls the widget's HTTP API
- **ctl** — CLI for manual control

## Project Structure

```
claude-traffic-light/
├── Sources/
│   └── TrafficLight.swift    # Native macOS app
├── scripts/
│   ├── ctl                   # CLI controller
│   └── hook.py               # Claude Code hook handler
├── Makefile
├── LICENSE
└── README.md
```

## License

MIT — see [LICENSE](LICENSE)
