#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only
# Does hardware L3 routing uphold the Linux routing contract? (RTL838x / RTL839x / RTL930x)
#
# Kernel net/forwarding router* selftests check end-to-end reachability, not
# whether packets were actually routed in hardware or whether hardware routing
# exceptions fall back to the CPU cleanly. This script verifies:
#   1. IPv4 HW forwarding (CPU egress tx=0, TTL of the request decremented, seen at the gateway).
#   2. IPv4 TTL=1 exception trapped to CPU (ICMP Time Exceeded).
#   3. IPv6 HW forwarding (CPU egress tx=0, Hop Limit of the request decremented, seen at the gateway).
#   4. IPv6 Hop Limit=1 exception trapped to CPU (ICMPv6 Time Exceeded).
#   5. GW_MAC_ERR: frame to a routed prefix whose DMAC is NOT the switch MAC
#      must be L2-bridged to its real L2 peer, not routed or dropped. Needs a
#      driver whose standalone ports take tagged frames (skipped otherwise).
#   6. Longest-prefix-match (LPM) order across add / replace / delete (/24 vs /28).
#   7. Router MAC change (NETDEV_CHANGEADDR): non-switch MAC falls back to CPU
#      (rt_trap) and delivers with the new source MAC; restoring re-offloads.
#
# Runs ON the switch with two cable loops: R1 <-> P1 (gateway) and R2 <-> P2 (client).
#
# Usage: bash l3-hw-contract.sh <r1> <p1> <r2> <p2>
set -u
export PATH=$PWD/sb:/usr/sbin:/usr/bin:/sbin:/bin

R1=${1:-}; P1=${2:-}; R2=${3:-}; P2=${4:-}
if [ -z "$R1" ] || [ -z "$P1" ] || [ -z "$R2" ] || [ -z "$P2" ]; then
	echo "Usage: $0 <r1> <p1> <r2> <p2>"
	echo "  Cable loops required: r1-p1 and r2-p2 (all 4 outside any bridge)"
	exit 2
fi

if nft list ruleset 2>/dev/null | grep -q "hook forward"; then
	echo "ABORT: a firewall forward hook is active (OpenWrt: /etc/init.d/firewall stop)"; exit 1
fi
for cmd in ip bridge ping awk tcpdump; do
	command -v "$cmd" >/dev/null 2>&1 || { echo "ABORT: missing $cmd"; exit 1; }
done
# busybox ping takes no intervals below a second and no -b or -M
ping -V 2>&1 | grep -q iputils || { echo "ABORT: needs ping from iputils"; exit 1; }
for p in "$R1" "$P1" "$R2" "$P2"; do
	[ -d "/sys/class/net/$p" ] || { echo "ABORT: interface $p not found"; exit 1; }
	[ ! -e "/sys/class/net/$p/master" ] || { echo "ABORT: $p is in a bridge"; exit 1; }
done

N=20
MAXCPU=2; [ -n "${NOHW:-}" ] && MAXCPU=99999	# frames the CPU may forward where the switch should
PASS=0
FAIL=0
L3MDEV_V4=0
L3MDEV_V6=0
BR=br_l3c
RMAC=$(cat "/sys/class/net/$R1/address")
P1MAC=$(cat "/sys/class/net/$P1/address")
P2MAC=$(cat "/sys/class/net/$P2/address")

check() {
	local name=$1 ok=$2 detail=$3
	if [ "$ok" = 1 ]; then
		PASS=$((PASS + 1)); printf "PASS: %-58s %s\n" "$name" "$detail"
	else
		FAIL=$((FAIL + 1)); printf "FAIL: %-58s %s\n" "$name" "$detail"
	fi
}

tx_pkts() { cat "/sys/class/net/$1/statistics/tx_packets"; }

# The TTL or hop limit the requests arrive with at the gateway. The one of the replies says nothing about the
# hardware: the way back to the client is an on-link route, which the CPU routes.
CAP=$(mktemp); TD=
cap_start() { ip netns exec l3c_gw tcpdump -l -n -v -Q in -i "${2:-$P1}" "$1" >"$CAP" 2>/dev/null & TD=$!; sleep 2; }
cap_ttl() { sleep 1; kill "$TD" 2>/dev/null; wait "$TD" 2>/dev/null; sed -n "s/.*$1 \([0-9]*\).*/\1/p" "$CAP" | sort -u | tr "\n" " " | sed "s/ $//"; }

cleanup() {
	trap "" INT TERM
	[ -n "${FWD4:-}" ] && sysctl -qw net.ipv4.ip_forward="$FWD4"
	[ -n "${FWD6:-}" ] && sysctl -qw net.ipv6.conf.all.forwarding="$FWD6"
	[ -n "$TD" ] && kill "$TD" 2>/dev/null
	rm -f "$CAP"
	ip -4 route del 203.0.113.0/24 2>/dev/null || true
	ip -4 route del 203.0.113.0/28 2>/dev/null || true
	ip -6 route del 2001:db8:113::/64 2>/dev/null || true
	for ns in l3c_gw l3c_cl; do ip netns del "$ns" 2>/dev/null || true; done
	for _ in 1 2 3 4 5 6 7 8 9 10; do	# until the ports are back from the namespaces
		[ -d "/sys/class/net/$P1" ] && [ -d "/sys/class/net/$P2" ] && break
		sleep 1
	done
	sleep 1	# sysfs shows them a moment before ip finds them
	ip link set "$P1" address "$P1MAC" 2>/dev/null || true
	ip link set "$P2" address "$P2MAC" 2>/dev/null || true
	ip link del $BR 2>/dev/null || true
	for p in "$R1" "$R2"; do ip link set "$p" nomaster 2>/dev/null || true; done
	[ "$L3MDEV_V4" = 1 ] && ip -4 rule add pref 1000 l3mdev 2>/dev/null || true
	[ "$L3MDEV_V6" = 1 ] && ip -6 rule add pref 1000 l3mdev 2>/dev/null || true
}
trap cleanup EXIT
trap "exit 130" INT TERM

echo "# l3-hw-contract on $R1-$P1 / $R2-$P2 ($(uname -r), $(date '+%F %T'))"
if [ -z "$(ip -d link show type vrf 2>/dev/null)" ]; then
	ip -4 rule | grep -q l3mdev && { L3MDEV_V4=1; while ip -4 rule del pref 1000 l3mdev 2>/dev/null; do :; done; }
	ip -6 rule | grep -q l3mdev && { L3MDEV_V6=1; while ip -6 rule del pref 1000 l3mdev 2>/dev/null; do :; done; }
fi
if [ "$(ip -4 rule | grep -c -v -E 'lookup (local|main|default)')" != 0 ]; then
	echo "ABORT: non-default IPv4 policy rules active (disables L3 offload)"; exit 1
fi
FWD4=$(sysctl -n net.ipv4.ip_forward); sysctl -qw net.ipv4.ip_forward=1
FWD6=$(sysctl -n net.ipv6.conf.all.forwarding); sysctl -qw net.ipv6.conf.all.forwarding=1

# VLAN-aware bridge: VID 10 towards gateway (R1), VID 20 towards client (R2)
ip link add $BR address "$RMAC" type bridge vlan_filtering 1 vlan_default_pvid 0
ip link set "$R1" master $BR; ip link set "$R2" master $BR
# The far ends get an address of their own before anything comes up. With the switch's they would share the IPv6
# link-local address with the router: whoever loses it is chance, and a router without it finds no client.
for p in "$P1 02:00:00:00:10:02" "$P2 02:00:00:00:20:02"; do
	ip link set "${p% *}" down; ip link set "${p% *}" address "${p#* }"
done
for p in "$R1" "$P1" "$R2" "$P2" $BR; do ip link set "$p" up; done
bridge vlan add dev "$R1" vid 10 pvid untagged
bridge vlan add dev "$R2" vid 20 pvid untagged
bridge vlan add dev $BR vid 10 self; bridge vlan add dev $BR vid 20 self
for v in 10 20; do
	ip link add link $BR name $BR.$v type vlan id $v
	ip link set $BR.$v up
done
ip addr add 198.51.100.1/24 dev $BR.10; ip -6 addr add 2001:db8:10::1/64 dev $BR.10 nodad
ip addr add 192.0.20.1/24 dev $BR.20;   ip -6 addr add 2001:db8:20::1/64 dev $BR.20 nodad

# Gateway namespace (P1)
ip netns add l3c_gw; ip link set "$P1" netns l3c_gw
ip -n l3c_gw link set lo up
ip -n l3c_gw addr add 203.0.113.1/32 dev lo
ip -n l3c_gw addr add 203.0.113.20/32 dev lo
ip -n l3c_gw -6 addr add 2001:db8:113::1/128 dev lo nodad
ip -n l3c_gw link set "$P1" address 02:00:00:00:10:02
ip -n l3c_gw link set "$P1" up
ip -n l3c_gw addr add 198.51.100.2/24 dev "$P1"
ip -n l3c_gw -6 addr add 2001:db8:10::2/64 dev "$P1" nodad
ip -n l3c_gw route add default via 198.51.100.1
ip -n l3c_gw -6 route add default via 2001:db8:10::1

# Client namespace (P2)
ip netns add l3c_cl; ip link set "$P2" netns l3c_cl
ip -n l3c_cl link set lo up
ip -n l3c_cl link set "$P2" address 02:00:00:00:20:02
ip -n l3c_cl link set "$P2" up
ip -n l3c_cl addr add 192.0.20.2/24 dev "$P2"
ip -n l3c_cl -6 addr add 2001:db8:20::2/64 dev "$P2" nodad
ip -n l3c_cl route add default via 192.0.20.1
ip -n l3c_cl -6 route add default via 2001:db8:20::1

for i in $(seq 1 15); do
	[ "$(cat "/sys/class/net/$R1/carrier" 2>/dev/null)$(cat "/sys/class/net/$R2/carrier" 2>/dev/null)" = 11 ] && break
	sleep 1
done
sleep 3

for d in $BR.10 $BR.20; do
	ip -6 addr show dev $d dadfailed 2>/dev/null | grep -q inet6 && { echo "ABORT: $d lost its IPv6 link-local address to a duplicate"; exit 1; }
done
ping -c 2 -W 1 198.51.100.2 >/dev/null || { echo "ABORT: router cannot reach IPv4 gw"; exit 1; }
ping -6 -c 2 -W 1 2001:db8:10::2 >/dev/null || { echo "ABORT: router cannot reach IPv6 gw"; exit 1; }
ip netns exec l3c_cl ping -c 2 -W 1 192.0.20.1 >/dev/null || { echo "ABORT: client cannot reach IPv4 router"; exit 1; }
ip netns exec l3c_cl ping -6 -c 2 -W 1 2001:db8:20::1 >/dev/null || { echo "ABORT: client cannot reach IPv6 router"; exit 1; }

# Local extension. Test the two directly attached endpoints on the same fixture.
set -o pipefail
ddpid=
server=
manual=0
outdir=$PWD/measure
mkdir "$outdir" || exit 9
stopdaemon(){
    if [ "$manual" = 1 ]; then
        ip -6 route del 2001:db8:10::2/128 dev "$BR.10" proto 201 metric 42700 || :
        ip -6 route del 2001:db8:20::2/128 dev "$BR.20" proto 201 metric 42700 || :
        manual=0
    fi
    if [ -n "$ddpid" ]; then
        kill -TERM "$ddpid" 2>/dev/null || :
        wait "$ddpid" || echo "DAEMON ERROR $?"
        ddpid=
    fi
}
clean_extra(){
    if [ -n "$server" ]; then kill "$server" 2>/dev/null || :; wait "$server" || :; fi
    stopdaemon
    cleanup
}
trap clean_extra EXIT
snapshot(){
    echo "MARK $1 $(cut -d' ' -f1 /proc/uptime)"
    grep '^cpu ' /proc/stat
    echo "TX $(tx_pkts $BR.10) $(tx_pkts $BR.20)"
    grep -E '198[.]51[.]100[.]2/32|192[.]0[.]20[.]2/32|2001:db8:(10|20)::2/128' /sys/kernel/debug/realtek_otto_l3/routes || :
}
function init_phase {
    local phase=$1 mode=$2
    echo "PHASE $phase $mode"
    stopdaemon
    for host in 198.51.100.2 192.0.20.2 2001:db8:10::2 2001:db8:20::2; do
        ping -q -c 1 -W 1 "$host" >/dev/null || { echo "no peer $host"; return 1; }
    done
    if [ "$mode" = manual ];then
        manual=1
        ip -6 route add 2001:db8:10::2/128 dev "$BR.10" proto 201 metric 42700 || return 1
        ip -6 route add 2001:db8:20::2/128 dev "$BR.20" proto 201 metric 42700 || return 1
    elif [ "$mode" = on ];then
        ./onlinkd --limit 128 br_l3c.10 br_l3c.20 >"$outdir/d-$phase.log" 2>&1 &
        ddpid=$!
    fi
    sleep 3
    [ -z "$ddpid" ] || kill -0 "$ddpid" || return 1
    ip -4 route show proto 201
    ip -6 route show proto 201
    snapshot "state-$phase"
}
probe(){
    local fam=$1 dest=$2 filt=$3 field=$4 out ttl
    cap_start "$filt"
    snapshot "before-probe-$fam"
    out=$(ip netns exec l3c_cl ping -"$fam" -c "$N" -i 0.05 -W 1 -t 64 "$dest" 2>&1)
    snapshot "after-probe-$fam"
    ttl=$(cap_ttl "$field")
    TD=
    echo "PROBE $fam $dest $field=$ttl"
    echo "$out" |tail -2
    echo "$out" |grep -q '20 received' && [ "$ttl" = 63 ]
}
measure(){
    local dir=$1 fam=$2 addr=$3 src=$4 file flags=() rc
    file="$outdir/$phase-$mode-$fam-$dir"
    if [ "$dir" = rev ]; then flags=(-R);fi
    ip netns exec l3c_gw "$PWD/iperf3" -"$fam" -s -1 -B "$addr" -p 5247 >"$file.server" 2>&1 &
    server=$!
    sleep 1
    kill -0 "$server" || { cat "$file.server"; return 1; }
    snapshot "before-$phase-$fam-$dir"
    ip netns exec l3c_cl "$PWD/iperf3" -"$fam" -c "$addr" -B "$src" -p 5247 -P 1 -O 2 -t 10 -i 0 -J --connect-timeout 3000 "${flags[@]}" >"$file.json" 2>"$file.err"
    rc=$?
    snapshot "after-$phase-$fam-$dir"
    if [ "$rc" != 0 ] || grep -q '"error"' "$file.json"; then tail -6 "$file.json";cat "$file.err";return 1; fi
    wait "$server" || return 1
    server=
    echo "RATE $phase $mode $fam $dir"
    tail -4 "$file.server"
}
phase=0
for mode in off manual on manual on off on off manual; do
    phase=$((phase+1))
    init_phase "$phase" "$mode" || exit 11
    probe 4 198.51.100.2 'icmp[icmptype] = icmp-echo and dst 198.51.100.2' ttl || exit 12
    probe 6 2001:db8:10::2 'icmp6 and ip6[40] = 128 and dst 2001:db8:10::2' hlim || exit 13
    for dir in fwd rev; do
        measure "$dir" 4 198.51.100.2 192.0.20.2 || exit 14
        measure "$dir" 6 2001:db8:10::2 2001:db8:20::2 || exit 15
    done
    stopdaemon
    sleep 1
    test -z "$(ip -4 route show proto 201; ip -6 route show proto 201)" || exit 16
done
echo "measure-complete"
# Diagnose addition order separately, after every rate measurement.
for flag in off manual on manual on off on off manual;do
    init_phase "diag-$flag-$RANDOM" "$flag" || exit 17
    echo "GH $flag v4"
    ip route add 203.0.113.0/24 via 198.51.100.2 dev br_l3c.10
    echo "route4=$?"
    ip -4 route show 203.0.113.0/24
    echo "GH $flag v6"
    ip -6 route add 2001:db8:113::/64 via 2001:db8:10::2 dev br_l3c.10
    echo "route6=$?"
    sleep 2
    ip -6 route show 2001:db8:113::/64
    ip netns exec l3c_cl ping -6 -c 5 -i 0.05 -W 1 2001:db8:113::1 | tail -2
    echo "via6ping=${PIPESTATUS[0]}"
    ip -4 route del 203.0.113.0/24 2>/dev/null || :
    ip -6 route del 2001:db8:113::/64 2>/dev/null || :
    stopdaemon
    sleep 1
done
test -z "$(ip -4 route show proto 201; ip -6 route show proto 201)" || exit 18
echo "diag-complete"
