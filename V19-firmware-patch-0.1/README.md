# CPDAY11 V19 固件通信补丁 0.1

这是一份给 V19 固件作者参考的源码补丁，针对 ColorOS 17 的 CPDAY11 / OPD2409 通信共享问题。

## 重点

- V19 的 `cpday11_post_boot.sh` 通信启动逻辑仍在，但 `cpday11_pad_ctl` 的 SELinux 启动域和最终文件标签需要核对。
- V19 的 `cpday11_vcomm_watch.sh` 比 V18 多了几层硬门槛，移动数据共享时容易不触发 eth9 和 IMS。
- 保留 V19 的 IMS 服务和 `vims_cmd` 接口，只移植 V18 已验证的网络判断。
- 另请确认 `oplus_network_vnet.ko` 是否真的被 insmod，详见下面「补充」一节。

## 补充（2026-12-22）：请一并确认 ovnet 内核驱动是否加载

这份补丁 0.1 的验证全部是电脑侧静态检查，没有覆盖到一条更靠下的链路。

V19 的 `cpday11_connect.rc` 把驱动加载和服务启动绑在同一个触发器上：

```
on property:sys.cpday11.start_vcomm=1
    insmod /system_ext/lib/modules/oplus_network_vnet.ko
    start cpday11_dmtp
    start cpday11_widenet
```

置位 `sys.cpday11.start_vcomm` 的只有 `cpday11_post_boot.sh`。如果 post_boot 因为 SELinux 没有真正执行，这条触发器不会触发，`oplus_network_vnet.ko` 也不会被 insmod。此时内核里没有 `ovnet` 这种网卡类型，`ovnet0` 和 `eth9` 无法被创建，root 权限同样不行。

实机表现是：P2P 组已经建立（本机 `192.168.49.1`，对端 `192.168.49.100`），共享开关已打开，但全程没有任何共享网卡，`oplus_virtual_p2p_state` 一直是 0，日志里 `isP2Pconnect=false`。

建议在合并后额外确认三件事：

1. 开机后 `getprop sys.cpday11.start_vcomm` 是否为 1
2. `lsmod | grep vnet`，或 `/sys/module/oplus_network_vnet` 是否存在
3. `getprop init.svc.cpday11_widenet` 是否为 running

另外，V19 watcher 里 `[ "$(svc_state cpday11_widenet)" = "running" ] || return 0` 是 IMS 接管的前置条件。在 widenet 确实启动之前，这条门槛会一直挡住 IMS 接管；本补丁保留了它，没有改动。

如果 SELinux 这条路一时难以修通，替代做法是让驱动加载不再依赖 post_boot，例如在 rc 里另加一处不依赖该属性的 insmod，或由其它服务在启动时加载。

这一条目前是推断，尚未在 V19 实机上直接验证；上面三条命令即可证实或推翻。

## 给作者的使用方式

1. 阅读 `制作说明.md` 和 `cpday11_vcomm_watch-v19修改要点.md`。
2. 将 `V19-firmware.patch` 中的 watcher 修改合并到自己的 V19 system_ext 源码。
3. 将 `sepolicy-cpday11_pad_ctl.cil.patch` 合并到最终编译的 SELinux policy。
4. 核对 `file_contexts-cpday11_pad_ctl.patch` 是否进入最终 `file_contexts.bin`。
5. 保留 V19 的 `cpday11_vril0_ims`、`cpday11_vril1_ims` 和 `vims_cmd` 控制接口。

## 注意

这个目录不是手机可直接刷入的 ZIP。源码 ZIP 仅用于查看和合并。当前只完成了电脑侧静态验证，尚未在完整重打包后的 V19 镜像上实机验证。

[源码 ZIP](./CPDAY11-V19-firmware-patch-0.1-source.zip) · [完整差异](./V19-firmware.patch) · [验证报告](./验证报告.txt)
