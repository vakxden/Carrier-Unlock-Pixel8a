#!/usr/bin/env bash

set -euo pipefail

BASE_DIR="$(cd "$(dirname "$0")/.." >/dev/null 2>&1 && pwd)"
export BASE_DIR

# shellcheck source=scripts/lib/common.sh
source "${BASE_DIR}/scripts/lib/common.sh"

usage() {
  cat <<EOF
Usage: $0 [--build <BUILD_ID>] [--list] [-h|--help]

Options:
  --build <BUILD_ID>  Force a specific build profile instead of auto-detecting via adb.
  --list              List available build profiles under builds/.
  -h, --help          Show this help message.
EOF
}

list_builds() {
  local d
  for d in "${BASE_DIR}/builds"/*/; do
    [ -d "$d" ] || continue
    basename "$d"
  done
}

BUILD_ID=""
while [ $# -gt 0 ]; do
  case "$1" in
    --build)
      [ $# -ge 2 ] || { err "Missing value for --build"; usage >&2; exit 2; }
      BUILD_ID="$2"
      shift 2
      ;;
    --list)
      list_builds
      exit 0
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      err "Unknown argument: $1"
      usage >&2
      exit 2
      ;;
  esac
done

require_cmd "$ADB" "Install Android platform-tools and set ADB env variable."

if [ -z "$BUILD_ID" ]; then
  DEVICE="$(get_device_codename)"
  BUILD_ID="$(get_device_build)"
  if [ -z "$BUILD_ID" ]; then
    err "Failed to detect device build via adb (ro.build.display.id). Connect the device or pass --build <BUILD_ID>."
    exit 1
  fi
  log "Detected device: ${DEVICE:-unknown}; build: ${BUILD_ID}"
else
  log "Using explicitly requested build: ${BUILD_ID}"
fi

BUILD_DIR="${BASE_DIR}/builds/${BUILD_ID}"
BUILD_SCRIPT="${BUILD_DIR}/root.sh"

if [ ! -f "$BUILD_SCRIPT" ]; then
  err "Unsupported build '${BUILD_ID}': missing ${BUILD_SCRIPT}"
  err "Available builds:"
  list_builds | sed 's/^/  - /' >&2
  exit 1
fi

export BUILD_ID BUILD_DIR
exec bash "$BUILD_SCRIPT"
