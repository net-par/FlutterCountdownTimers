#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
command -v xcodebuild >/dev/null || { echo "An Xcode installation on macOS is required." >&2; exit 1; }
command -v xcodegen >/dev/null || { echo "XcodeGen is required to generate the project." >&2; exit 1; }

mode="${1:-build}"
if [[ $# -gt 0 ]]; then shift; fi
xcodegen generate
mkdir -p artifacts

build_number="$(python3 - <<'PY'
from pathlib import Path
import fcntl
import time

with Path("artifacts/build-number").open("a+") as counter:
    fcntl.flock(counter, fcntl.LOCK_EX)
    counter.seek(0)
    previous = int(counter.read().strip() or "0")
    value = max(previous + 1, int(time.time()))
    counter.seek(0)
    counter.truncate()
    counter.write(str(value))
    print(value)
PY
)"
args=(-project CountdownTimers.xcodeproj -scheme CountdownTimers "CURRENT_PROJECT_VERSION=$build_number")
links=("COUNTDOWN_PRIVACY_URL=${COUNTDOWN_PRIVACY_URL:-}" "COUNTDOWN_SUPPORT_URL=${COUNTDOWN_SUPPORT_URL:-}")

case "$mode" in
    test)
        xcodebuild "${args[@]}" -destination "${IOS_DESTINATION:-platform=iOS Simulator,name=iPhone 16}" CODE_SIGNING_ALLOWED=NO "$@" test
        ;;
    build)
        xcodebuild "${args[@]}" -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO "${links[@]}" "$@" build
        ;;
    archive|preflight)
        archive_path="artifacts/CountdownTimers-$build_number.xcarchive"
        signing=(CODE_SIGNING_ALLOWED=NO)
        check=()
        if [[ "$mode" == archive ]]; then
            : "${COUNTDOWN_PRIVACY_URL:?Set the production privacy policy URL}"
            : "${COUNTDOWN_SUPPORT_URL:?Set the production support URL}"
            signing=()
            check=(--release-links)
        fi
        xcodebuild "${args[@]}" -configuration Release -destination 'generic/platform=iOS' \
            -archivePath "$archive_path" "${signing[@]}" "${links[@]}" "$@" archive
        python3 scripts/preflight.py "$archive_path" "${check[@]}"
        ;;
    *)
        echo "Usage: scripts/ios.sh [build|test|preflight|archive] [xcodebuild options]" >&2
        exit 2
        ;;
esac
