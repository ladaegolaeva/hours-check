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
- [**del-maco**](TODO: link or where to get it): the CLI that talks to
  Maconomy. Sign in once first: `del-maco login --url https://<company>-maconomy.deltekfirst.com`
- **jq**: for reading del-maco's JSON output
- **notify-send** (libnotify), plus a notification daemon that supports
  action buttons (e.g. mako). Without action support you still get the
  messages, but the **Log in** button won't show.

## Install

```bash
git clone https://github.com/ladaegolaeva/hours-check.git ~/Projects/hours-check
cd ~/Projects/hours-check

# 1. the script, somewhere on your PATH
mkdir -p ~/.local/bin
ln -s "$PWD/hours-check" ~/.local/bin/hours-check

# 2. the systemd service and timer
mkdir -p ~/.config/systemd/user
ln -s "$PWD/systemd/hours-check.service" ~/.config/systemd/user/
ln -s "$PWD/systemd/hours-check.timer" ~/.config/systemd/user/

# 3. let systemd find them, and start the timer
systemctl --user daemon-reload
systemctl --user enable --now hours-check.timer

# 4. check that it's scheduled
systemctl --user list-timers hours-check.timer
```

The `ln -s` lines create links instead of copies, so a `git pull` updates
the installed version too. You can use `cp` instead if you'd rather keep
your own copy.

The service runs the script from `~/.local/bin/hours-check` (see
`ExecStart` in `systemd/hours-check.service`). If you put it somewhere
else, change that line.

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
