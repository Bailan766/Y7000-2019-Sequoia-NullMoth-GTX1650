# 双盘双系统无痛引导：rEFInd 0.14.2 + OpenCore

## 为什么在 OpenCore 前面加一层 rEFInd？

在拯救者 Y7000 2019（双盘各自独立 ESP：西数蓝盘 SATA 跑 macOS，三星 PM981 NVMe 跑 Windows）上：
- 直接按 `F12` 选 `Windows Boot Manager` 进 Windows **100% 正常**；
- 通过 OpenCore 菜单直接链入 Windows 时，由于 OpenCore 会预先注入并调整 ACPI / UEFI Runtime / 内存映射，在当前固件下会触发 `0x7E`（`SYSTEM_THREAD_EXCEPTION_NOT_HANDLED`）极早期蓝屏。

使用 **rEFInd** 作为最外层前置启动菜单可以一劳永逸地隔离两边环境：
- **选 Windows**：rEFInd 直接按分区 GUID 原生加载 Windows 盘上的 `\EFI\Microsoft\Boot\bootmgfw.efi`，**完全不经过 OpenCore**，不改 ACPI/内存映射，彻底避免 `0x7E`；
- **选 macOS Sequoia**：rEFInd 链式加载 macOS 盘上的 `\EFI\OC\OpenCore.efi`（菜单项显式指定 `ostype MacOS` 与 `graphics on` 保持显卡 GOP 图形模式移交）。

---

## 部署步骤

### 1. 下载官方 rEFInd 0.14.2
- 官方下载地址：<https://sourceforge.net/projects/refind/files/0.14.2/refind-bin-0.14.2.zip/download>
- 官方文件大小：`4510998` 字节
- SHA-256 校验值：`410c7828c4fec2f2179bd956073522415831d27c00416381b8f71153c190a311`

### 2. 查询两块硬盘 ESP 分区的 Unique GUID（PARTUUID）
在 Windows PowerShell 中执行（也可在 macOS 用 `diskutil info` 查看 `Partition UUID`）：

```powershell
Get-Partition | Where-Object Type -eq 'System' | Select-Object DiskNumber, PartitionNumber, Guid
```

记下两个分区的 GUID（填入 `refind.conf` 时**去掉大括号 `{}`**）。

### 3. 部署文件到 macOS 盘（西数蓝盘）的 EFI 分区
仅操作 macOS 盘的 ESP（**无需改动 Windows 盘 ESP**）：

1. 打开 macOS 盘 ESP 下的 `\EFI\BOOT\`，先把原 OpenCore 的 `BOOTx64.efi` 备份为 `BOOTx64-oc-backup.efi`；
2. 解压 `refind-bin-0.14.2.zip`，进入 `refind-bin-0.14.2\refind\`：
   - 将 `refind_x64.efi` 复制为 `\EFI\BOOT\BOOTx64.efi`（覆盖原位置）；
   - 将 `icons\` 整个目录复制到 `\EFI\BOOT\icons\`；
   - ⚠️ **不要复制 `drivers_x64\`**（两边 ESP 均为 UEFI 原生可识别的 FAT32，不需要 rEFInd 加载文件系统驱动，以免与 OpenCore 驱动冲突）。
3. 复制本目录下的 [`refind.conf.example`](./refind.conf.example) 到 `\EFI\BOOT\refind.conf`（UTF-8 无 BOM 编码），并将 `<MACOS_DISK_ESP_PARTUUID>` 与 `<WINDOWS_DISK_ESP_PARTUUID>` 替换为你的实际分区 GUID。

部署完成后，macOS 盘 ESP 目录关键结构如下：

```text
EFI/
├── BOOT/
│   ├── BOOTx64.efi              # rEFInd (由 refind_x64.efi 改名)
│   ├── BOOTx64-oc-backup.efi    # 原 OpenCore BOOTx64.efi 备份
│   ├── refind.conf              # rEFInd 菜单配置
│   └── icons/                   # 图标目录 (os_mac.png / os_win8.png 等)
└── OC/
    ├── OpenCore.efi
    └── config.plist
```

### 4. 在联想 BIOS 中固定启动顺序
进完 Windows 后，Windows 可能会把 `Windows Boot Manager` 重新顶回 UEFI 启动序列第一位。建议直接进入 BIOS 一次性固定：
1. 开机按 **`F2`** 进入 BIOS；
2. 切到 **Boot** 页面，将 **`EFI Hard Drive (WDC ...)`**（你的 macOS 盘）调到 `Windows Boot Manager` 上方；
3. 按 **`F10`** 保存退出。

---

## 可选收尾：隐藏第二层 OpenCore 菜单

确认 rEFInd 进 **Windows** 与 **macOS** 均已稳定后，如果不想在选完 `macOS Sequoia` 后再看到一次 OpenCore 的选择菜单：
1. 在 `EFI\OC\config.plist` 中**同时修改以下两项**（建议先留一份 `config.plist` 备份）：
   - `Misc -> Boot -> ShowPicker = false`
   - **`Misc -> Security -> ScanPolicy = 769`**（即 `0x301`：`OC_SCAN_FILE_SYSTEM_LOCK` + `APFS` + `HFS`）
   > ⚠️ **关键坑点**：不要只改 `ShowPicker = false` 却保留 `ScanPolicy = 0`！一旦执行过 `Reset NVRAM` 清除了默认启动盘记录，`ScanPolicy = 0` 可能会扫描并排在前面的 Windows ESP 引导项，导致隐藏 Picker 后 OpenCore 静默误进 Windows 触发 `0x7E` 蓝屏。改为 `769` 后 OpenCore 只扫描 APFS/HFS（macOS）卷、彻底忽略 Windows ESP。
2. 修改后从 rEFInd 选 `macOS Sequoia` 会直接跳苹果启动画面；
3. 以后若临时需要进入 OpenCore 菜单（例如执行 **`Reset NVRAM`**、**`Toggle SIP`** 或打开 **`OpenShell.efi`**），只需在 rEFInd 回车选 `macOS Sequoia` 后**立刻按住键盘左上角的 `Esc` 键**即可呼出 OpenCore Picker。
