# Dash

A lightweight macOS menu bar app for tracking GitHub pull requests. No Xcode required.

![screenshot](screenshot.jpg)

## Prerequisites

- **macOS 14+** (Sonoma or later)
- **Xcode Command Line Tools** — `xcode-select --install`
- **GitHub CLI** — `brew install gh`

## Setup

```bash
# Authenticate with GitHub (if you haven't already)
gh auth login

# Clone and build
git clone <repo-url> && cd GitHubDash
./bundle.sh

# Run
open GitHubDash.app
```

To install permanently:

```bash
cp -r GitHubDash.app /Applications/
```

## Usage

Click the pull request icon (⤓) in your menu bar.

- **AUTHORED** — your open PRs
- **REVIEWING** — PRs where your review is requested
- **Unread indicators** — blue dot + accent bar on PRs with new comments
- **Click a PR** — opens directly to the first unread comment in your browser
- **READ ALL** — marks everything as read
- **Settings** (gear icon) — filter to specific repos, switch light/dark theme

Data refreshes every 60 seconds.

## Configuration

All settings persist to `~/Library/Application Support/GitHubDash/`:

- `settings.json` — repo filters, theme preference
- `read_state.json` — read/unread tracking (auto-prunes after 30 days)

## Development

```bash
# Build and run (debug)
swift build && .build/debug/GitHubDash

# Build release .app bundle
./bundle.sh
```

## Troubleshooting

| Error | Fix |
|-------|-----|
| "gh CLI not found" | `brew install gh` then restart the app |
| "Not authenticated" | `gh auth login` then restart the app |
| No PRs showing | Check repo filter in settings (gear icon) |
| App won't open (unidentified developer) | Right-click the .app → Open |
