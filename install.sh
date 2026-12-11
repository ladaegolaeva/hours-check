#!/usr/bin/env bash
# install.sh — install hours-check: link the script and systemd units, start the timer

# Go to the folder this script is in, so it works from anywhere.
# (dirname "$0" = the folder part of the script's path; you know $0 from exec "$0")
cd "$(dirname "$0")" || exit 1
repo=$PWD

# --- 1. check requirements, change nothing yet ---
missing=""

if ! command -v jq > /dev/null; then missing="$missing jq"; fi
if ! command -v notify-send > /dev/null; then missing="$missing notify-send"; fi
if ! command -v del-maco > /dev/null; then missing="$missing del-maco"; fi
if ! command -v systemctl > /dev/null; then missing="$missing systemctl"; fi

if [ -n "$missing" ]; then echo "Missing:$missing. Install them and run ./install.sh again."; exit 1; fi

mkdir -p ~/.local/bin
mkdir -p ~/.config/systemd/user

ln -sfn "$repo/hours-check" ~/.local/bin/hours-check
ln -sfn "$repo/systemd/hours-check.service" ~/.config/systemd/user/
ln -sfn "$repo/systemd/hours-check.timer" ~/.config/systemd/user/

systemctl --user daemon-reload
systemctl --user enable --now hours-check.timer

if ! del-maco whoami > /dev/null 2>&1; then echo "Note: del-maco isn't logged in yet. Run: del-maco login"; fi
systemctl --user list-timers hours-check.timer
