#!/usr/bin/env bash
# uninstall.sh — stop the hours-check timer and remove the links install.sh made

systemctl --user disable --now hours-check.timer 2>/dev/null

# Only remove links, never real files someone put there themselves
for f in ~/.local/bin/hours-check \
         ~/.config/systemd/user/hours-check.service \
         ~/.config/systemd/user/hours-check.timer; do
  if [ -L "$f" ]; then rm "$f"; echo "Removed $f"; fi
done

systemctl --user daemon-reload
echo "hours-check is uninstalled. The folder $(cd "$(dirname "$0")" && pwd) is still there."
