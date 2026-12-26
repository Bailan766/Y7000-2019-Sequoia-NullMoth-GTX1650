# Lenovo Legion Y7000 2019 — macOS Sequoia 15.8.4 (OpenCore 1.0.8 + NullMoth GTX 1650)

针对 **联想拯救者 Y7000 2019**（`i7-9750H` / `GTX 1650` 直连 / `Intel AC9560` / `ALC257` / `RTL8111`）的 **macOS Sequoia 15.8.4** 全离线黑苹果配置与自动化安装脚本集合。

> ⚠️ **使用前必改三码（SMBIOS / ROM）**  
> 本公开仓库中的所有 `config*.plist` 已对个人 `SystemSerialNumber`、`MLB`、`SystemUUID` 和有线网卡 `ROM` 做脱敏占位处理。  
> 登录 Apple ID / iServices 前，请使用 `UnPlugged/装完后工具/GenSMBIOS-master.zip` 重新生成 `MacBookPro15,1` 三码，并填入你本机的实际网卡 MAC 作为 `ROM`。

---

## 硬件适配与设计亮点

| 硬件 | 方案 / 状态 | 说明 |
| --- | --- | --- |
| CPU | `Intel Core i7-9750H` | `SSDT-PLUG.aml` + `AppleXcpmCfgLock=true` |
| 独显 | `NVIDIA GeForce GTX 1650` (`10DE:1F91`) | BIOS `Discrete Graphics` 直连模式：VESA 装机，进桌面后离线装 **NullMoth 3.4.1** 驱动 |
| 系统盘（推荐） | **WD Blue 250GB SATA SSD**（2.5 寸内置位 / RTL9201 硬盘盒） | 启用 `ThirdPartyDrives=true`、`SetApfsTrimTimeout=-1` |
| 内置 NVMe（PM981） | `SAMSUNG MZVLB512HAJQ-000H2` | 仅留给 Windows；所有 macOS 配置均注入 **`nvme=-1`** 彻底隔离，避免 PM981 在 Sequoia 下假死 |
| 无线网卡 | `Intel Wireless-AC 9560` | 安装期关闭；最终独显配置启用 `AirportItlwm.kext`（v2.4.0 Sequoia VTD 构建），另备 `itlwm` + `HeliPort.dmg` |
| 有线网卡 | `Realtek RTL8111` | `RealtekRTL8111.kext` v3.0.4 |
| 声卡 | `Realtek ALC257` | `AppleALC.kext` v1.9.8，`layout-id=11`（无声可试 `18`） |
| 键鼠 / 触控板 | PS/2 键盘 + I2C HID | `VoodooPS2Controller` + `VoodooPS2Keyboard`、`VoodooI2C` + `VoodooI2CHID` |
| 蓝牙 | Intel CNVi | 安装与初版默认禁用以避开 Recovery HID 卡点，需要时可自行启用测试 |

---

## 仓库目录结构

- **`OPENCORE/`**：放入 U 盘 `FAT32` 分区根目录（并配合自行用 `macrecovery.py` 下载的 `com.apple.recovery.boot/`）
  - `g`：macOS Recovery 一键挂载启动器
  - `EFI/OC/config.plist`：当前默认安装配置（= `config-wdblue-sata.plist`，含 `nvme=-1`、关蓝牙/Wi-Fi）
  - `EFI/OC/config-stage1.plist`：过渡配置（仅放宽 SIP `csr-active-config=0x0A43`）
  - `EFI/OC/config-nullmoth.plist`：最终配置（NullMoth 独显驱动 + `AirportItlwm` Wi-Fi + `nvme=-1`）
  - `EFI/OC/config-with-wifi.plist`：开启 `AirportItlwm` 的安装版备份
- **`UnPlugged/`**：放入 U 盘 `exFAT` 分区根目录（另需放入自行从苹果官方下载的 Sequoia `InstallAssistant.pkg`）
  - `go`：全离线一键展开 `InstallAssistant.pkg` 并拉起 `startosinstall` 安装脚本
  - `1`：首次进桌面一键入口，复制工具并切换 `config-stage1.plist`
  - `UnPlugged.command`：原版 [corpnewt/UnPlugged](https://github.com/corpnewt/UnPlugged) 备份
  - `装完后工具/`：`1-切换配置并重启.command`、`2-安装独显驱动.command`（含 `macos` 大小写兼容与动态 EFI 分区探测）、常用工具
- **`黑苹果完整步骤.txt`** & **`docs/`**：完整图文排错交接记录与操作流程

---

## 离线大文件获取说明（仓库仅含核心 EFI + 脚本 + 文档）

受 GitHub 单文件大小限制及苹果镜像版权原因，本仓库不包含以下大文件，请按需自行准备：
1. **macOS Sequoia 完整包 / 恢复镜像**：使用 OpenCore 官方 `macrecovery.py` 或苹果官方 `swcdn.apple.com` 下载 `InstallAssistant.pkg` 与 `com.apple.recovery.boot/`。
2. **GTX 1650 NullMoth 3.4.1 离线驱动包**：前往 [nullmoth/nvidia-macos-driver Releases](https://github.com/nullmoth/nvidia-macos-driver/releases) 下载 `nullmoth-nvidia-3.4.1.tar.gz`，放入 `UnPlugged/装完后工具/`。
3. **NVIDIA `620.70.06` 离线固件**（可选，免下 550 MB `.run`）：可从 Ubuntu `nvidia-firmware-620-server-620.70.06` 包提取 4 个 `.bin` 放到 `UnPlugged/装完后工具/nvfw/nvidia/620.70.06/`（哈希校验见 `UnPlugged/装完后工具/nvfw/SHA256SUMS.txt`）。

完整装机与排错步骤见 [`黑苹果完整步骤.txt`](./黑苹果完整步骤.txt)。

---

## 免责与致谢

- 感谢 [Acidanthera](https://github.com/acidanthera)（OpenCore / Lilu / VirtualSMC / AppleALC 等）、[corpnewt](https://github.com/corpnewt)（UnPlugged / MountEFI / GenSMBIOS）、[NullMoth](https://github.com/nullmoth/nvidia-macos-driver) 等开源项目。
- 仅供个人学习交流，修改磁盘分区与引导前请务必备份重要数据。
