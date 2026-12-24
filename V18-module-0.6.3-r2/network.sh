# Generated from the verified V18 network functions only.
log_i() { /system/bin/log -t CPD063 -p i "$*"; }
get_setting() {
    local value
    value=$(timeout 3 /system/bin/settings get "$1" "$2" 2>/dev/null) || return 1
    printf '%s' "$value"
}
drop_own_eth9() {
    [ -n "$ETH9_INDEX" ] && [ "$(cat /sys/class/net/eth9/ifindex 2>/dev/null)" = "$ETH9_INDEX" ] || return 1
    if [ "$ETH9_OWNED" = 1 ]; then
        case "$(ovnet_binding eth9)" in
            "$ETH9_DEV $ETH9_PEER"|'* 0.0.0.0') ;;
            *) return 1 ;;
        esac
    fi
    can_tick || return 1
    ip link del dev eth9 2>/dev/null
}
pick_p2p() {
    set -- $(ip -o -4 addr show 2>/dev/null | awk '$2 ~ /^p2p-[a-zA-Z0-9_-]+$/ && $3=="inet"{split($4,a,"/");print $2,a[1]}')
    [ "$#" = 2 ] || return 1
    P2P_DEV=$1
    P2P_LOCAL=$2
    set -- $(ip -4 neigh show dev "$P2P_DEV" 2>/dev/null | awk '/lladdr/ && $NF ~ /^(REACHABLE|STALE|DELAY|PROBE)$/ {for(i=2;i<NF;i++) if($i=="lladdr") print $1,$(i+1)}')
    [ "$#" = 2 ] || return 1
    P2P_PEER=$1
    P2P_MAC=$2
    return 0
}

ovnet_binding() {
    ip -d link show "$1" 2>/dev/null | awk '$1=="ovnet" && $2=="bind" && $4=="peerv4"{print $3,$5}'
}

repair_ovnet0() {
    [ -e /sys/class/net/ovnet0 ] || return 0
    ip -o -4 addr show dev ovnet0 2>/dev/null | grep -q ' inet ' || return 0
    old=$(ovnet_binding ovnet0)
    case "$old" in
        '* 0.0.0.0'|'* '*) ;;
        *) return 0 ;;
    esac
    pick_p2p || return 0
    case "$old" in
        '* 0.0.0.0'|"* $P2P_PEER") ;;
        *) return 0 ;;
    esac
    [ "$(get_setting system key_virtual_modem_working)" = "true,false" ] || return 0
    [ "$(get_setting system oplus.radio.data.share_available)" = "1" ] || return 0
    idle || return 0
    if ip link set dev ovnet0 type ovnet bind "$P2P_DEV" peerv4 "$P2P_PEER" 2>/dev/null; then
        log_i "Repaired ovnet0 binding"
    fi
}

ETH9_OWNED=0
ETH9_DEV=""
ETH9_PEER=""

tick_eth9() {
    sim=$(getprop gsm.sim.state)
    case "$sim" in LOADED,ABSENT|LOADED,UNKNOWN) ;; *) return 0 ;; esac

    if [ "$ETH9_OWNED" = "1" ]; then
        if [ ! -e /sys/class/net/eth9 ] || [ "$(cat /sys/class/net/eth9/ifindex 2>/dev/null)" != "$ETH9_INDEX" ]; then
            ETH9_OWNED=0
            return 0
        fi
        share=$(get_setting global VCOMM_SHARE_NETWORK)
        p2p=$(get_setting global oplus_virtual_p2p_state)
        if [ "$share" = "0" ] || [ "$p2p" = "0" ] || [ ! -e "/sys/class/net/$ETH9_DEV/ifindex" ]; then
            drop_own_eth9 || return 0
            ETH9_OWNED=0
            log_i "Released eth9 on share disconnect"
        fi
        return 0
    fi

    [ "$(get_setting global oplus_virtual_data_share_type)" != 1 ] || return 0
    [ ! -e /sys/class/net/eth9 ] && [ -e /sys/class/net/ovnet0 ] || return 0
    [ -z "$(ip -o -4 addr show dev ovnet0 2>/dev/null)" ] || return 0
    [ "$(get_setting global VCOMM_SHARE_NETWORK)" = "1" ] || return 0
    [ "$(get_setting global oplus_virtual_p2p_state)" = "1" ] || return 0
    [ "$(get_setting system key_virtual_modem_working)" = "true,false" ] || return 0
    [ "$(get_setting system oplus.radio.data.share_available)" = "0" ] || return 0
    pick_p2p || return 0
    idle || return 0

    if ip link add name eth9 type ovnet bind "$P2P_DEV" peerv4 "$P2P_PEER" 2>/dev/null; then
        ETH9_INDEX=$(cat /sys/class/net/eth9/ifindex 2>/dev/null)
        [ -n "$ETH9_INDEX" ] || return 0
        if [ "$(ovnet_binding eth9)" = "* 0.0.0.0" ]; then
            ip link set dev eth9 type ovnet bind "$P2P_DEV" peerv4 "$P2P_PEER" 2>/dev/null || true
        fi
        if [ "$(ovnet_binding eth9)" = "$P2P_DEV $P2P_PEER" ]; then
            ETH9_OWNED=1
            ETH9_DEV="$P2P_DEV"
            ETH9_PEER="$P2P_PEER"
            log_i "Created eth9 ovnet"
        else
            drop_own_eth9
        fi
    fi
}


# A screen-on rebuild can re-create ovnet0 after netd already tried to attach it,
# so the link is bound correctly but carries no address and no netId membership.
# Restore exactly what ConnectivityService would have installed; never restart the
# data call, and only after the state has persisted across two ticks.
OVNET_HEAL_ADDR="192.168.250.254/24 brd 192.168.250.255"
OVNET_HEAL_MISS=0

ovnet_netid() {
    dumpsys connectivity 2>/dev/null |
        sed -n 's/.*network{\([0-9]*\)}  handle{[0-9]*}  ni{MOBILE\[NR\] CONNECTED extra: ovnet}.*/\1/p' |
        head -1
}

heal_ovnet0() {
    if [ ! -e /sys/class/net/ovnet0 ] ||
       [ "$(get_setting global oplus_virtual_data_share_type)" != 1 ] ||
       [ "$(get_setting global oplus_virtual_p2p_state)" != 1 ] ||
       [ "$(get_setting global VCOMM_SHARE_NETWORK)" != 1 ] ||
       [ "$(get_setting system oplus.radio.data.share_available)" != 1 ] ||
       [ "$(get_setting system key_virtual_modem_working)" != "true,false" ] ||
       ! can_tick; then
        OVNET_HEAL_MISS=0
        return 0
    fi
    # Either the rebuild dropped the address, or netd never installed the routes.
    if ip -o -4 addr show dev ovnet0 2>/dev/null | grep -q ' inet ' &&
       [ -n "$(ip route show table ovnet0 2>/dev/null)" ]; then
        OVNET_HEAL_MISS=0
        return 0
    fi
    set -- $(ovnet_binding ovnet0)
    [ "$#" = 2 ] && [ -e "/sys/class/net/$1" ] || { OVNET_HEAL_MISS=0; return 0; }
    OVNET_HEAL_MISS=$((OVNET_HEAL_MISS+1))
    [ "$OVNET_HEAL_MISS" -ge 2 ] || return 0
    netid=$(ovnet_netid)
    [ -n "$netid" ] || return 0
    ip addr add $OVNET_HEAL_ADDR dev ovnet0 2>/dev/null
    ip link set dev ovnet0 up 2>/dev/null
    ndc network interface add "$netid" ovnet0 >/dev/null 2>&1
    ndc network route add "$netid" ovnet0 0.0.0.0/0 0.0.0.0 >/dev/null 2>&1
    ndc network route add "$netid" ovnet0 192.168.250.254/32 0.0.0.0 >/dev/null 2>&1
    OVNET_HEAL_MISS=0
    log_i "Restored ovnet0 on netId $netid after link rebuild"
}
