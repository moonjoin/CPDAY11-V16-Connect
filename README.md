# 酷派阔直板 CPDAY11 · ColorOS 17 跨屏互联

在酷派阔直板上使用手机的网络、接收普通短信，也可以把手机画面投到酷派上，反控手机或放大全屏。**先看酷派的固件版本，再选安装包。** 仓库名保留了最早的 V16，V21 起的同底包用户请看 [0.8.1 自适应版安装和 OTA 更新指南](Adaptive-081.md)。

> 需要从旧版本逐步升到 V18？先看 [V15 → V18 升级路径](V15-V18-升级路径.md)。

| 酷派的固件 | 安装说明与下载 |
| --- | --- |
| **V21 起，同底包** | [以后系统怎么升](Adaptive-081.md) · [下载 0.8.1 自适应测试版](https://github.com/moonjoin/CPDAY11-V16-Connect/releases/tag/v0.8.1) · V21～V25 已离线校验，后续版本依文件判断，待真机验证 |
| V21 / V22 / V23 / V24 旧版 | [怎么更新系统和模块](V21-V24.md) · [下载 0.7.4 通用测试版](https://github.com/moonjoin/CPDAY11-V16-Connect/releases/tag/v0.7.4) · 已离线校验，待真机测试 |
| V21 / V22 / V23 旧版 | [怎么更新系统和模块](V21-V23.md) · [下载 0.7.3 通用测试版](https://github.com/moonjoin/CPDAY11-V16-Connect/releases/tag/v0.7.3) · 已离线校验，待真机测试 |
| V21 / V22 旧版 | [安装说明和实测结果](V21-V22.md) · [下载 0.7.2 通用测试版](https://github.com/moonjoin/CPDAY11-V16-Connect/releases/tag/v0.7.2) · APK 和 ZIP 都要更新到 0.7.2 |
| **V18** | [下载 0.6.3 测试版](https://github.com/moonjoin/CPDAY11-V16-Connect/releases/tag/v0.6.3) · 按本页步骤安装 |
| V17 | [V17 安装说明](V17.md) · [下载 0.6.1](https://github.com/moonjoin/CPDAY11-V16-Connect/releases/tag/v0.6.1) |
| V16 | [V16 安装说明](V16.md) · [下载 0.6.0-rc2](https://github.com/moonjoin/CPDAY11-V16-Connect/releases/tag/v0.6.0-rc2) |

**升级 V25 请换 ZIP。** 已装 0.8.0 APK 的保留它，只换 KernelSU ZIP 到 0.8.1。先断开互联，关掉 KernelSU 和 LSPosed 里的通信模块，完整重启。用系统 OTA 升级并按提示重启。确认 Root 和框架正常，开回插件，安装并启用新 ZIP，完整重启后点「执行」看结果。已在 V25 就跳过 OTA。

**V22 + 0.7.2 实测**　无卡酷派搭配一加，重启后自动加载，移动数据上网、收短信、接听来电和双向通话都正常。V21 已通过 0.7.2 离线校验，实机验证的是 0.7.1。

## V18 安装前先看

- **仅适用于酷派阔直板 CPDAY11。** 请确认已刷入酷安作者「薯条也变成了土豆」的 [ColorOS 17 正式版（Pad+手机融合版）](https://www.coolapk.com/feed/75577242)，并通过系统 OTA 升到 **V18**。使用**平板模式**，酷派里**不要插实体 SIM 卡**。
- **酷派阔直板需要 Root**。确认 KernelSU、Zygisk Next 和 LSPosed 都在运行。只装了管理器还不够。
- **配对的 OPPO、一加或真我（realme）手机**用自带的跨屏互联，SIM 卡留在手机里。手机无需 Root，也不用安装这里的文件。请先确认手机有「通信共享」功能。本次实测用的是一加手机。

> [!WARNING]
> 这是测试版，会调整网络和电话服务，可能出现短暂断网、通话异常或启动失败。请先备份重要资料，准备好恢复办法。只连接自己信任的设备，共享后酷派可能收到来电和短信，也可能消耗手机流量。

<details>
<summary>不确定是不是 V18，或者准备升级系统？</summary>

只看「ColorOS 17」无法判断 V 编号。可以在系统更新页查看，或用电脑执行 `adb shell getprop ro.cpday11.ota.version`，显示 `18` 才选本页的包。无需手动切换 A/B 槽。

旧版系统升级入口有 [V10 至 V15 升级到 V16](https://github.com/moonjoin/CPDAY11-V16-Connect/releases/tag/ota-v16) 和 [V16 升级到 V17](https://github.com/moonjoin/CPDAY11-V16-Connect/releases/tag/ota-v17)。升级前按对应版本说明清退旧模块。V17 升 V18 请用固件作者提供的系统更新。本次发布不含 V18 系统包。

</details>

## 第一次安装 V18 增强包

**下载下面的 APK 和 ZIP，两个都装在酷派阔直板上，先装 APK。** 如果在 GitHub 发布页下载，跳过自动生成的 Source code。[SHA256SUMS.txt](https://github.com/moonjoin/CPDAY11-V16-Connect/releases/download/v0.6.3/SHA256SUMS.txt) 供核对文件用，无需安装。

1. **先结束通话，断开两台设备的互联。** 不用解绑。装过旧版的，请停用旧的 KernelSU 互联模块和独立小窗插件，完整重启后再继续。不要同时运行两套互联模块。
2. **安装插件**　下载 [local.vtrace-0.6.3.apk](https://github.com/moonjoin/CPDAY11-V16-Connect/releases/download/v0.6.3/local.vtrace-0.6.3.apk)，像安装普通应用一样安装。进入 LSPosed，启用「酷派阔直板 · 通信与投屏」。在这个插件里只勾下面三项，名称有差异时按包名找。
   - 电话服务（`com.android.phone`）
   - 平板互联服务（`com.oplus.padconnect`）
   - 系统子系统（`com.oplus.subsys`）
3. **安装模块**　下载 [CPDAY11-V18-Connect-0.6.3-test-KernelSU.zip](https://github.com/moonjoin/CPDAY11-V16-Connect/releases/download/v0.6.3/CPDAY11-V18-Connect-0.6.3-test-KernelSU.zip)，打开 KernelSU → 模块，选中刚下载的 ZIP。不用解压，也不要交给系统更新器。安装成功后完整重启酷派一次。
4. **先别连手机。** 解锁酷派，等一两分钟。在 KernelSU 里点本模块的「操作」，看到「启动检查完成，开始维护网络」后，再看上面有没有「IMS 两路已连接」或「IMS 客户端已连接两路」。这两句出现任意一句，就可以连接手机，按两边的提示打开通信共享。

## 装好后怎么试

- **上网**　保留两边的 WLAN 总开关，让酷派断开自己的路由器，打开一个新网页。再让手机从 Wi-Fi 切到移动数据，看看酷派能否继续上网。
- **投屏**　打开「手机投屏」，点小窗里的「⋯ → 完全全屏」。退出时点黑边上的「⋯」，或从屏幕边缘向内滑一点，停约 0.3 秒。
- **电话和短信**　可以用另一部手机给配对手机拨普通电话、发普通短信，在酷派上检查接听、双向声音和收信。

### 这版测到了哪一步

- **0.6.3 实测通过**　共享手机的 Wi-Fi、断开重连后上网、从 Wi-Fi 切到 4G 上网，以及接收普通短信。
- **来电和投屏**　此前在 V18 临时方案下，来电能接听，双方都有声音。0.6.3 已确认开机后两路电话服务自动连上，重启后的实际通话还没复测。投屏、反控和全屏沿用旧版功能，本次也没复测。
- **还没验证**　从流量切回 Wi-Fi、长期待机、主动拨号、发短信，以及其他手机组合。

<details>
<summary>0.6.3 改了什么？</summary>

V18 已经自带网络驱动、虚拟基带和通信库。本版直接使用这些组件，不再打包旧版基带和驱动。

- 无实体卡时，插件核对两个卡槽的状态，帮助系统加载虚拟卡。
- 系统给流量网卡 `ovnet0` 配地址时，网卡可能还没建好。配置失败后插件沿用原地址，最多再试两次。
- 开机核对虚拟基带提供的服务，避免重复切换。只有确认两路 IMS 都没连上、电话空闲且互联断开时，才尝试重启一次 IMS 客户端。

</details>

## 出问题怎么办

如果安装器报固件不匹配，或开机后提示「未能安全接手」「IMS 未确认」，先停下来，保留提示文字，不要强行跳过检查或反复重启。

想恢复原生功能，先结束通话、断开互联，在 LSPosed 关闭本插件，在 KernelSU 停用 V18 互联模块，再完整重启酷派。插实体卡、切手机模式或下次 OTA 前，也请先恢复原生状态。

[反馈问题](https://github.com/moonjoin/CPDAY11-V16-Connect/issues)时请写明固件版本、配对手机型号、使用 Wi-Fi 还是移动数据，以及卡在哪一步。请隐去手机号、验证码、短信内容和设备标识，不要上传完整日志或个人备份。

第三方固件及组件归原作者和各自权利人所有。


## V19 固件补丁

V19 原生通信共享仍有启动和网络判断问题。这里提供一份电脑验证过的固件源码补丁，供固件作者把通信启动、eth9/ovnet 网络恢复和 SELinux 权限直接合并进固件。

- [V19 固件补丁 0.1](V19-firmware-patch-0.1/)
- [源码 ZIP](V19-firmware-patch-0.1/CPDAY11-V19-firmware-patch-0.1-source.zip)

这不是手机可直接刷入的 ZIP，需要在作者的固件环境中重新编译 system_ext、file_contexts.bin 和 SELinux policy。


## V19 模块 0.6.7-test（未实机验证）

给已经升到 V19 的机器用的 KernelSU 模块测试版，只验证一个假设：V19 的 ovnet 内核驱动可能从未加载，导致建不出 `ovnet0` / `eth9`。

- [模块说明、安装步骤与回传方式](V19-module-0.6.7-test/)
- [KernelSU 模块](V19-module-0.6.7-test/CPDAY11-V19-Connect-0.6.7-test-KernelSU.zip)
- [LSPosed 插件（临时测试签名）](V19-module-0.6.7-test/local.vtrace-0.6.4-v19-test.apk)

这一版没有在任何真机上跑过，请按目录里的说明安装，并把 `diag.txt` 发回。配套插件是临时测试证书签名，安装前要先卸载旧的 `local.vtrace`。


## V18 模块 0.6.3-r2（关键代码记录）

V18 模块 0.6.3 的分支修订，修的是「息屏释放 P2P 后亮屏恢复时共享网络假通 30~60 秒」。实测假通窗口压到 5~6 秒。

- [根因、修复方法、实测证据与已知缺口](V18-module-0.6.3-r2/)
- [相对 0.6.3 的完整差异](V18-module-0.6.3-r2/0.6.3-to-r2.patch)

只上传了关键代码和差异，没有可安装的 ZIP。插件未改，仍是 0.6.3。


## V17 → V18 系统 OTA

本仓库也保存了一份已核验的 V17 → V18 官方增量 OTA 包。它是系统升级包，不是 KernelSU 模块。

- [V17 → V18 OTA 说明与下载](V17-to-V18-verified-20261219-1858/)
