# CPDAY11 V19 固件通信补丁 0.1

这是一份给 V19 固件作者参考的源码补丁，针对 ColorOS 17 的 CPDAY11 / OPD2409 通信共享问题。

## 重点

- V19 的 `cpday11_post_boot.sh` 通信启动逻辑仍在，但 `cpday11_pad_ctl` 的 SELinux 启动域和最终文件标签需要核对。
- V19 的 `cpday11_vcomm_watch.sh` 比 V18 多了几层硬门槛，移动数据共享时容易不触发 eth9 和 IMS。
- 保留 V19 的 IMS 服务和 `vims_cmd` 接口，只移植 V18 已验证的网络判断。

## 给作者的使用方式

1. 阅读 `制作说明.md` 和 `cpday11_vcomm_watch-v19修改要点.md`。
2. 将 `V19-firmware.patch` 中的 watcher 修改合并到自己的 V19 system_ext 源码。
3. 将 `sepolicy-cpday11_pad_ctl.cil.patch` 合并到最终编译的 SELinux policy。
4. 核对 `file_contexts-cpday11_pad_ctl.patch` 是否进入最终 `file_contexts.bin`。
5. 保留 V19 的 `cpday11_vril0_ims`、`cpday11_vril1_ims` 和 `vims_cmd` 控制接口。

## 注意

这个目录不是手机可直接刷入的 ZIP。源码 ZIP 仅用于查看和合并。当前只完成了电脑侧静态验证，尚未在完整重打包后的 V19 镜像上实机验证。

[源码 ZIP](./CPDAY11-V19-firmware-patch-0.1-source.zip) · [完整差异](./V19-firmware.patch) · [验证报告](./验证报告.txt)
