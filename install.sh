#!/usr/bin/env bash
# Install dtmc: symlink the CLI and schedule it to run twice daily.
#   macOS  -> launchd  (09:00 + 21:00)
#   Linux  -> cron     (09:00 + 21:00)
set -euo pipefail
REPO="$(cd "$(dirname "$0")" && pwd)"
BIN="$HOME/.local/bin"
mkdir -p "$BIN"
ln -sf "$REPO/bin/dtmc" "$BIN/dtmc"
chmod +x "$REPO/bin/dtmc" "$REPO/bin/dtmc-render"
echo "linked $BIN/dtmc"

# seed a config the user can edit
CFG="$HOME/.config/dtmc/config"
if [ ! -f "$CFG" ]; then
  mkdir -p "$(dirname "$CFG")"
  cat > "$CFG" <<EOF
# dtmc config
DTMC="\$HOME/.dtmc/data"   # where the archive lives
DTMC_HOSTS=""                       # remote ssh aliases, e.g. "pc spark"
EOF
  echo "wrote default config: $CFG"
fi

case "$(uname -s)" in
  Darwin)
    PL="$HOME/Library/LaunchAgents/com.dtmc.sync.plist"
    cat > "$PL" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>com.dtmc.sync</string>
  <key>ProgramArguments</key><array><string>$BIN/dtmc</string><string>sync</string></array>
  <key>StartCalendarInterval</key><array>
    <dict><key>Hour</key><integer>9</integer><key>Minute</key><integer>0</integer></dict>
    <dict><key>Hour</key><integer>21</integer><key>Minute</key><integer>0</integer></dict>
  </array>
</dict></plist>
EOF
    launchctl unload "$PL" 2>/dev/null || true
    launchctl load "$PL"
    echo "scheduled via launchd (09:00 & 21:00)"
    ;;
  Linux)
    LINE="0 9,21 * * * $BIN/dtmc sync >/dev/null 2>&1"
    ( crontab -l 2>/dev/null | grep -v 'dtmc sync'; echo "$LINE" ) | crontab -
    echo "scheduled via cron (09:00 & 21:00)"
    ;;
  *) echo "Unknown OS — schedule '$BIN/dtmc sync' yourself." ;;
esac

echo
echo "Done. Run once now:  dtmc sync"
echo "Edit hosts/archive:  $CFG"
echo
echo "Recommended: stop Claude deleting transcripts between syncs —"
echo "  add  \"cleanupPeriodDays\": 999999  to ~/.claude/settings.json"
