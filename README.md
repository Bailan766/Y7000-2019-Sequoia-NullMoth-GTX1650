<div align="center">

# Lenovo Legion Y7000 2019 · macOS Sequoia 15.8.4

**OpenCore 1.0.8 · GTX 1650 Metal 3 @ 144 Hz（NullMoth 3.4.1）· rEFInd 0.14.2 双盘双系统**

[![macOS](https://img.shields.io/badge/macOS-Sequoia%2015.8.4-000000?style=flat-square&logo=apple&logoColor=white)](./docs/JOURNEY.md)
[![OpenCore](https://img.shields.io/badge/OpenCore-1.0.8-1F6FEB?style=flat-square)](./OPENCORE/EFI/OC/config-nullmoth.plist)
[![GPU](https://img.shields.io/badge/GTX%201650-Metal%203%20%40%20144Hz-76B900?style=flat-square&logo=nvidia&logoColor=white)](./docs/JOURNEY.md)
[![Dual Boot](https://img.shields.io/badge/Dual%20Boot-rEFInd%200.14.2-8957E5?style=flat-square)](./rEFInd/README.md)
[![Release](https://img.shields.io/badge/Releases-v1.0.0-2EA043?style=flat-square&logo=github)](https://github.com/Bailan766/Y7000-2019-Sequoia-NullMoth-GTX1650/releases)

[硬件适配](#硬件适配一览) ·
[启动架构](#启动架构) ·
[快速上手](#快速上手) ·
[目录结构](#仓库目录结构) ·
[双系统引导](#双系统无痛引导refind-0142--opencore) ·
[离线组件](#离线大文件与-releases) ·
[装机实录](./docs/JOURNEY.md)

</div>

---

> [!TIP]
> **实机验收完成**：西数蓝盘 SATA 独立 ESP 引导、NVIDIA **GTX 1650 Metal 3** 硬件加速与内屏 `1920 × 1080 @ 144 Hz`、`Intel Wireless-AC 9560` Wi-Fi、以及前置 **rEFInd 0.14.2** 无 `0x7E` 蓝屏双系统直启均已在真机上完整跑通。折腾全过程见 [**装机实录 · docs/JOURNEY.md**](./docs/JOURNEY.md)。

> [!WARNING]
> **使用前必改三码（SMBIOS / ROM）**  
> 本公开仓库中的所有 `config*.plist` 已对个人 `SystemSerialNumber`、`MLB`、`SystemUUID` 和有线网卡 `ROM` 做脱敏占位处理。  
> 登录 Apple ID / iServices 前，请使用 [`UnPlugged/装完后工具/GenSMBIOS-master.zip`](./UnPlugged/%E8%A3%85%E5%AE%8C%E5%90%8E%E5%B7%A5%E5%85%B7/GenSMBIOS-master.zip) 重新生成 `MacBookPro15,1` 三码，并填入你本机的有线网卡 MAC 地址作为 `ROM`。

---

## 启动架构

采用**双盘独立 ESP + 前置 rEFInd** 架构，Windows 完全不经过 OpenCore，彻底消除从 OpenCore 引导 Windows 触发的 `0x7E` 极早期蓝屏：

```mermaid
flowchart LR
    BIOS["Lenovo BIOS (F2 固定西数蓝盘第一)"] --> REFIND["rEFInd 0.14.2 (西数蓝盘 EFI/BOOT/BOOTx64.efi)"]
    REFIND -->|"macOS Sequoia"| OC["OpenCore 1.0.8 (ShowPicker=false, 按 Esc 呼出)"]
    OC --> MAC["macOS Sequoia 15.8.4 (WD Blue SATA · GTX 1650 Metal 3 · nvme=-1)"]
    REFIND -->|"Windows"| WINBOOT["Windows Boot Manager (三星 PM981 原生 bootmgfw.efi)"]
    WINBOOT --> WIN["Windows (完全绕开 OpenCore · 零 0x7E)"]
```

---

## 硬件适配一览

| 组件 | 硬件型号 | 状态 | 驱动与关键配置 |
| --- | --- | --- | --- |
| 处理器 | `Intel Core i7-9750H` | ✅ 正常 | `SSDT-PLUG.aml` + `AppleXcpmCfgLock=true` |
| 独立显卡 | `NVIDIA GeForce GTX 1650 (10DE:1F91)` | ✅ Metal 3 / 144Hz | BIOS `Discrete Graphics` 直连；VESA 装机，进桌面后离线安装 **NullMoth 3.4.1** |
| macOS 系统盘 | `WD Blue 250GB SATA SSD` | ✅ 独立引导 | 2.5 寸内置位 / RTL9201 硬盘盒；`ThirdPartyDrives=true`、`SetApfsTrimTimeout=-1` |
| 内置 NVMe | `SAMSUNG MZVLB512HAJQ-000H2 (PM981)` | ⛔ 仅留给 Windows | 所有 macOS 配置注入 **`nvme=-1`** 彻底隔离，避免 PM981 在 Sequoia 下假死 |
| 无线网卡 | `Intel Wireless-AC 9560` | ✅ 正常 | 安装期关闭；最终独显配置启用 `AirportItlwm.kext`（v2.4.0 Sequoia VTD 构建），另备 `itlwm` + `HeliPort.dmg` |
| 有线网卡 | `Realtek RTL8111` | ✅ 正常 | `RealtekRTL8111.kext` v3.0.4 |
| 声卡 | `Realtek ALC257` | ✅ 正常 | `AppleALC.kext` v1.9.8，`layout-id=11`（无声可试 `18`） |
| 键鼠 / 触控板 | `PS/2 键盘 + I2C HID` | ✅ 正常 | `VoodooPS2Controller` + `VoodooPS2Keyboard`、`VoodooI2C` + `VoodooI2CHID` |
| 蓝牙 | `Intel CNVi` | ⏸️ 默认禁用 | 默认关闭以避开 Recovery HID 卡点，需要时可自行启用测试 |

---

## 快速上手

1. **制作离线双分区 U 盘**：准备 `FAT32`（`OPENCORE/` + `com.apple.recovery.boot/`）与 `exFAT`（`UnPlugged/` + `InstallAssistant.pkg` + Releases 离线独显组件）双分区，详见 [`黑苹果完整步骤.txt`](./%E9%BB%91%E8%8B%B9%E6%9E%9C%E5%AE%8C%E6%95%B4%E6%AD%A5%E9%AA%A4.txt)。
2. **离线装机与独立 ESP 迁移**：进 Recovery 抹盘为 APFS 后运行 `UnPlugged/go` 离线安装；安装进桌面后用 `MountEFI` 把 `OPENCORE/EFI` 复制到西数蓝盘 ESP 并验证拔 U 盘独立启动。
3. **放宽 SIP 安装 NullMoth 3.4.1 与 Wi-Fi**：在桌面运行 `UnPlugged/1` 切到过渡配置 `config-stage1.plist`（**换配置后务必 Reset NVRAM**），随后运行 `2-安装独显驱动.command` 离线装完 NullMoth 并切回最终配置 `config-nullmoth.plist`。
4. **可选部署 rEFInd 0.14.2 双系统菜单**：参考 [`rEFInd/README.md`](./rEFInd/README.md) 在西数蓝盘 `\EFI\BOOT\BOOTx64.efi` 前置 rEFInd，实现 macOS / Windows 图形化无缝双引导。

---

## 仓库目录结构

```text
.
├── OPENCORE/                      # 放入 U 盘 FAT32 分区（配合 macrecovery.py 下载的 Recovery）
│   ├── g                          # macOS Recovery 一键挂载启动器
│   └── EFI/OC/                    # OpenCore 1.0.8 核心、ACPI、Kexts 与多阶段 config*.plist
├── UnPlugged/                     # 放入 U 盘 exFAT 分区（配合苹果官方 InstallAssistant.pkg）
│   ├── go                         # 全离线展开 InstallAssistant.pkg 并拉起 startosinstall
│   ├── 1                          # 首次进桌面一键入口：复制工具并切换 config-stage1.plist
│   ├── UnPlugged.command          # 原版 corpnewt/UnPlugged 备份
│   └── 装完后工具/                 # 1-切换配置并重启 / 2-安装独显驱动 / GenSMBIOS / MountEFI 等
├── rEFInd/                        # 双盘双系统前置引导菜单模板与部署说明
│   ├── README.md                  # rEFInd 0.14.2 部署、BIOS 固序与 HideOCPicker 指南
│   └── refind.conf.example        # 去隐私 GUID 占位的双引导菜单模板
├── docs/                          # 实机排错与完整折腾实录
│   ├── JOURNEY.md                 # 从 1300 元收机到独显 + 双系统收官全纪录
│   ├── HANDOFF-给Gemini.md
│   └── README-必读.txt
└── 黑苹果完整步骤.txt              # 完整装机与排错步骤总手册
```

<details>
<summary>展开查看 5 份 config*.plist 定位说明</summary>

| 文件 | 适用阶段 | 说明 |
| --- | --- | --- |
| [`config.plist`](./OPENCORE/EFI/OC/config.plist) | 装机默认 | 默认等于 `config-wdblue-sata.plist`，注入 `nvme=-1`、安装期关闭蓝牙与 Wi-Fi |
| [`config-wdblue-sata.plist`](./OPENCORE/EFI/OC/config-wdblue-sata.plist) | 装机备份 | 西数蓝盘安装阶段标准配置备份 |
| [`config-with-wifi.plist`](./OPENCORE/EFI/OC/config-with-wifi.plist) | 装机备选 | 在安装配置基础上额外开启 `AirportItlwm.kext` |
| [`config-stage1.plist`](./OPENCORE/EFI/OC/config-stage1.plist) | 驱动安装前 | 仅放宽 SIP（`csr-active-config=0x0A43`），用于首次进桌面离线安装 NullMoth 3.4.1 |
| [`config-nullmoth.plist`](./OPENCORE/EFI/OC/config-nullmoth.plist) | 最终日常使用 | NullMoth GTX 1650 Metal 3 + `AirportItlwm` Wi-Fi + Custom SMBIOS + `nvme=-1`（无 `-v`） |

</details>

---

## 双系统无痛引导（rEFInd 0.14.2 + OpenCore）

由于 macOS（西数蓝盘 SATA）与 Windows（三星 PM981 NVMe）分盘使用各自独立的 ESP，从 OpenCore 菜单直链 Windows 容易触发 `0x7E` 蓝屏；本机实测最稳妥的双引导方案是在 OpenCore 前面加一层 **rEFInd 0.14.2**：

- **选 Windows**：按分区 GUID 原生链入 Windows 盘的 `\EFI\Microsoft\Boot\bootmgfw.efi`，**完全绕开 OpenCore**，不出现 `0x7E`；
- **选 macOS Sequoia**：链入 macOS 盘的 `\EFI\OC\OpenCore.efi`（配置 `ostype MacOS` 与 `graphics on` 保持显卡 GOP 移交）；
- **固定启动顺序**：进联想 BIOS（`F2` → `Boot`）把西数蓝盘移到 `Windows Boot Manager` 上方并 `F10` 保存，防止 Windows 启动后抢回第一顺位；
- **隐藏第二层 OC 菜单**：双系统均验证无误后，在 `EFI/OC/config.plist` 中同时将 `Misc -> Boot -> ShowPicker` 设为 `false`、**`Misc -> Security -> ScanPolicy` 设为 `769`**（`0x301`，仅扫描 APFS/HFS，彻底忽略 Windows ESP，防止 `Reset NVRAM` 后隐藏菜单下 OpenCore 静默误进 Windows 触发 `0x7E`；仓库默认配置仍保持 `ShowPicker = true`、`ScanPolicy = 0` 方便首次装机）；以后临时需要 OpenCore 菜单时，在 rEFInd 回车选 macOS 后立刻按住 **`Esc`** 即可呼出。

详细图文操作与示例模板见 [`rEFInd/README.md`](./rEFInd/README.md) 与 [`rEFInd/refind.conf.example`](./rEFInd/refind.conf.example)。

<details>
<summary>踩坑速查（节选自 JOURNEY.md）</summary>

1. **换配置必须 Reset NVRAM**：只替换 `config.plist` 不重置 NVRAM 等于没换（常见症状：SIP 依然 `enabled` 或换完独显配置直接黑屏卡死）。
2. **PM981 必须加 `nvme=-1`**：Sequoia 下三星 PM981 极易触发 I/O 假死/硬卡死；将 macOS 装在西数蓝盘并用 `nvme=-1` 彻底屏蔽 PM981 即可根治。
3. **不要从 OpenCore 直接进 Windows**：用 rEFInd 前置菜单直链 `\EFI\Microsoft\Boot\bootmgfw.efi` 绕开 OpenCore，避免 `0x7E`。
4. **隐藏 OpenCore Picker 后的急救键**：`ShowPicker = false` 时，如需执行 `Reset NVRAM` / `Toggle SIP` / `OpenShell`，在 rEFInd 点选 macOS 后立即按住 `Esc`。

</details>

---

## 离线大文件与 Releases

受 GitHub Git 仓库单文件 100 MB 限制，大体积驱动与系统镜像需按以下方式补充：

| 文件 / 目录 | 体积 | 获取来源 | 放置目标路径 |
| --- | --- | --- | --- |
| `nullmoth-nvidia-3.4.1.tar.gz` | `181 MB` | 本仓库 [Releases v1.0.0](https://github.com/Bailan766/Y7000-2019-Sequoia-NullMoth-GTX1650/releases) | `UnPlugged/装完后工具/` |
| `nvfw-nvidia-620.70.06.zip` | `69 MB` | 本仓库 [Releases v1.0.0](https://github.com/Bailan766/Y7000-2019-Sequoia-NullMoth-GTX1650/releases) | 解压到 `UnPlugged/装完后工具/`（形成 `nvfw/nvidia/620.70.06/*.bin`） |
| `InstallAssistant.pkg` | `约 14.58 GB` | 苹果官方 `swcdn.apple.com` / `gibMacOS` | `UnPlugged/` 根目录 |
| `com.apple.recovery.boot/` | — | OpenCore `macrecovery.py` | `OPENCORE/` 根目录 |

---

## 致谢与免责声明

- 感谢 [Acidanthera](https://github.com/acidanthera)（OpenCore / Lilu / VirtualSMC / AppleALC 等）、[corpnewt](https://github.com/corpnewt)（UnPlugged / MountEFI / GenSMBIOS）、[NullMoth](https://github.com/nullmoth/nvidia-macos-driver) 与 [rEFInd](https://www.rodsbooks.com/refind/)（Roderick W. Smith）等开源项目。
- 本仓库仅作个人折腾记录与技术交流使用，修改磁盘分区与 UEFI 引导前请务必提前备份重要数据。
