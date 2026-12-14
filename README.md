# hours-check

A desktop reminder to report your hours in Maconomy. Every Friday at 14:00,
and on the last day of the month, it checks the current week and tells you
whether anything is missing.

## What you'll see

| Situation | Notification |
|---|---|
| Fewer hours logged than expected | "Logged 32 of 40 hours this week" |
| All hours logged, but not submitted | "Hours logged but not submitted yet" |
| Everything submitted | "You're done - nothing to report!" |
| Maconomy session expired | "Log in to check hours of the week", with a **Log in** button |

Clicking **Log in** opens the Microsoft sign-in in your browser. Once you're
signed in, the check runs again on its own, and you get one of the other
notifications. If you dismiss it instead, nothing else happens.

## Requirements

- Linux with **systemd** (for the timer)
- **del-maco**: the CLI that talks to
  Maconomy.
- **jq**: for reading del-maco's JSON output
- **notify-send** (libnotify), plus a notification daemon that supports
  action buttons (e.g. mako). Without action support you still get the
  messages, but the **Log in** button won't show.

## Install

```bash
git clone https://github.com/ladaegolaeva/hours-check.git ~/.local/share/hours-check
~/.local/share/hours-check/install.sh
```

`install.sh` first checks that jq, notify-send, del-maco and systemctl are
installed, and stops without changing anything if one is missing. Then it
links the script into `~/.local/bin` and the service and timer into
`~/.config/systemd/user`, starts the timer and shows when it runs next.
It also tells you if del-maco isn't logged in yet. Running it again is safe.

The files are linked, not copied, so a `git pull` in that folder updates
the installed version too.

You can clone it anywhere you like; `~/.local/share` is just the usual
place on Linux for files a program needs. Don't move or delete the folder
afterwards, though: the installed links point into it. To move it, run
`uninstall.sh`, move the folder, and run `install.sh` from the new place.

## Uninstall

```bash
~/.local/share/hours-check/uninstall.sh
```

This stops the timer and removes the links. The cloned folder stays;
delete it yourself if you don't need it anymore
(`rm -rf ~/.local/share/hours-check`).

## Testing

```bash
hours-check                                   # check this week, right now
hours-check last                              # any week del-maco understands: last, W49, 2026-12-01 …
systemctl --user start hours-check.service    # run it exactly the way the timer does
journalctl --user -u hours-check.service      # see what happened when it ran
```

## How it works

1. It runs `del-maco week this --json`, which returns the week as JSON
   instead of a table so it can be read with `jq`.
2. If del-maco exits with code **4**, the session has expired. The script
   shows the **Log in** notification. If you click it and `del-maco login`
   succeeds, the script starts over (`exec "$0"`).
3. Any other error shows "Couldn't check hours".
4. **Split weeks:** when a month ends midweek, Maconomy splits the week into
   two timesheets ("parts"). The script adds up the parts, but only those
   that have already started, so on 31 December it doesn't complain about
   January days that haven't happened yet.
5. It compares the hours logged with the hours expected, and checks whether
   any timesheet is still open (not submitted).

## Schedule

From `systemd/hours-check.timer`:

```ini
OnCalendar=Fri *-*-* 14:00:00          # every Friday at 14:00
OnCalendar=Mon..Fri *-*~01 14:00:00    # the last day of the month at 14:00, if it's a weekday
Persistent=true                        # if the computer was off, run as soon as it's back on
```

`*-*~01` means "the last day of the month". You can check what a line means
with `systemd-analyze calendar "Mon..Fri *-*~01 14:00:00"`.

Note: when a month ends on a Saturday or Sunday, there's no extra month-end
reminder. The Friday one covers it.

To change the time, edit the timer and run `systemctl --user daemon-reload`.
