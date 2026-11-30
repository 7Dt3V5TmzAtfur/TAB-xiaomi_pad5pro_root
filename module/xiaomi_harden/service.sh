#!/system/bin/sh
# Magisk service.sh — runs late in boot, after package manager is up.
#
# Purpose: restore the UID-level iptables DROP for com.qti.qcc, which is
# the only network rule that needs re-applying (package disables persist
# in packages.xml on their own).
#
# SAFETY: the same "dedicated UID only" check as tools/harden.sh is used
# here. Never block a UID that is shared by several packages — UID 1001
# (the radio group) is shared by 15+ telephony packages and dropping it
# kills cellular connectivity.

QCC_PKG=com.qti.qcc

# Wait for the package manager / UID assignment to settle.
for i in 1 2 3 4 5 6 7 8 9 10; do
  pm list packages 2>/dev/null | grep -q "package:$QCC_PKG" && break
  sleep 2
done

U=$(pm list packages -U 2>/dev/null | grep "^package:$QCC_PKG " | grep -oE 'uid:[0-9]+' | cut -d: -f2)
[ -z "$U" ] && exit 0

# Only block if this UID belongs to exactly one package.
CNT=$(pm list packages -U 2>/dev/null | grep -c "uid:$U\$")
[ "$CNT" != "1" ] && exit 0

# Idempotent: remove any stale copy first.
iptables -D OUTPUT -m owner --uid-owner "$U" -j DROP 2>/dev/null
iptables -I OUTPUT -m owner --uid-owner "$U" -j DROP 2>/dev/null

# Also make sure the package itself stays disabled after OTA-less reboots.
pm disable-user --user 0 "$QCC_PKG" >/dev/null 2>&1
