#!/usr/bin/env bash
# Install claude-lake: symlink the CLI and schedule it to run twice daily.
#   macOS  -> launchd  (09:00 + 21:00)
#   Linux  -> cron     (09:00 + 21:00)
set -euo pipefail
REPO="$(cd "$(dirname "$0")" && pwd)"
BIN="$HOME/.local/bin"
mkdir -p "$BIN"
ln -sf "$REPO/bin/claude-lake" "$BIN/claude-lake"
chmod +x "$REPO/bin/claude-lake" "$REPO/bin/claude-lake-render"
echo "linked $BIN/claude-lake"

# seed a config the user can edit
CFG="$HOME/.config/claude-lake/config"
if [ ! -f "$CFG" ]; then
  mkdir -p "$(dirname "$CFG")"
  cat > "$CFG" <<EOF
# claude-lake config
CLAUDE_LAKE="\$HOME/.claude-lake/data"   # where the archive lives
CLAUDE_LAKE_HOSTS=""                       # remote ssh aliases, e.g. "pc spark"
EOF
  echo "wrote default config: $CFG"
fi

case "$(uname -s)" in
  Darwin)
    PL="$HOME/Library/LaunchAgents/com.claude-lake.sync.plist"
    cat > "$PL" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>com.claude-lake.sync</string>
  <key>ProgramArguments</key><array><string>$BIN/claude-lake</string><string>sync</string></array>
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
    LINE="0 9,21 * * * $BIN/claude-lake sync >/dev/null 2>&1"
    ( crontab -l 2>/dev/null | grep -v 'claude-lake sync'; echo "$LINE" ) | crontab -
    echo "scheduled via cron (09:00 & 21:00)"
    ;;
  *) echo "Unknown OS — schedule '$BIN/claude-lake sync' yourself." ;;
esac

echo
echo "Done. Run once now:  claude-lake sync"
echo "Edit hosts/archive:  $CFG"
echo
echo "Recommended: stop Claude deleting transcripts between syncs —"
echo "  add  \"cleanupPeriodDays\": 999999  to ~/.claude/settings.json"
