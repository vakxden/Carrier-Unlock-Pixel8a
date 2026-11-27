#!/usr/bin/env bash
# Shared helper functions for Carrier-Unlock-Pixel8a scripts.

ADB=${ADB:-adb}
REMOTE_DIR="${REMOTE_DIR:-/data/local/tmp}"
KSUD_REMOTE="${KSUD_REMOTE:-${REMOTE_DIR}/ksud-pixel}"

log()  { printf '[%s] %s\n' "$(date +%H:%M:%S)" "$*" >&2; }
warn() { printf '[%s] WARNING: %s\n' "$(date +%H:%M:%S)" "$*" >&2; }
err()  { printf '[%s] ERROR: %s\n' "$(date +%H:%M:%S)" "$*" >&2; }

require_cmd() {
  local cmd="$1"
  local hint="${2:-Install ${cmd} and retry.}"
  if ! command -v "$cmd" >/dev/null 2>&1; then
    err "'${cmd}' not found in PATH. ${hint}"
    exit 1
  fi
}

init_log() {
  local name="$1"
  local log_dir="${BASE_DIR}/logs"
  mkdir -p "$log_dir"
  LOG="${LOG:-${log_dir}/${name}.log}"
  exec > >(tee -a "$LOG") 2>&1
}

get_device_codename() {
  "$ADB" shell getprop ro.product.device 2>/dev/null | tr -d '\r'
}

get_device_build() {
  "$ADB" shell getprop ro.build.display.id 2>/dev/null | tr -d '\r'
}

adb_push_file() {
  local src="$1" dst="$2" out rc
  "$ADB" shell "rm -f $dst"
  out=$(timeout 120 "$ADB" push "$src" "$dst" 2>&1)
  rc=$?
  echo "[push $(basename "$src")] rc=$rc $out"
  return $rc
}

wait_for_boot() {
  local ok=0 i b a
  log "Waiting for device to finish booting..."
  for i in {1..120}; do
    sleep 2
    b=$("$ADB" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r' || true)
    a=$("$ADB" shell getprop init.svc.bootanim 2>/dev/null | tr -d '\r' || true)
    if [ "$b" = "1" ] && [ "$a" = "stopped" ]; then
      ok=1
      log "Boot completed."
      break
    fi
  done
  if [ "$ok" != 1 ]; then
    err "BOOT TIMEOUT."
    return 1
  fi

  log "Waiting 5s for the UI to settle..."
  sleep 5
  log "Done."
}

reboot_and_wait() {
  local down=0 i

  log "Rebooting smartphone..."
  "$ADB" reboot

  # Wait for the device to go down so a stale boot_completed=1 is not read
  for i in {1..30}; do
    if ! "$ADB" get-state >/dev/null 2>&1; then down=1; break; fi
    sleep 1
  done
  if [ "$down" != 1 ]; then
    err "Device did not go down after reboot."
    return 1
  fi
  log "Device is down, waiting for boot..."

  wait_for_boot
}

# Wait for a pattern in a local log file while monitoring a background PID and adb state.
# Usage: wait_for_local_log <log_file> <pattern> <pid> [timeout_sec]
# Returns: 0 = matched, 1 = timeout, 2 = process exited, 3 = device disconnected/rebooted
wait_for_local_log() {
  local file="$1" pattern="$2" watch_pid="$3" max_sec="${4:-300}" i
  for ((i=0; i<max_sec; i++)); do
    grep -q "$pattern" "$file" 2>/dev/null && return 0
    kill -0 "$watch_pid" 2>/dev/null || return 2
    if (( i % 3 == 0 )); then
      "$ADB" get-state >/dev/null 2>&1 || return 3
    fi
    sleep 1
  done
  return 1
}

verify_ksu_loaded() {
  local mod su_output
  sleep 2
  mod=$("$ADB" shell "grep kernelsu /proc/modules" 2>/dev/null || true)
  log "Verifying the <kernelsu> module on the device: ${mod}"
  echo "$mod" | grep -q kernelsu || return 6

  log "Executing <ksud-pixel su> command..."
  su_output=$("$ADB" shell "echo 'id; getenforce; echo KSU_ROOT_OK' | ${KSUD_REMOTE} debug su 2>&1")
  log "The <ksud-pixel su> output: ${su_output}"
  if echo "$su_output" | grep -q KSU_ROOT_OK; then
    log "=== ROOT PIPELINE SUCCESS ==="
    return 0
  else
    err "=== KSU SU FAILED ==="
    return 7
  fi
}
