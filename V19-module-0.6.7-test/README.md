# CPDAY11 V19 模块 0.6.7-test（未实机验证）

这一版只验证一个假设，所以是测试版。**没有在任何真机上跑过**，全部依据是 V19 的 OTA 代码和 0.6.5-r3 的实机日志。

## 要验证的假设

V19 的 ovnet 内核驱动 `oplus_network_vnet.ko` 可能从来没有被加载过。

V19 的 init rc 里，驱动和服务绑在同一个触发器上：

```
on property:sys.cpday11.start_vcomm=1
    insmod /system_ext/lib/modules/oplus_network_vnet.ko
    start cpday11_dmtp
    start cpday11_widenet
```

- 置位 `sys.cpday11.start_vcomm` 的只有 `cpday11_post_boot.sh`
- V19 上这个脚本的通信段被 SELinux 挡住（实机报 `entrypoint` 拒绝），这一行没跑到
- 之前所有模块版本（0.6.5 / 0.6.6 / r2 / r3 / r4）都是用 `setprop ctl.start` 逐个直接拉服务，**绕过了这个触发器**。全系列没有一处 `insmod`
- 没有驱动 → 内核里没有 `ovnet` 这种网卡类型 → 谁都建不出 `ovnet0` / `eth9`，root 也不行

这能解释实机看到的主要现象：P2P 组明明建好了（酷派 `192.168.49.1`、一加 `192.168.49.100`），但全程没有 `ovnet0` / `eth9`，`oplus_virtual_p2p_state` 一直是 0，`isP2Pconnect=false`。当时手工建 eth9 失败，报错未记录，不能作为依据。

## 0.6.7 改了什么

1. **显式加载 vnet 驱动**：先 `setprop sys.cpday11.start_vcomm 1` 走原生触发器（让 init 按原顺序做 insmod + dmtp + widenet），10 秒内没生效就直接 `insmod` 兜底。
2. **放宽 `tick_eth9` 的无卡判断**：0.6.6 只接受 `LOADED,ABSENT` / `LOADED,UNKNOWN`，而 V19 实机报的是 `ABSENT,ABSENT`，导致这段逻辑在 V19 上从来没执行过。现在接受四种无实体卡状态。
3. **新增 `diag.sh`**：无论成功还是失败，都会写一份 `diag.txt`。
4. **兼容检查失败会写明是哪一项**：0.6.6 失败只打印一句「检查未通过」，别人测的时候看不出原因。

没动的：watcher 的门槛沿用 0.6.6，SELinux 规则沿用 r4，插件沿用 0.6.4-v19。

## 装之前

- 必须已经升到 V19（`ro.cpday11.ota.version=19`）
- 需要 KernelSU 和 LSPosed
- **先卸载旧的 `local.vtrace` 插件**。配套的 `local.vtrace-0.6.4-v19-test.apk` 是临时测试证书签的，不能覆盖安装
- 停用其它所有 `cpday11_*` 模块

## 安装

1. LSPosed 里卸载旧的 `local.vtrace`，完整重启
2. 装 `local.vtrace-0.6.4-v19-test.apk`，在 LSPosed 里勾选，作用域照原来
3. KernelSU 装 `CPDAY11-V19-Connect-0.6.7-test-KernelSU.zip`
4. 完整重启

## 测试

1. 一加打开通信共享，用移动数据
2. 酷派**关掉自己的 Wi-Fi**（不要连路由器）
3. 在酷派上打开一个网页
4. 无论成不成，都做下面两步：
   - KernelSU → 模块 → 点「操作」，把输出截图
   - 把 `/data/adb/modules/cpday11_connect19/diag.txt` 全文发回

## `diag.txt` 里最关键的三行

```
sys.cpday11.start_vcomm        = 1 还是空
/sys/module/oplus_network_vnet = yes 还是 no
ko file present                = yes 还是 no
```

这三行直接决定假设成立还是不成立。

## 失败怎么办

停用模块，完整重启。模块不改分区、不覆盖系统文件，最坏情况是不生效。

## 已知限制

- 未实机验证
- 如果你的 V19 版本号不是 `C.2408110_32b86a_32b86b`，模块会拒绝运行，并在 `diag.txt` 的 `COMPAT_FAIL` 里写明是哪一项。**这种情况也请把 `diag.txt` 发回**，同样是有用的信息
- 插件是临时测试签名，不是原来的 VTrace 证书
- 投屏、小窗这类功能这一版没有碰

## 文件

| 文件 | 说明 |
|---|---|
| `CPDAY11-V19-Connect-0.6.7-test-KernelSU.zip` | KernelSU 模块 |
| `local.vtrace-0.6.4-v19-test.apk` | LSPosed 插件，临时测试签名 |
| `SHA256SUMS` | 校验值 |
