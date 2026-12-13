#!/bin/bash
# Appends today's DMG download counters (versioned + fixed-name DMG summed) of every public release
# of ChanOJ/SleepSteward to a CSV history. Other assets (.sha256, appcast, ...) are not counted.
#
#   scripts/record-download-counts.sh             record once per day (skips if today is already there)
#   scripts/record-download-counts.sh --force     record again even if today is already there
#   scripts/record-download-counts.sh --install   install and start a daily launchd agent (this Mac)
#   scripts/record-download-counts.sh --uninstall remove the agent (the CSV is kept)
#
# History: ~/Library/Application Support/SleepSteward-downloads/history.csv
#   columns: date (local, ISO), tag, prerelease (true/false), dmg_downloads
# The counters are raw: they include our own downloads and bots (see docs/download-counts.md).
# The launchd agent runs daily at 12:00 and, if the Mac was asleep then, once it wakes up.
set -euo pipefail

REPO="ChanOJ/SleepSteward"
LABEL="io.github.chanoj.sleepsteward.download-counts"
DIR="$HOME/Library/Application Support/SleepSteward-downloads"
CSV="$DIR/history.csv"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
SELF="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$(basename "${BASH_SOURCE[0]}")"
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:$PATH"

install_agent() {
  mkdir -p "$DIR" "$HOME/Library/LaunchAgents"
  cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key><array><string>/bin/bash</string><string>$SELF</string></array>
  <key>StartCalendarInterval</key><dict><key>Hour</key><integer>12</integer><key>Minute</key><integer>0</integer></dict>
  <key>RunAtLoad</key><true/>
  <key>StandardOutPath</key><string>$DIR/agent.log</string>
  <key>StandardErrorPath</key><string>$DIR/agent.log</string>
</dict>
</plist>
EOF
  launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
  launchctl bootstrap "gui/$(id -u)" "$PLIST"
  echo "installed: $PLIST"
}

case "${1:-}" in
  --install) install_agent; exit 0 ;;
  --uninstall)
    launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
    rm -f "$PLIST"; echo "removed the agent; history kept in $CSV"; exit 0 ;;
  --force|"") ;;
  *) echo "unknown option: $1" >&2; exit 2 ;;
esac

mkdir -p "$DIR"
today="$(date +%F)"
if [ "${1:-}" != "--force" ] && [ -f "$CSV" ] && grep -q "^$today," "$CSV"; then
  echo "already recorded for $today"; exit 0
fi

# After a wake-up the network may not be back yet: retry for about two minutes.
rows=""
for attempt in 1 2 3 4 5 6; do
  if rows="$(gh api "repos/$REPO/releases" --paginate --jq '.[] | select(.draft | not) |
      [.tag_name, (.prerelease | tostring),
       ([.assets[] | select(.name | endswith(".dmg")) | .download_count] | add // 0)] | @csv' 2>&1)" \
     && [ -n "$rows" ]; then
    break
  fi
  rows=""
  echo "attempt $attempt failed, retrying in 25 s" >&2
  sleep 25
done
[ -n "$rows" ] || { echo "could not read the releases of $REPO" >&2; exit 1; }

[ -f "$CSV" ] || echo "date,tag,prerelease,dmg_downloads" > "$CSV"
# @csv quotes strings and leaves booleans-as-strings quoted: strip the quotes, one line per release.
echo "$rows" | tr -d '"' | sed "s/^/$today,/" >> "$CSV"
echo "recorded $(echo "$rows" | wc -l | tr -d ' ') releases for $today in $CSV"
