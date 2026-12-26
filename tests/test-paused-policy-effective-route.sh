#!/bin/sh
set -eu
M="${1:-mptcp-suite-routing/files/usr/libexec/mptcp-suite/paused-failover-monitor}"
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT
awk '/^actual_policy_mode\(\)\{/ { f=1 } f { print } f && /^}$/ { exit }' "$M" >"$D/func"
[ -s "$D/func" ]; . "$D/func"
cat >"$D/ip" <<'MOCK'
#!/bin/sh
case "$*" in
 'route show table 101') printf '%s\n' "$ROUTES";;
 '-4 route get 8.8.8.8 mark 0x102') printf '%s\n' "$EFFECTIVE_ROUTE";;
 *) exit 91;;
esac
MOCK
chmod 755 "$D/ip"
IP="$D/ip"; POLICY_TABLE=101; MPTCP_POLICY_MARK=0x102; PROBE_IP_SECONDARY=8.8.8.8
PDEV=eth1; PGW=192.168.8.1; SDEV=phy0-sta0; SGW=192.168.1.1
P="default via $PGW dev $PDEV metric 7"; S="default via $SGW dev $SDEV proto static metric 9"
export ROUTES EFFECTIVE_ROUTE
expect(){ actual=$(actual_policy_mode); [ "$actual" = "$1" ] || { echo "FAIL expected=$1 actual=$actual"; exit 1; }; }
ROUTES="$P"; expect primary
ROUTES="$S"; expect secondary
ROUTES=''; expect empty
ROUTES=$(printf '%s\n%s\n' "$P" "$S")
EFFECTIVE_ROUTE="8.8.8.8 via $PGW dev $PDEV table 101 src 192.168.8.138 mark 0x102 uid 0"; expect primary
ROUTES=$(printf '%s\n%s\n' "$S" "$P"); expect primary
EFFECTIVE_ROUTE="8.8.8.8 via $SGW dev $SDEV table 101 src 192.168.1.20 mark 0x102 uid 0"; expect secondary
EFFECTIVE_ROUTE="8.8.8.8 via $PGW dev $PDEV src 192.168.8.138 mark 0x102 uid 0"; expect unknown
EFFECTIVE_ROUTE=''; expect unknown
echo wwan_effective_route_mock=ok
