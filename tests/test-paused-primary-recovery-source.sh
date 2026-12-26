#!/bin/sh
set -eu
MONITOR="${1:-mptcp-suite-routing/files/usr/libexec/mptcp-suite/paused-failover-monitor}"
D=$(mktemp -d)
trap 'rm -rf "$D"' EXIT
# Extract only the function under test, never execute the monitor.
awk '/^probe_primary_source\(\)\{/ { f=1 } f { print } f && /^}$/ { exit }' "$MONITOR" >"$D/probe"
[ -s "$D/probe" ]
. "$D/probe"
cat >"$D/ip" <<'MOCK'
#!/bin/sh
case "$*" in
 '-4 -o addr show dev eth1 scope global')
  [ "$CASE" != no_addr ] || exit 0
  echo '3: eth1 inet 192.168.8.138/24 scope global eth1';;
 '-4 route get 1.1.1.1 from 192.168.8.138'|'-4 route get 8.8.8.8 from 192.168.8.138')
  case "$CASE" in
   wrong_dev) echo "$4 from 192.168.8.138 via 192.168.8.1 dev phy0-sta0 table 101";;
   no_gateway) echo "$4 from 192.168.8.138 dev eth1";;
   wrong_gw) echo "$4 from 192.168.8.138 via 192.168.8.254 dev eth1 table 102";;
   no_route) exit 2;;
   *) echo "$4 from 192.168.8.138 via 192.168.8.1 dev eth1 table 102";;
  esac;;
 *) exit 91;;
esac
MOCK
cat >"$D/ping" <<'MOCK'
#!/bin/sh
printf '%s\n' "$*" >>"$LOG"
[ "$6" = 192.168.8.138 ] || exit 92
case "$CASE" in
 all_timeout) exit 1;;
 first_timeout) [ "$7" = 8.8.8.8 ];;
 *) exit 0;;
esac
MOCK
chmod 755 "$D/ip" "$D/ping"
IP="$D/ip"; PING="$D/ping"; PDEV=eth1; PGW=192.168.8.1
PROBE_IP_PRIMARY=1.1.1.1; PROBE_IP_SECONDARY=8.8.8.8
LOG="$D/ping.log"; export LOG CASE
CASE=healthy; probe_primary_source; [ "$(wc -l <"$LOG")" -eq 1 ]
: >"$LOG"; CASE=first_timeout; probe_primary_source; [ "$(wc -l <"$LOG")" -eq 2 ]
: >"$LOG"; CASE=all_timeout; if probe_primary_source; then exit 1; fi; [ "$(wc -l <"$LOG")" -eq 2 ]
for CASE in wrong_dev no_gateway wrong_gw no_route no_addr; do
 : >"$LOG"
 if probe_primary_source; then echo "FAIL $CASE"; exit 1; fi
 [ ! -s "$LOG" ] || { echo "FAIL unexpected_ping:$CASE"; exit 1; }
done
echo primary_recovery_mock=ok
