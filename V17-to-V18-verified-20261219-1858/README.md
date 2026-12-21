# CPDAY11 V17 → V18 增量 OTA

这是从 V17 升级到 V18 的官方增量 OTA 包，适用于酷派阔直板 CPDAY11 的 ColorOS 17 V17 基线。

## 包信息

- OTA 版本：V18（`latest_code: 18`）
- 来源版本：V17（`from_code: 17`）
- ZIP 大小：22,859,576 bytes
- ZIP SHA-256：`e85290a389e47fed6400aaf057d6a3fb5f294e48ffe553a0eac1104a113c530e`
- 包内分区：`product`、`system_ext`、`system`

## 使用方式

这是系统增量 OTA 包，交给系统更新器或作者的本地 OTA 入口使用。不要交给 KernelSU，也不要当作普通 ZIP 解压安装。

只适用于匹配的 V17 基线。升级前请备份重要资料，停用自用互联模块并断开设备互联。出现校验错误时停止，不要强行继续。

## 核验文件

- [核验记录](./核验记录.md)
- [inspection.json](./inspection.json)
- [SHA256SUMS](./SHA256SUMS)
- [OTA ZIP](./cpday11_v17_to_v18_delta_ota.zip)

这份包只包含作者提供的 V17 → V18 增量 OTA，不包含通信模块，也不包含 V19 固件补丁。
