# CPDAY11 V18 模块 0.6.3-r2（关键代码记录）

这是 V18 模块 0.6.3 的一个分支修订，只改了一件事：**息屏释放 P2P 之后，亮屏恢复时共享网络会「假通」30~60 秒**。

本目录只放关键代码和差异，**没有可安装的 ZIP**。原因见最后一节。

## 相对 0.6.3 改了哪三个文件

`0.6.3-to-r2.patch` 是完整差异，一共三个文件：

| 文件 | 改动 |
|---|---|
| `network.sh` | 新增 `OVNET_HEAL_ADDR`、`ovnet_netid()`、`heal_ovnet0()` |
| `control.sh` | `supervise()` 主循环里插入 `heal_ovnet0` 调用 |
| `module.prop` | `version=0.6.3-r2`、`versionCode=64` |

**插件没有改**，仍是 `local.vtrace` 0.6.3，sha256 `7a07821f5525343fd7a311fb1bd2371628725b005cc510af63d914fc83e771b2`。

`network.sh` 不是手写的，由 `063/build-ks.py` 的 `network()` 从固定的 OTA 证据生成
（`evidence/cpday11_vcomm_watch.sh.txt`，sha256 `d401041a57eccad55a385d5b5a9a9f281186ea616760ceb287b6d116daf1f809`），
在此基础上追加了 `heal_ovnet0`。

## 根因

设备：CPDAY11 / OPD2409，`ro.board.platform=mt6789`，Android 17 (sdk 37)，
`ro.build.version.incremental=C.2408110_32b86a_32b86b`。全程无线：Wi-Fi P2P（`p2p-p2p0-N`，192.168.49.1/24）+ `ovnet0`（192.168.250.254/24）。

原生行为是息屏 60 秒释放 P2P 省电（`P2pChannelSlave` 的 `DISABLE_P2P_DELAY_TIME=60000`）。**这个行为是对的，保留。** 问题出在亮屏重建：

1. 亮屏重建时，第 1 次 `NetworkCommand.setInterfaceAddressUp` 用的是**上一轮残留的 ovnet 绑定信息**，
   `ovnet_newlink` 绑到错误对端 `peerv4 192.168.199.2`（正确对端是 `192.168.49.100`）。
   `VirtualDataSlave$DataReadyState.setCellNetworkInfo` 是 `setInterfaceAddressUp` 在整个 dex 里的**唯一调用点**，
   顺序固定为 `setInterfaceAddressUp` → `startIpClient` → `setDeviceBindInfo` → `getOvnetV6Addr` → `dataCallResponseAfterNetworkInfo`。
2. 插件重试（第 2 次）能 readback=READY，但绑定仍然是错的。
3. 系统随后追发第 3 次调用 → 驱动 `ovnet_dellink` + `ovnet_newlink`，这次绑对了，**但异步约 120ms**。
4. ConnectivityService 恰好在这 120ms 窗口内执行 `Adding iface ovnet0 to network N` → netd `cannot find interface ovnet0`，
   随后 4 条 route add 全部 `interface ovnet0 not assigned to any netId`。
5. 重建后的网卡没有 IPv4 地址，netd 不再重试 → **假通 30~60 秒**。

对照实验（8 次尝试）：

- 第 1 次绑到 `192.168.199.2` → 必然出现第 3 次调用 → 必然假通
- 第 1 次绑到 `192.168.49.100` → 没有第 3 次调用 → 正常

## 修复方法

不重启数据呼叫，不跟原生状态机抢。等原生重建做完后，补齐 ConnectivityService 本该装上的三样东西：

```sh
ip addr add 192.168.250.254/24 brd 192.168.250.255 dev ovnet0
ip link set dev ovnet0 up
ndc network interface add "$netid" ovnet0
ndc network route add "$netid" ovnet0 0.0.0.0/0 0.0.0.0
ndc network route add "$netid" ovnet0 192.168.250.254/32 0.0.0.0
```

`netid` 从 `dumpsys connectivity` 里取 `ni{MOBILE[NR] CONNECTED extra: ovnet}` 那一行的 `network{N}`。

### 判据与防误伤

只在下面这些条件**全部**成立时才动手：

- `ovnet0` 存在
- `oplus_virtual_data_share_type=1`、`oplus_virtual_p2p_state=1`、`VCOMM_SHARE_NETWORK=1`
- `oplus.radio.data.share_available=1`、`key_virtual_modem_working=true,false`
- `can_tick()` 为真（模块在管、原生 watcher 已停）
- `ovnet0` **没有** IPv4 地址，**或** `ip route show table ovnet0` 为空
- 绑定信息指向的 P2P 网卡仍然存在
- **连续 2 次 tick（约 3 秒）都成立**

最后一条是必须的：实测开机过程中出现过 2 秒的瞬态 `addr=0 routes=0`，随后自愈。
`OVNET_HEAL_MISS` 计数就是为此，连续两次才动手，实测未误伤。

## 实测证据

| 验证 | 结果 |
|---|---|
| 模拟复现 + 手工补三样 | 两次真实假通（netId 218、223），三条 `ndc` 全 `200 success`，ping 25~47ms、DNS 34~45ms |
| 模块侧热更新后真实验证 | 23:57:14 日志 `Restored ovnet0 on netId 253 after link rebuild`，假通窗口 **30~60 秒 → 5~6 秒** |
| 防误伤 | 开机 2 秒瞬态 `addr=0 routes=0`，2 秒后自愈，healer 未动作 |

## 关键否定结论（别再走这条路）

1. **只补 IPv4 地址不够。** 补地址后 `ping -I ovnet0` 通（35~49ms），但系统默认路由 `Network is unreachable`、DNS 失败。
   缺的是 netd 侧的接口归属 + per-network 路由。
2. **`svc data off/on` 救不回来。**
3. **`settings put global oplus_virtual_data_share_type 1` 救不回来。** 直接改 setting 值不触发系统真正的拆除流程。
4. **原生不会自愈。** 半残状态实测 3 分钟无变化，原生 watcher 卡在 `sys.cpday11.vims_takeover=3` 也不修。

## 已知不覆盖的场景

**开着共享时重启平板**，会卡成半残且不自愈。原因：

- `heal_ovnet0()` 硬性要求 `oplus_virtual_data_share_type=1`，而半残状态是 `ty=0`
- 模块的 `native_ready()` 硬性要求 `sys.cpday11.vims_takeover` 为空，而半残时它是 `3`

重启四次对照：

- 手机在共享时重启 → 原生 watcher 把链路接成半残，模块不插手，3 分钟不自愈
- 手机没在共享时重启 → 模块 20 秒内接手，一切正常

**这个缺口没有修。** 修的方向是：允许模块在「链路存在但不可用」时接手
（判据：`ovnet0` 无 IPv4 地址且 `dumpsys connectivity` 里没有 `extra: ovnet`，连续 2 次成立），
同时放宽 `heal_ovnet0()` 的 `ty=1` 要求和 `native_ready()` 的 `vims_takeover` 要求。
改动会连带影响 `test/ks_host.py` 里 `mode=shared` / `p2p` 用例的预期（那些用例现在预期模块**不得**接手）。

## 一个可用的手动兜底

半残时**手动断开通信共享再手动连上**能救回来。机制：手动断开触发系统完整拆除
（`ovnet_dellink`，`share_available` / `ty` / `p2p` 全归 0），这一瞬间模块的 `disconnected()` 门禁成立，
模块接手，重连时链路按正确顺序建。恢复后可见 `vims_takeover=<空>`、`init.svc.cpday11_vcomm_watch=stopped`（模块在管）。

## 怎么验证 / 回退

验证：装上后息屏 60 秒以上再亮屏，看 `logcat -s CPD063` 里有没有 `Restored ovnet0 on netId N after link rebuild`，
以及假通窗口是否在 10 秒内。

回退：把 `network.sh` / `control.sh` 换回 0.6.3 版本，`files.sha` 重算，重启。

## 关于「为什么没有可安装 ZIP」

这个修复只在两处存在过：本地源码目录，和一台 V18 平板的模块目录（热更新，原文件备份在
`/data/adb/cpday11_backup_063/`）。已发布的 0.6.3 交接包**不含**这个修复
（交接包内 `network.sh` 的 `heal_ovnet0` 命中 0 次）。

本目录按「关键代码 + 差异」上传，方便其它 agent 直接读取和复现。
如果要出可安装包，需要用 `063/build-ks.py` 重新构建；该脚本的非测试模式会先跑
`test/verify.py`，需要 `BT` / `TMP` / `OLD_PHONE` / `PAD` 四个环境变量和对应的原始 APK 产物。

## 文件

| 文件 | 说明 |
|---|---|
| `0.6.3-to-r2.patch` | 相对 0.6.3 的完整差异，只有三个文件 |
| `network.sh` | r2 完整文件（含 `heal_ovnet0`） |
| `control.sh` | r2 完整文件（`supervise()` 调用 `heal_ovnet0`） |
| `module.prop` | 版本号 0.6.3-r2 / 64 |
