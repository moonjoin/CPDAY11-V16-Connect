# V19 watcher 修改要点

保留 V19 的 IMS 服务控制和最终 owner/library 校验，只调整网络就绪条件。

## 需要放宽的条件

1. 无实体 SIM 判断接受：
   - `ABSENT,ABSENT`
   - `ABSENT,UNKNOWN`
   - `LOADED,ABSENT`
   - `LOADED,UNKNOWN`
2. 删除 `pick_p2p()` 中至少两条 ESTABLISHED TCP 的硬门槛。
3. 删除 eth9 创建前的硬门槛：
   - 最近出现 `VirtualDataSlave: getOvnetV6Addr failed! eth9`
   - `dumpsys ethernet` 已有静态 eth9 配置
   - 默认网络必须是 `none`
   - `data_client_connected()` 必须先成功
4. `network_ready()` 允许移动数据共享类型 `0`，不能只接受类型 `2`。
5. `calls_idle()` 保留，避免通话期间切换。

## 创建 eth9 的核心条件

```text
VCOMM_SHARE_NETWORK=1
存在 p2p-* 接口和对端邻居
key_virtual_modem_working=true,false
无实体 SIM
当前没有 eth9
当前没有正在使用的 ovnet0 地址
两路通话空闲
```

## 仍要保留的 V19 校验

- `cpday11_vril0_ims` 和 `cpday11_vril1_ims` 都在运行
- `lib-virtual-modem-mtk-ims-aidl.so` 两路都映射成功
- `vircomm1/2` 和 `slot1/slot2` owner 对得上
- 接管失败时使用 V19 的 `vims_cmd` 回退流程
