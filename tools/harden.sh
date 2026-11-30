#!/system/bin/sh
# Xiaomi Pad 5 Pro 12.4 (elish) — hardening script
#
# Device : M2105K81AC / elish / MIUI 14 (V14.0.3.0.TKYCNXM) / Android 13
# Root   : Magisk 26.1 (26100) — PERMANENT, bootloader unlocked
# Kernel : 4.19.157-perf-gbfafbd1901db
#
# Unlike the two phones in this series (OPPO PYC110 and HONOR Magic Vs2),
# this device has PERMANENT root: root survives reboot, and Magisk modules
# work normally. That means:
#   - packages.xml changes survive reboot (same as the phones)
#   - iptables rules do NOT survive reboot on their own, but Magisk's
#     post-fs-data / service scripts can re-add them automatically
#   - no exploit re-run needed after reboot
#
# Run with: adb shell su -c "sh /data/local/tmp/harden.sh"
# Idempotent: safe to run any number of times.

echo "=========================================="
echo " Xiaomi Pad 5 Pro 12.4 Hardening"
echo "=========================================="
echo "uid=$(id -u) selinux=$(getenforce) kernel=$(uname -r)"
echo ""

if [ "$(id -u)" != "0" ]; then
  echo "ERROR: must run as root (adb shell su -c ...)"
  exit 1
fi

# ---------------------------------------------------------------- 1. Telemetry
echo "=== [1/4] Disable telemetry / cloud-control packages ==="
#
# Evidence for each package is recorded in docs/02-云控组件排查.md.
#
#   com.qualcomm.qti.autoregistration
#       Carrier auto-registration. Hard-coded http://zzhc.vnet.cn in the
#       APK (plaintext HTTP). Caches build_fingerprint, wifi_macid,
#       lte_imsi0, sim_iccid in its SharedPreferences. Technically the
#       same payload as com.oppo.ctautoregist on the OPPO phone.
#   com.miui.wmsvc
#       232x "track", points at sdkconfig.ad.xiaomi.com — ad SDK
#       configuration delivery channel. UAD notes an unsanitised SQL input.
#   com.miui.uireporter
#       MIUI UI reporter ("this Chinese app has some secret code: 847, 1130").
#   com.miui.otaprovision
#       31x tracking / 27x Tracker / 24x collection. UAD: "Useless, only
#       for China, have analytics things."
#   com.xiaomi.metoknlp
#       Xiaomi network-location SDK: 34x upload / 23x collection.
#   com.xiaomi.security.onetrack
#       Security telemetry: 38x track / 27x Tracker / 24x collection.
#   com.qti.diagservices
#       Qualcomm diagnostic services: collects hardware data.
#   com.qualcomm.qti.devicestatisticsservice
#       Qualcomm device statistics telemetry.
#   com.android.adservices.api / ondevicepersonalization.services
#       Google ad-ID / on-device profiling (Android 13 privacy sandbox).
#
# Already disabled before this script existed (checked, left alone):
#   com.xiaomi.joyose        MIUI performance telemetry
#   com.miui.systemAdSolution MIUI ad framework (UAD: "Spyware")
#   com.miui.bugreport       Mi Feedback
#
# Second batch (2026-12-01, found by full UAD scan):
#   com.xiaomi.macro             411x "collections", 241x "track", connects to
#                                tracking.miui.com / .intl / .rus / .india and
#                                staging.tracking.miui.com. UAD: "collects the IMEI".
#   com.qualcomm.qti.server.qtiwifi
#                                UAD: "it's made for analytics... collect CSI data
#                                from cfrtool via hidl"
#   com.xiaomi.touchservice      UAD: "uses miui analytics, looks like a tracking touch"
#   com.xiaomi.NetworkBoost      UAD: "placebo... has permission to MIUI analytics"
for p in com.qualcomm.qti.autoregistration \
         com.miui.wmsvc \
         com.miui.uireporter \
         com.miui.otaprovision \
         com.xiaomi.metoknlp \
         com.xiaomi.security.onetrack \
         com.qti.diagservices \
         com.qualcomm.qti.devicestatisticsservice \
         com.android.adservices.api \
         com.android.ondevicepersonalization.services \
         com.xiaomi.macro \
         com.qualcomm.qti.server.qtiwifi \
         com.xiaomi.touchservice \
         com.xiaomi.NetworkBoost; do
  if pm disable-user --user 0 "$p" >/dev/null 2>&1; then
    echo "  OK   $p"
  else
    if pm list packages -d 2>/dev/null | grep -q "^package:$p$"; then
      echo "  OK   $p (already disabled)"
    else
      echo "  SKIP $p (not installed)"
    fi
  fi
  cmd appops set "$p" RUN_ANY_IN_BACKGROUND deny >/dev/null 2>&1
  am force-stop "$p" >/dev/null 2>&1
done

# ------------------------------------------------------------------
# com.xiaomi.location.fused — DO NOT DISABLE, but DO wipe its history
# ------------------------------------------------------------------
# MIUI hard-binds the fused location provider to this package:
#     fused provider: identity=1000/com.xiaomi.location.fused
#                     target service=...FusedLocationService@1
#                     connected=true
# Disabling it leaves target service=null / connected=false and location
# stops working entirely (tested and rolled back on 2026-12-01).
#
# It does however keep a persistent WiFi fingerprint database:
#     shared_prefs/connected_wifi.xml   <- 40+ SSIDs, each with every AP BSSID
#     databases/metoknlp.db             <- locationcache table
#     shared_prefs/nlp_record_for_shutdown.xml  <- counters (locinfonclonecount=201)
#
# So the right move is to clear the accumulated history without removing
# the package. pm clear wipes the database and prefs; the current network
# is re-recorded immediately afterwards, which is unavoidable and fine.
if pm list packages 2>/dev/null | grep -q "^package:com.xiaomi.location.fused$"; then
  WIFI_N=$(grep -c '<string name=' /data/data/com.xiaomi.location.fused/shared_prefs/connected_wifi.xml 2>/dev/null || echo 0)
  if [ "$WIFI_N" -gt 3 ]; then
    am force-stop com.xiaomi.location.fused >/dev/null 2>&1
    sleep 1
    pm clear com.xiaomi.location.fused >/dev/null 2>&1 && \
      echo "  OK   wiped location history ($WIFI_N WiFi fingerprints removed)"
  else
    echo "  OK   location history already clean ($WIFI_N entries)"
  fi
fi

# Wipe the device fingerprint autoregistration already cached.
if [ -d /data/data/com.qualcomm.qti.autoregistration ]; then
  pm clear com.qualcomm.qti.autoregistration >/dev/null 2>&1 && \
    echo "  OK   cleared cached fingerprint (build_fingerprint/wifi_macid/imsi/iccid)"
fi

# ------------------------------------------------- 2. Qualcomm QDMA + network
echo ""
echo "=== [2/4] Neutralize Qualcomm QDMA & add UID-level net block ==="
# com.qti.qcc = Qualcomm Device Management and Analytics (QDMA).
# Same component that exists on both phones in this series.
# It declares android:persistent="true", so ActivityManager keeps it alive
# (*PERS* + "(fixed)"). disable-user + suspend + kill all leave a process
# shell; the UID-level iptables DROP is the actual containment.

QCC_PKG=com.qti.qcc
if pm list packages 2>/dev/null | grep -q "^package:$QCC_PKG$"; then
  pm disable-user --user 0 "$QCC_PKG" >/dev/null 2>&1 && echo "  OK   $QCC_PKG disabled"
  cmd appops set "$QCC_PKG" RUN_ANY_IN_BACKGROUND deny >/dev/null 2>&1
  pm suspend --user 0 "$QCC_PKG" >/dev/null 2>&1 && echo "  OK   $QCC_PKG suspended"
  am force-stop "$QCC_PKG" >/dev/null 2>&1
fi

# -------------------------------------------------------- iptables UID blocks
#
# ⚠️ CRITICAL SAFETY CHECK ⚠️
# Never blindly drop a package's UID here. Several Qualcomm/telephony
# packages share UID 1001 (the "radio" user group), which also owns:
#   com.android.phone, com.android.providers.telephony, com.android.stk,
#   com.android.ons, com.android.cellbroadcastservice, com.qualcomm.atfwd,
#   vendor.qti.imsrcs, com.android.mms.service, ...
# Dropping uid 1001 kills the entire cellular stack.
#
# This was tested on 2026-12-01: the rule was applied, then immediately
# removed after realising 1001 is shared by 15+ packages.
#
# Therefore: only block UIDs that are DEDICATED to a single package.
# A UID is safe to block when `pm list packages -U` shows exactly one
# package for it.
uid_is_dedicated() {
  # $1 = uid, 2>/dev/null pattern
  CNT=$(pm list packages -U 2>/dev/null | grep -c "uid:$1\$")
  [ "$CNT" = "1" ]
}

block_uid() {
  PKG="$1"
  U=$(pm list packages -U 2>/dev/null | grep "^package:$PKG " | grep -oE 'uid:[0-9]+' | cut -d: -f2)
  [ -z "$U" ] && { echo "  SKIP $PKG (no uid)"; return; }

  if ! uid_is_dedicated "$U"; then
    SHARED=$(pm list packages -U 2>/dev/null | grep "uid:$U\$" | wc -l)
    echo "  SKIP $PKG — uid $U is SHARED by $SHARED packages (blocking would break them)"
    return
  fi

  iptables -D OUTPUT -m owner --uid-owner "$U" -j DROP 2>/dev/null
  if iptables -I OUTPUT -m owner --uid-owner "$U" -j DROP 2>/dev/null; then
    echo "  OK   DROP uid=$U ($PKG)"
  else
    echo "  WARN could not add rule for uid=$U"
  fi
}

block_uid com.qti.qcc
# autoregistration shares uid 1001 with the whole radio stack, so the
# function will refuse. That is expected and correct.
block_uid com.qualcomm.qti.autoregistration

# ----------------------------------------------- 3. Magisk-driven persistence
echo ""
echo "=== [3/4] Persistence info ==="
# iptables rules vanish on reboot. On this device (permanent root) the
# clean way to restore them is a Magisk module with a service.sh.
# This script does not create one automatically; see docs/03-持久化方案.md.
if [ -d /data/adb/modules ]; then
  N=$(ls /data/adb/modules 2>/dev/null | wc -l)
  echo "  Magisk modules present: $N"
  if [ -f /data/adb/modules/xiaomi_harden/service.sh ]; then
    echo "  OK   xiaomi_harden module found (rules auto-restored on boot)"
  else
    echo "  NOTE no xiaomi_harden module — re-run this script after each reboot"
  fi
fi

# ------------------------------------------------------ 4. verify
echo ""
echo "=========================================="
echo " VERIFY"
echo "=========================================="

echo -n "root          : "
[ "$(id -u)" = "0" ] && echo "uid=0 OK" || echo "NOT ROOT"

echo -n "Magisk        : "
magisk -V 2>/dev/null || echo "not found"

echo -n "SELinux       : "
getenforce

echo -n "disabled pkgs : "
pm list packages -d 2>/dev/null | grep -cE "." | tr -d '\n'
echo " (was 24 before hardening; 38 after)"

echo -n "cloud pkgs    : "
N=0
for p in com.qualcomm.qti.autoregistration com.miui.wmsvc com.miui.uireporter \
         com.miui.otaprovision com.xiaomi.metoknlp com.xiaomi.security.onetrack \
         com.qti.diagservices com.qualcomm.qti.devicestatisticsservice \
         com.android.adservices.api com.android.ondevicepersonalization.services \
         com.xiaomi.macro com.qualcomm.qti.server.qtiwifi \
         com.xiaomi.touchservice com.xiaomi.NetworkBoost; do
  pm list packages -d 2>/dev/null | grep -q "^package:$p$" && N=$((N+1))
done
echo "$N/14 disabled"

echo -n "QDMA          : "
if pm list packages -d 2>/dev/null | grep -q '^package:com.qti.qcc$'; then
  U=$(pm list packages -U 2>/dev/null | grep '^package:com.qti.qcc ' | grep -oE 'uid:[0-9]+' | cut -d: -f2)
  if iptables -S OUTPUT 2>/dev/null | grep -q "uid-owner $U"; then
    echo "disabled + net-blocked (uid=$U)"
  else
    echo "disabled (net block missing)"
  fi
else
  echo "NOT disabled"
fi

echo -n "iptables UID  : "
iptables -S OUTPUT 2>/dev/null | grep -c uid-owner

echo -n "telephony     : "
P=$(pidof com.android.phone)
[ -n "$P" ] && echo "com.android.phone alive (pid $P)" || echo "com.android.phone NOT RUNNING"

echo -n "network       : "
ping -c 1 -W 2 223.5.5.5 >/dev/null 2>&1 && echo "reachable OK" || echo "unreachable (check rules)"

echo ""
echo "Done. Package disables persist across reboot (packages.xml)."
echo "iptables rules do NOT — re-run this script or install the Magisk module."
