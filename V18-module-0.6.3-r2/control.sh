native_ready() {
    [ "$(getprop sys.boot_completed)" = 1 ] &&
    [ "$(getprop sys.cpday11.wide_receiver)" = 1 ] &&
    [ "$(getprop init.svc.cpday11_vcomm_watch)" = running ] &&
    [ -z "$(getprop sys.cpday11.vims_takeover)" ] &&
    [ "$(getprop init.svc.cpday11_vril0)" = running ] &&
    [ "$(getprop init.svc.cpday11_vril1)" = running ]
}

take_watch() {
    local wait checks
    checks=0
    while :; do
        enabled && native_ready || return 1
        # Boot may briefly have incomplete Settings/Telephony responses. Wait for
        # a clean sample, never override an active share or a stock takeover.
        if no_card && disconnected && idle && PAIR=$(providers); then break; fi
        checks=$((checks+1))
        [ "$checks" -lt 10 ] || return 1
        sleep 2
    done
    PHONE=$(pidof com.android.phone) && valid_pid "$PHONE" || return 1
    MTK=$(pidof mtkfusionrild) && valid_pid "$MTK" || return 1
    enabled && no_card && disconnected && idle && native_ready || return 1
    setprop ctl.stop cpday11_vcomm_watch || return 1
    stopped_by_us=1
    wait=0
    while [ "$(getprop init.svc.cpday11_vcomm_watch)" != stopped ]; do
        wait=$((wait+1))
        [ "$wait" -lt 25 ] || return 1
        sleep 0.2
    done
    steady && [ "$(providers)" = "$PAIR" ] && steady
}

# Returning the stock watcher while sharing may trigger its radio switch. Leave
# that to a clean boot if already connected, in a call, or after an IMS failure.
restore_idle() {
    local n
    [ "$stopped_by_us" = 1 ] || return 0
    if [ "$(getprop init.svc.cpday11_vcomm_watch)" = running ]; then
        echo '系统网络检查已在运行'
        return 0
    fi
    if [ ! -e pending ] && [ "$(getprop init.svc.cpday11_vcomm_watch)" = stopped ] &&
       [ -z "$(getprop sys.cpday11.vims_takeover)" ] && no_card && disconnected &&
       idle && setprop ctl.start cpday11_vcomm_watch; then
        n=0
        while [ "$n" -lt 5 ]; do
            sleep 1
            if [ "$(getprop init.svc.cpday11_vcomm_watch)" = running ]; then
                echo '系统网络检查已恢复'
                return 0
            fi
            n=$((n+1))
        done
    fi
    echo '未确认系统网络检查恢复。请停用模块，断开互联后完整重启。'
}

can_tick() {
    enabled &&
    [ "$(getprop init.svc.cpday11_vcomm_watch)" = stopped ] &&
    [ -z "$(getprop sys.cpday11.vims_takeover)" ] &&
    [ "$(getprop sys.cpday11.wide_receiver)" = 1 ] &&
    [ "$(getprop persist.cpbus.device_type)" = tablet ]
}

supervise() {
    local n
    stopped_by_us=0
    [ ! -e /dev/cpday11_watch062_once ] && enabled || return 0
    n=0
    until native_ready; do
        n=$((n+1))
        if [ "$n" -ge 120 ] || ! enabled || [ -n "$(getprop sys.cpday11.vims_takeover)" ]; then
            echo '未等到 V18 原生服务或已进入切换，跳过本次启动'
            return 0
        fi
        sleep 1
    done
    n=0
    until compatible; do
        n=$((n+1))
        if [ "$n" -ge 3 ] || ! native_ready || ! enabled; then
            echo '固件、模式、插件或旧模块检查未通过，保留原生服务'
            return 0
        fi
        sleep 2
    done
    trap 'restore_idle' EXIT
    trap 'exit 1' HUP INT TERM
    if ! take_watch; then
        echo '未能安全接手网络检查，等待下一次完整重启'
        return 0
    fi
    echo 'V18 网络检查已接手，22 个服务和 12 个接口均由原生虚拟基带提供'
    # One supervisor, no orphaned background operation. Pair only after readiness.
    reconnect || echo 'IMS 未确认两路连接，本次启动不再尝试'
    echo '启动检查完成，开始维护网络'
    while can_tick; do
        repair_ovnet0
        can_tick || break
        heal_ovnet0
        can_tick || break
        tick_eth9
        sleep 3
    done
    echo '停止网络检查'
}
