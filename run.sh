#!/usr/bin/env bash
# Usage: ./run.sh [count] [left_pct]   (defaults: run until Ctrl+C, 15% left; count 0 = forever)
# Env:   SESSION_MINUTES=5-20   length of one swiping session (minutes, "N" or "A-B")
#        BREAK_MINUTES=10-40    break between sessions; 0 = never take breaks
#        DEVELOPMENT_TEAM=<id>  your Apple signing team (required; can also live in .env.local)
#        DEVELOPER_DIR=<path>   use a non-default Xcode
set -euo pipefail

COUNT="${1:-0}"
if ! [[ "$COUNT" =~ ^[0-9]+$ ]]; then
  echo "Usage: ./run.sh [count] [left_pct]  — count must be a number (0 = run forever)" >&2
  exit 1
fi

LEFT_PCT="${2:-15}"
if ! [[ "$LEFT_PCT" =~ ^[0-9]+$ ]] || [ "$LEFT_PCT" -gt 100 ]; then
  echo "Usage: ./run.sh [count] [left_pct]  — left_pct must be 0-100" >&2
  exit 1
fi

SESSION_MINUTES="${SESSION_MINUTES:-5-20}"
BREAK_MINUTES="${BREAK_MINUTES:-10-40}"
for VAR in SESSION_MINUTES BREAK_MINUTES; do
  if ! [[ "${!VAR}" =~ ^[0-9]+(-[0-9]+)?$ ]]; then
    echo "$VAR must be minutes as N or A-B (e.g. 5-20), got '${!VAR}'" >&2
    exit 1
  fi
done

cd "$(dirname "$0")"

# Local, uncommitted settings (e.g. DEVELOPMENT_TEAM=ABCDE12345). Values already in the environment win.
if [ -f .env.local ]; then
  while IFS='=' read -r KEY VALUE; do
    [[ "$KEY" =~ ^[A-Z_][A-Z0-9_]*$ ]] || continue
    [ -z "${!KEY:-}" ] && export "$KEY=$VALUE"
  done < .env.local
fi

if ! [[ "${DEVELOPMENT_TEAM:-}" =~ ^[A-Z0-9]{10}$ ]]; then
  echo "Set your Apple Team ID (10 characters) first, either:" >&2
  echo "  DEVELOPMENT_TEAM=ABCDE12345 ./run.sh" >&2
  echo "  or put DEVELOPMENT_TEAM=ABCDE12345 in .env.local (git-ignored)" >&2
  echo "Find it in Xcode → Settings → Accounts → your Apple ID." >&2
  exit 1
fi
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"

# Find the first connected, paired iPhone.
TMP_JSON="$(mktemp)"
trap 'rm -f "$TMP_JSON"' EXIT
xcrun devicectl list devices --json-output "$TMP_JSON" >/dev/null 2>&1 || true
DEVICE_ID="$(python3 -I -c '
import json, sys
try:
    devs = json.load(open(sys.argv[1]))["result"]["devices"]
except Exception:
    sys.exit(0)
for d in devs:
    hw, conn = d.get("hardwareProperties", {}), d.get("connectionProperties", {})
    if hw.get("platform") == "iOS" and conn.get("pairingState") == "paired" and hw.get("udid"):
        print(hw["udid"]); break
' "$TMP_JSON")"

if [ -z "$DEVICE_ID" ]; then
  echo "No paired iPhone found. Connect it, unlock it, and try again." >&2
  exit 1
fi

# Regenerate the Xcode project if xcodegen is available (keeps it in sync with project.yml).
command -v xcodegen >/dev/null && xcodegen generate --quiet

if [ "$COUNT" -eq 0 ]; then LABEL="swipes until stopped"; else LABEL="$COUNT swipes"; fi
if [ "$BREAK_MINUTES" = "0" ]; then PACING="no breaks"; else PACING="sessions ${SESSION_MINUTES} min, breaks ${BREAK_MINUTES} min"; fi
echo "Running $LABEL (~$LEFT_PCT% left, $PACING) on device $DEVICE_ID — keep the phone unlocked. Ctrl+C to stop."
XCODEBUILD_ARGS=(
  -project SwipeAutomation.xcodeproj
  -scheme SwipeUITests
  -destination "id=$DEVICE_ID"
  -allowProvisioningUpdates
  -quiet
  "DEVELOPMENT_TEAM=$DEVELOPMENT_TEAM"
)

# Show only per-swipe lines and the result; keep xcodebuild's exit code instead of grep's.
set +e
TEST_RUNNER_SWIPE_COUNT="$COUNT" TEST_RUNNER_SWIPE_LEFT_PCT="$LEFT_PCT" \
TEST_RUNNER_SESSION_MINUTES="$SESSION_MINUTES" TEST_RUNNER_BREAK_MINUTES="$BREAK_MINUTES" \
  xcodebuild test "${XCODEBUILD_ARGS[@]}" 2>&1 \
  | grep --line-buffered -E "Swipe [0-9]+:|Break:|Session [0-9]+ started|error:|Test Case .* (passed|failed)|Executed|TEST (SUCCEEDED|FAILED)"
STATUS=${PIPESTATUS[0]}
set -e
exit "$STATUS"
