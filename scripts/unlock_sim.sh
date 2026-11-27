#!/usr/bin/env bash

set -o pipefail

BASE_DIR="$(cd "$(dirname "$0")/.." >/dev/null 2>&1 && pwd)"
export BASE_DIR

# shellcheck source=scripts/lib/common.sh
source "${BASE_DIR}/scripts/lib/common.sh"

require_cmd "$ADB" "Install Android platform-tools and set ADB env variable."
require_cmd xmlstarlet "Install xmlstarlet and retry."

KSUD="${KSUD_REMOTE}"
PACKAGE="com.google.android.apps.work.oobconfig"
REMOTE_TMP="/data/local/tmp/oobconfig-fix"

init_log "unlock_sim"

# Log the device details
DEVICE="$(get_device_codename)"
BUILD="$(get_device_build)"
log "Device: ${DEVICE}; Build: ${BUILD}"

# Verify KernelSU root via ksud
ROOT_ID="$($ADB shell "$KSUD debug su" <<'EOF'
id
EOF
)"
ROOT_ID="$(echo "$ROOT_ID" | tr -d '\r')"
log "root=${ROOT_ID}"
if ! grep -q "uid=0(root)" <<<"$ROOT_ID"; then
  err "KernelSU root is not active."
  exit 1
fi

# Verify package installed
USER_ID=0
INSTALLED="$($ADB shell "pm list packages --user ${USER_ID} ${PACKAGE}" 2>/dev/null || true)"
if ! grep -q "package:${PACKAGE}" <<<"$INSTALLED"; then
  log "The ${PACKAGE} package is already absent for user ${USER_ID}"
  exit 0
fi

# Disable PACKAGE on the device
log "Disabling ${PACKAGE} package..."
STATE_DIR="/data/system/users/${USER_ID}"
STATE="${STATE_DIR}/package-restrictions.xml"
RESERVE="${STATE}.reservecopy"
STAMP="$(date +%Y%m%d-%H%M%S)"

TMPDIR="$(mktemp -d -t oobconfig-fix-XXXXXX)"
cleanup_local() { rm -rf "$TMPDIR" || true; }
trap cleanup_local EXIT

PLAIN="$TMPDIR/package-restrictions.xml"
PATCHED="$TMPDIR/package-restrictions.patched.xml"

# Run preparation on-device: disable network, backup state, convert ABX->XML into REMOTE_TMP
log "Disabling Wi-Fi and staging package state..."
set +e
$ADB shell "$KSUD debug su" <<EOF
set -eu
echo Disabling WiFi...
svc wifi disable
echo Done.
echo Disabling data...
svc data disable
echo Done.
echo Stopping ${PACKAGE}...
am force-stop ${PACKAGE} || true
echo Done.
echo Making backups...
echo  - Deleting ${REMOTE_TMP}...
rm -rf ${REMOTE_TMP}
echo  - Done.
echo  - Creating ${REMOTE_TMP}...
mkdir -p ${REMOTE_TMP}
echo  - Done.
echo  - Copying ${STATE} to ${STATE_DIR}/package-restrictions.oobconfig-${STAMP}.bak...
cp ${STATE} ${STATE_DIR}/package-restrictions.oobconfig-${STAMP}.bak
echo  - Done.
if [ -f ${RESERVE} ]; then
  echo  - Copying ${RESERVE} to ${STATE_DIR}/package-restrictions.oobconfig-${STAMP}.reservecopy.bak...
  cp ${RESERVE} ${STATE_DIR}/package-restrictions.oobconfig-${STAMP}.reservecopy.bak
  echo  - Done.
fi
echo Backups created.
echo Converting ABX to XML...
abx2xml ${STATE} ${REMOTE_TMP}/package-restrictions.xml
echo Done.
chmod 644 ${REMOTE_TMP}/package-restrictions.xml
EOF
if [[ $? -ne 0 ]]; then
  err "Failed to prepare the device state; ensure abx2xml exists on device and ksud is usable."
  exit 1
fi
set -e

log "Pulling package-restrictions.xml to ${PLAIN}..."
$ADB pull "${REMOTE_TMP}/package-restrictions.xml" "$PLAIN" >/dev/null

# Patch XML using robust XPath; ensure attributes inst/stopped/nl exist, then set them
log "Patching package state locally..."
xmlstarlet ed \
  -i "//pkg[@name='${PACKAGE}'][not(@inst)]" -t attr -n inst -v "false" \
  -i "//pkg[@name='${PACKAGE}'][not(@stopped)]" -t attr -n stopped -v "true" \
  -i "//pkg[@name='${PACKAGE}'][not(@nl)]" -t attr -n nl -v "true" \
  -u "//pkg[@name='${PACKAGE}']/@inst" -v "false" \
  -u "//pkg[@name='${PACKAGE}']/@stopped" -v "true" \
  -u "//pkg[@name='${PACKAGE}']/@nl" -v "true" \
  "$PLAIN" > "$PATCHED"

# Quick local sanity check
COUNT=$(xmlstarlet sel -t -v "count(//pkg[@name='${PACKAGE}'][@inst='false' and @stopped='true' and @nl='true'])" "$PATCHED")
if [[ "$COUNT" != "1" ]]; then
  err "Expected package entry to be patched: 1; found: ${COUNT}."
  echo "--- patched XML preview ---"
  xmlstarlet sel -t -c "//pkg[@name='${PACKAGE}']" "$PATCHED" || true
  exit 1
fi

log "Pushing patched XML to the device..."
$ADB push "$PATCHED" "${REMOTE_TMP}/package-restrictions.patched.xml" >/dev/null

log "Converting XML to ABX, and verifying ABX..."
set +e
TRANSACTION_OUTPUT=$($ADB shell "$KSUD debug su" <<EOF || true
set -eu
xml2abx '${REMOTE_TMP}/package-restrictions.patched.xml' '${REMOTE_TMP}/package-restrictions.patched.abx'
abx2xml '${REMOTE_TMP}/package-restrictions.patched.abx' '${REMOTE_TMP}/verify.xml'
grep -q 'name=\"${PACKAGE}\".*inst=\"false\"' '${REMOTE_TMP}/verify.xml'
echo ABX_VERIFIED
EOF
)
set -e

# Print transaction output and verify
printf "%s\n" "$TRANSACTION_OUTPUT"
if ! grep -q "ABX_VERIFIED" <<<"$TRANSACTION_OUTPUT"; then
  if [[ -n "$TRANSACTION_OUTPUT" ]]; then
    warn "$TRANSACTION_OUTPUT"
  fi
  err "Something went wrong."
  exit 1
else
  log "Converted and verified."
fi

log "Terminating ${PACKAGE} package (if it is currently running)..."
$ADB shell "$KSUD debug su" <<EOF || true
set -eu
pid=\$(pidof ${PACKAGE} 2>/dev/null || true)
echo "Found PID: <\$pid>."
[ -z "\$pid" ] || kill -9 \$pid
EOF

log "Clearing modem rules..."
RULES_BEFORE=$("${BASE_DIR}/tools/parse_carrier_lock.sh")
log "Modem rules before:"
log "${RULES_BEFORE}"

$ADB shell "$KSUD debug su" <<EOF || true
set -eu
echo "Calling <service call phone 151> with some params..."
service call phone 151 i32 1 i32 0 i32 0 i32 1 i32 0 i32 1 i32 0 i32 0 i32 0
echo Done.
EOF
log "Modem rules cleared."

sleep 3

# Toggle airplane mode so the modem flushes the cleared rules to NVRAM before reboot
log "Toggling airplane mode (15s) to persist modem rules to NVRAM..."
$ADB shell "$KSUD debug su" <<EOF || true
set -eu
cmd connectivity airplane-mode enable
sleep 15
cmd connectivity airplane-mode disable
sleep 5
EOF
log "Airplane mode cycle completed."

log "Replacing the package state..."
set +e
TRANSACTION_OUTPUT=$($ADB shell "$KSUD debug su" <<EOF || true
set -eu
echo Replacing configs...
new_main='${STATE_DIR}/package-restrictions.oobconfig-new'
new_reserve='${STATE_DIR}/package-restrictions.oobconfig-reserve-new'
cp '${REMOTE_TMP}/package-restrictions.patched.abx' "\$new_main"
cp '${REMOTE_TMP}/package-restrictions.patched.abx' "\$new_reserve"
chown system:system "\$new_main" "\$new_reserve"
chmod 660 "\$new_main" "\$new_reserve"
echo Done.
echo Calling restorecon command...
restorecon "\$new_main" "\$new_reserve"
echo Done.
echo Moving files...
mv -f "\$new_main" '${STATE}'
mv -f "\$new_reserve" '${RESERVE}'
echo Done.
echo Deleting ${REMOTE_TMP}...
rm -rf '${REMOTE_TMP}'
echo Done.
echo Preparing ${REMOTE_DIR} for post-reboot cleanup...
chown shell:shell '${REMOTE_DIR}/insmod.out' 2>/dev/null || true
echo Done.
echo Syncing...
sync
echo Done.
echo STATE_REPLACED
EOF
)
set -e

# Print transaction output and verify
printf "%s\n" "$TRANSACTION_OUTPUT"
if ! grep -q "STATE_REPLACED" <<<"$TRANSACTION_OUTPUT"; then
  if [[ -n "$TRANSACTION_OUTPUT" ]]; then
    warn "$TRANSACTION_OUTPUT"
  fi
  err "Something went wrong."
  exit 1
else
  log "The package state was replaced."
fi

RULES_AFTER=$("${BASE_DIR}/tools/parse_carrier_lock.sh")
log "Modem rules after:"
log "${RULES_AFTER}"

# Reboot the device because PackageManager still has the old installed state in memory
reboot_and_wait || exit 1

log "Cleaning up temporary root artifacts in ${REMOTE_DIR}..."
"$ADB" shell "rm -rf ${REMOTE_DIR}/*" || warn "Failed to clean ${REMOTE_DIR}"

RULES_AFTER=$("${BASE_DIR}/tools/parse_carrier_lock.sh")
log "Modem rules after reboot:"
log "${RULES_AFTER}"

log "Note: For Play Integrity (MEETS_DEVICE/STRONG_INTEGRITY), disable USB/Wireless Debugging and clear Google Play Store storage."
log "Script finished its work."
exit 0
