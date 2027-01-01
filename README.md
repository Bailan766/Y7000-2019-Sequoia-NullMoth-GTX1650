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
- **`rEFInd/`**：双盘双系统前置引导菜单模板（[`refind.conf.example`](./rEFInd/refind.conf.example) 与 [部署说明](./rEFInd/README.md)），用于彻底绕开 OpenCore 直启 Windows 蓝屏 `0x7E`
- **`黑苹果完整步骤.txt`** & **`docs/`**：完整图文排错交接记录与操作流程（含折腾实录 [`docs/JOURNEY.md`](./docs/JOURNEY.md)）

---

## 双系统无痛引导（rEFInd 0.14.2 + OpenCore）

由于 macOS（西数蓝盘 SATA）与 Windows（三星 PM981 NVMe）分盘使用各自独立的 ESP，从 OpenCore 菜单直链 Windows 容易触发 `0x7E` 蓝屏；本机验证最稳妥的双引导方案是在 OpenCore 前面加一层 **rEFInd 0.14.2**：

1. 在 macOS 盘的 `\EFI\BOOT\BOOTx64.efi` 部署 **rEFInd 0.14.2**（参考 [`rEFInd/README.md`](./rEFInd/README.md) 与 [`rEFInd/refind.conf.example`](./rEFInd/refind.conf.example)）；
2. **Windows** 菜单项直接按分区 GUID 原生链入 Windows 盘的 `\EFI\Microsoft\Boot\bootmgfw.efi`（**完全绕开 OpenCore**，不出现 `0x7E`）；
3. **macOS Sequoia** 菜单项链入 macOS 盘的 `\EFI\OC\OpenCore.efi`；
4. 在联想 BIOS（`F2` → `Boot`）中把西数蓝盘设为第一启动项并 `F10` 保存，避免 Windows 启动后抢回第一顺位；
5. 双系统都验证无误后，可将 `EFI/OC/config.plist` 中的 `Misc -> Boot -> ShowPicker` 设为 `false` 隐藏第二层 OpenCore 菜单（仓库默认配置仍保持 `ShowPicker = true` 方便纯 OpenCore 用户首次安装）；以后临时需要进 OpenCore 菜单时，在 rEFInd 回车选 macOS 后立刻按住 **`Esc`** 即可呼出。

---

## 离线大文件与 GitHub Releases 附件

受 GitHub Git 仓库单文件 100 MB 限制，以下离线组件托管在本仓库的 **[Releases (v1.0.0)](https://github.com/Bailan766/Y7000-2019-Sequoia-NullMoth-GTX1650/releases)** 中：
1. **`nullmoth-nvidia-3.4.1.tar.gz`**（`181 MB`）：NullMoth 3.4.1 离线驱动包，下载后放入 `UnPlugged/装完后工具/`。
2. **`nvfw-nvidia-620.70.06.zip`**（`69 MB`）：4 个 NVIDIA `620.70.06` 官方固件文件（提取自 Ubuntu `nvidia-firmware-620-server-620.70.06` 包，SHA-256 与 NullMoth `fw_fetch.sh` 完全一致），下载后解压到 `UnPlugged/装完后工具/` 下形成 `nvfw/nvidia/620.70.06/*.bin`。

另外，以下两个苹果官方系统镜像需自行获取（因体积及版权原因未托管）：
- **macOS Sequoia 完整包 `InstallAssistant.pkg`**（约 14.58 GB，超 GitHub Release 单文件 2 GB 上限）：通过苹果官方 `swcdn.apple.com` 或 `gibMacOS` 下载并放到 `UnPlugged/` 根目录。
- **macOS Recovery `com.apple.recovery.boot/`**：通过 OpenCore `macrecovery.py` 下载并放到 `OPENCORE/` 根目录。

完整装机与排错步骤见 [`黑苹果完整步骤.txt`](./黑苹果完整步骤.txt)。

---

## 免责与致谢

- 感谢 [Acidanthera](https://github.com/acidanthera)（OpenCore / Lilu / VirtualSMC / AppleALC 等）、[corpnewt](https://github.com/corpnewt)（UnPlugged / MountEFI / GenSMBIOS）、[NullMoth](https://github.com/nullmoth/nvidia-macos-driver)、[rEFInd](https://www.rodsbooks.com/refind/)（Roderick W. Smith）等开源项目。
- 仅供个人学习交流，修改磁盘分区与引导前请务必备份重要数据。
