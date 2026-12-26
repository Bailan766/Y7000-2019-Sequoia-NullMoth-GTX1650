# 交接文档（给 Gemini / 自己查看）：联想拯救者 Y7000 2019 黑苹果 Sequoia 15.8.4（西数蓝盘 SATA + 屏蔽 PM981 + NullMoth GTX 1650 + Wi-Fi 一步到位）

> 更新时间：2026-12-26 02:45 (+08:00)  
> 工作目录：`C:\Users\1\Desktop\y7000 黑苹果\`（编辑区：`offline\`），另有桌面总指南 `C:\Users\1\Desktop\黑苹果完整步骤.txt`  
> 说明：本文档同时保存在桌面工作目录、`UnPlugged (F:)` 根目录和 `OPENCORE (G:)` 根目录。后续排错时，可直接把本文件 + 报错照片 / `OPENCORE` 根目录最新 `opencore-*.txt` 发给 Gemini 继续接手。

---

## 1. 当前进度与决策总结

1. **✅ macOS Sequoia 15.8.4 已成功安装到西数蓝盘并正常进桌面**（`opencore-2026-12-26-022823.txt`，`02:28:47` 无 Panic 顺利启动 `macos`）。
   - 实际西数蓝盘（`232.89 GB` GPT）分区结构为：
     - **分区 1（`s1`）**：`232.65 GB` APFS（卷名 **`macos`**，小写 + `Recovery 15.8.4`）
     - **分区 2（`s2`）**：`0.23 GB`（`235 MB` ESP 系统分区，目前残留卖家旧 `\EFI\Microsoft`）
2. **✅ SATA 排线已到货**：接下来可先断电拆机把西数蓝盘从 `Realtek RTL9201` USB 硬盘盒移入拯救者 Y7000 2019 机身左下角 2.5 寸 SATA 位（推荐先内置再做收尾，更稳、满速 500–550 MB/s；亦可先跑完收尾再装入，两者系统与引导完全通用）。
3. **✅ 已修复两处实机适配脚本细节**（2026-12-26 02:45 同步更新到 `F:\装完后工具\` 与 `offline\装完后工具\`）：
   - `2-安装独显驱动.command`：原脚本按区分大小写匹配 `APFS Volume macOS` 且硬编码找 `s1` 作为 ESP；现已改为 **`grep -Eiq` 兼容小写 `macos`**，并通过 `diskutil list "$phys" | awk '/[[:space:]]EFI[[:space:]]/'` 动态定位西数蓝盘真正的 **`s2`（235 MB）EFI 分区**。
   - `1-切换配置并重启.command`：补加 `diskutil mount OPENCORE` 兜底挂载。
4. **三个配置（均以 U 盘 `G:\EFI\OC\` 为准，当前 `config.plist` 仍为安装版）**：
   - `config.plist`（安装版，SHA-256 `0c40b9643efb02bbef95bb2a0c330eabd61d05241b18c062eb38448685ba2bd6`，**未改动**）= `config-wdblue-sata.plist`。安装期及第 1 步之前使用。
   - `config-stage1.plist`（过渡版，SHA-256 `7d06edd01485…`）：安装版仅改 `csr-active-config` `AAAAAA==`(0) → `QwoAAA==`(0x0A43)。不启用独显/Wi-Fi，仅让 NullMoth 安装器过 SIP 检查，保证第 1 步重启后能回原桌面。
   - `config-nullmoth.plist`（最终版，SHA-256 `42ea77111bb5…`）= NullMoth 3.4.1 模板 + 以下合并（与原模板 `config-nullmoth-original.plist` 的差异仅 7 处）：`boot-args` 末尾加 `nvme=-1`；`Kernel.Quirks.SetApfsTrimTimeout` 0→-1；`ThirdPartyDrives` false→true；`NVMeFix`、`IntelBluetoothFirmware`、`IntelBTPatcher`、`BlueToolFixup` true→false。模板原有：`AirportItlwm` true、`itlwm` false、`AMFIPass` true、`WhateverGreen` false、`SMCLightSensor` false、`IONDRVSupport` Exclude 屏蔽、`csr-active-config=QwoAAA==`、`ResizeGpuBars=-1`、`Misc.Debug.Target=3`、`HideAuxiliary=false`、`Timeout=5`、`SecureBootModel=Disabled`。`DisableIoMapper=true`、非 MATs 的 Booter quirks 组合保持不变。
4. **极简三步（用户只需输入 2 行 + 双击 1 次）**：
   - 恢复环境终端：`bash /Volumes/OPENCORE/g` → `G:\g` 自动找/挂载 UnPlugged → `exec bash ./go`。
   - 装完进桌面终端：`bash /Volumes/UnPlugged/1` → `F:\1` 把 `装完后工具` 复制到 `~/Desktop/黑苹果后续`、chmod +x、去 quarantine，然后 `exec bash` 运行第 1 步。
   - 第 1 步（`1-切换配置并重启.command`）：校验 U 盘 OPENCORE 上的 `config-stage1.plist`/`config-nullmoth.plist` → 备份 `config-install.plist` → `config.plist = config-stage1.plist` → 把整个 EFI 复制为 `$TOOLS/EFI` → 提示回车 `sudo shutdown -r now`。
   - 重启进桌面后双击桌面「黑苹果后续」里的 `2-安装独显驱动.command`（第 2 步）：校验 tar + 4 个固件 → 固件预置到 `/Library/NullMoth/nvfw/nvidia/620.70.06/` → 解压 tar 到 `/tmp/nullmoth-install-$$` → `sudo /bin/bash "$WORK/pkgroot/install.sh"`（不设 `NULLMOTH_FW_RUN`）→ 成功后 `$TOOLS/EFI/OC/config.plist = config-nullmoth.plist`、更新 U 盘 OPENCORE 的 `config.plist` → 找西数蓝盘 APFS 容器所在物理盘的第 1 分区 `diskXs1`，挂载并 `sudo rm -rf "$MP/EFI"` + `sudo ditto "$TOOLS/EFI" "$MP/EFI"` → `sudo rm -rf /macOS-Installer` → 提示回车 `sudo shutdown -r now`。
5. **离线固件已解决（不用再下 550MB 的 NVIDIA `.run`）**：
   - 发现 Ubuntu 官方 multiverse 包 `nvidia-firmware-620-server-620.70.06_620.70.06-0ubuntu0.24.04.1_amd64.deb`（Aliyun 镜像 63MB 秒下，deb SHA-256 `7b4863a48d1d41dbf57eddfad41184bfdcf18b0fe9e372a0c7b0f5024d532b03`），用 7-Zip 解出 4 个固件文件，**SHA-256 与 NullMoth `fw_fetch.sh` 内置 pin 完全一致**：
     - `gsp_tu10x.bin` 16,692,112B `92af243e48c22325568ce24ef2edf5fa257b9bacc10a18fd38342cddeaf83fd8`
     - `gsp_ga10x.bin` 18,266,264B `26a32926507e19e8c92911ed6a9b7981c9699c7a10bb78cc76b4f4abcbff84b6`
     - `ucodes_tu10x.bin` 12,532,480B `db482009e834e26e901bfdf1f3428d1ab54b59b645ea9b987d0f6f14f4567a4f`
     - `ucodes_ga10x.bin` 56,128,512B `b8f3d94d33cc284da4e0b758f069271818694b2ce8b50769d6a14b46df5d3cbf`
   - 已放到 `F:\装完后工具\nvfw\nvidia\620.70.06\`（同时桌面 `offline\装完后工具\nvfw\`，附 `nvfw\SHA256SUMS.txt` 记录来源与哈希）。F: 上之前下载失败的 34MB `.run` 半成品与临时分片已删除。
   - 为什么不直接塞进 tar 的 `pkgroot/Users/Shared/nvfw`：`install.sh` 第 233–238 行会用包内 `SHA256SUMS` + `sums_complete.sh` 校验私有副本，**任何未列入 SHA256SUMS 的额外文件都会导致安装中止**；所以第 2 步改为预置到 `/Library/NullMoth/nvfw`，`fw_fetch.sh` 的「--installed 已装固件全部匹配 pin 就复用」路径会直接复制并再次逐文件校验。`install.sh` 中 `$FW` 若权限不合规会被清空重建，但 `fw_fetch.sh` 已先把固件复制进 `$T/fw`，随后第 558 行会 `ditto "$FWSRC" "$FW"` 恢复，安全。
   - NullMoth `install.sh` 审计要点：只接受 `--payload DIR` / `--audio-only`；需 root、x86_64、macOS 15 或 26、PCI 10DE 且设备 ID 在支持表（GTX 1650 = `1F91` 在表内）；SIP 检查失败会在改动前退出；默认不联外网（DLSS 需 `NULLMOTH_DLSS=1` 才跑，AI 仅本地 `--stage-only`）。
   - 注意 `install.sh` 第 917–925 行：若检测到 `WhateverGreen` 已加载，会自动 `nvram boot-args` 追加 `gfxrst=4` 并提示也写进 config；模板已禁用 WhateverGreen，正常不会触发。

---

## 2. 本机实测硬件与当前磁盘拓扑（截至 2026-12-25）

### 2.1 主机硬件
| 项目 | 实测信息 | 关键说明 |
| --- | --- | --- |
| 机型 / 主板 | `LENOVO`（`SystemProductName` 为 `INVALID`），`OEMModelSKU: LENOVO_BI_IDEAPADBH_BU_idea_FM_IDEAPAD` | 拯救者 Y7000 2019（HM370） |
| BIOS | `LENOVO BHCN45WW`（2022/05/24），`UEFI`，`Secure Boot` 已关 | 进 BIOS：`Shift+重启 → UEFI 固件设置` / `F2` / 侧面 Novo 小孔键 |
| CPU | `Intel(R) Core(TM) i7-9750H`（6C12T） | `SSDT-PLUG.aml` |
| 核显（UHD 630） | **Windows PCI `(0,2,0)` 不可见**，内屏 `BOE08B3` 直连 GTX 1650 | EFI 走纯 GTX 1650 直连（VESA 装机 + 装后上 NullMoth） |
| 独显 | `NVIDIA GeForce GTX 1650`（`VEN_10DE&DEV_1F91&SUBSYS_3FFB17AA`） | 装完进桌面（Sequoia 15.8.4）后离线装 NullMoth 3.4.1 |
| 无线 / 蓝牙 | `Intel Wireless-AC 9560 160MHz`（`DEV_A370`） | `AirportItlwm.kext` 为 laobamac 2.4.0 Sequoia VTD 构建（`sequoncia-vtd-1`，min OS 15.2）；安装期及第 1 步关闭，最终配置启用；蓝牙三件套在最终配置仍关闭。`ItlDma.cpp` 审计：无 device mapper / `iommu-parent` 时回退 system mapper 或 `"direct"`，配 `DisableIoMapper=true` 大概率可用（未实机验证） |
| 声卡 | `Realtek ALC257` | `DeviceProperties → PciRoot(0x0)/Pci(0x1F,0x3) → layout-id = 11`（`CwAAAA==`）；无声试 18 |
| 有线网 | `Realtek RTL8111` | 安装期/救急可用 |

### 2.2 当前连接的 3 块磁盘
- **Disk 0（`SAMSUNG MZVLB512HAJQ-000H2`，NVMe，476.94 GB，GPT）**：内置 Windows（`C:` 183.29 GB + `D:` 195.31 GB）。**永远不要碰它的 ESP**。
- **Disk 1（`Realtek RTL9201` USB 硬盘盒，内装西数蓝盘 250GB SATA，232.89 GB，GPT）**：**macOS 目标盘**。当前仍是旧 Windows 分区（`E:` NTFS 231.8 GB + 0.86 GB Recovery + 0.23 GB EFI），需在 Recovery 磁盘工具里**整盘**抹成 `APFS + GUID`、名称 `macOS`。
- **Disk 2（64 GB 启动 U 盘，58.59 GB，GPT，3 个分区）**：
  1. 分区 1 **`UnPlugged`（`F:`，exFAT，56.56 GB，簇 131072B）**，剩余约 34.6 GB：
     - `InstallAssistant.pkg`（官方 Sequoia **15.8.4 `24H326`**，15,654,809,255B，已校验 xar/pbzx/SharedSupport.dmg）
     - `go`（3,686B，LF，SHA-256 `0f9df2145b5b26896e745bef157aba2e9d157839e55096f14c2eb13a7e50e446`，未改动）
     - **`1`**（新增，进桌面后一键入口）
     - `离线安装步骤-必看.txt`、`HANDOFF-给Gemini.md`
     - `UnPlugged.command`（26,931B 原版）/ `u` 备份、`ventoy\`、Ubuntu/HotPE ISO（用户原有）
     - **`装完后工具\`**：
       - `nullmoth-nvidia-3.4.1.tar.gz`（189,804,043B，SHA-256 `10919508bb2e3927e638f90b7b9e95af4aff96107fbd0821dea4c68866d55e2e`，与 `SHA256SUMS.txt` 一致；tar 的 `pkgroot/Users/` 为空目录，**不含固件**）
       - **`nvfw\nvidia\620.70.06\*.bin`**（4 个固件，共 103,619,368B）+ `nvfw\SHA256SUMS.txt`
       - **`1-切换配置并重启.command`**、**`2-安装独显驱动.command`**（新增）
       - `装完进桌面后按这个做.txt`（已重写）
       - `1401-Mac-3.4.1.dmg`（3.3MB 联网下载器，不用）、`HeliPort.dmg`、`MountEFI-master.zip`、`GenSMBIOS-master.zip`、`.ventoyignore`
  2. 分区 2 `VTOYEFI`（FAT，32MB）：Ventoy EFI。F12 菜单/OpenCore 选单里会出现干扰项，认准 U 盘 `OPENCORE` / 64GB U 盘，别选 Windows / VTOYEFI。
  3. 分区 3 **`OPENCORE`（`G:`，FAT32，1.99 GB，剩余约 1.10GB）**：
     - `EFI\BOOT\BOOTx64.efi`、`EFI\OC\OpenCore.efi`（EFI 总计 52.8MB，其中 Kexts 50.3MB：AirportItlwm 15.2MB、itlwm 15.3MB、IntelBluetoothFirmware 11MB 等；西数蓝盘 200MB ESP 放得下）
     - `com.apple.recovery.boot\BaseSystem.dmg`（884,317,790B，15.4.1 恢复环境）+ `BaseSystem.chunklist`（3,352B）
     - **`g`**（新增，恢复环境一键启动器）
     - `离线安装步骤-必看.txt`、`HANDOFF-给Gemini.md`、`opencore-2026-12-*.txt`（历史日志）
     - `EFI\OC\`：`config.plist`（安装版）、`config-wdblue-sata.plist`（=安装版）、`config-stage1.plist`、`config-nullmoth.plist`（合并最终版）、`config-nullmoth-original.plist`（原模板备份）、`config-with-wifi.plist`、`config-minimal.plist`、`config-nonvme.plist`、`config-apst-off.plist`、`config-nvmefoff.plist`、`config-before-pm981-fix.plist`、`OpenCore.efi`、`.contentFlavour`、`.contentVisibility`

---

## 3. 配置审计结果（已用 XmlDocument 逐键验证）

### 3.1 `G:\EFI\OC\config.plist`（安装版，未改动）
- SMBIOS `MacBookPro15,1`，`SecureBootModel=Disabled`，`csr-active-config=AAAAAA==`(0)。
- `boot-args = -v keepsyms=1 debug=0x100 revpatch=auto,sbvmm nvme=-1`；`NVRAM.Delete` 含 `boot-args`，每次开机覆盖旧值。
- `Booter.Quirks`：`AvoidRuntimeDefrag=true`、`EnableWriteUnprotector=true`、`RebuildAppleMemoryMap=false`、`SyncRuntimePermissions=false`、`DevirtualiseMmio=false`、`SetupVirtualMap=true`、`ProvideCustomSlide=true`、`EnableSafeModeSlide=true`。
- `Kernel.Quirks`：`AppleXcpmCfgLock=true`、`DisableIoMapper=true`、`DisableLinkeditJettison=true`、`PanicNoKextDump=true`、`PowerTimeoutKernelPanic=true`、`SetApfsTrimTimeout=-1`、`ThirdPartyDrives=true`。
- `Kernel.Add` 启用：Lilu、VirtualSMC、AppleALC、SMCBatteryManager、SMCProcessor、SMCSuperIO、RestrictEvents、BrightnessKeys、VoodooPS2Controller + VoodooPS2Keyboard、VoodooI2C(+PlugIns) + VoodooI2CHID、RealtekRTL8111；禁用：AMFIPass、WhateverGreen、SMCLightSensor、NVMeFix、itlwm、AirportItlwm、IntelBluetoothFirmware、IntelBTPatcher、BlueToolFixup。
- `Misc.Debug.Target=67`（写文件日志）；`UEFI.Drivers`：HfsPlus、OpenRuntime、ResetNvramEntry、ToggleSipEntry；`UEFI.Tools` 空（OpenShell.efi 文件在但不挂载）。
- `Misc.Security` 中 `AllowNvramReset` / `AllowToggleSip` 键**不存在**（默认 false）→ 选单里不会出现 Reset NVRAM / Toggle SIP 项，**文档不要写“先 Reset NVRAM”**；切换配置靠 `NVRAM.Delete + Add` 即可（已验证旧 boot-args、csr 会被删除后重写）。

### 3.2 `config-stage1.plist`（过渡版）
- 与安装版逐行 diff 仅 1 处：`csr-active-config` `AAAAAA==` → `QwoAAA==`(0x0A43)。其余（含 `Target=67`、`nvme=-1`、无 IONDRVSupport 屏蔽、AMFIPass=false、WhateverGreen=false）不变。

### 3.3 `config-nullmoth.plist`（最终版）
- 与 `config-nullmoth-original.plist` diff 仅 7 对行（4 个 kext 禁用 + 3 个设置）。关键值：
  - `boot-args = -v keepsyms=1 debug=0x100 revpatch=auto,sbvmm nvfb=1 nvaccel=1 nvfbheads=4 -nvkmsnosmooth amfi_get_out_of_my_way=0x1 amfi=0x80 ipc_control_port_options=0 nvme=-1`
  - `csr-active-config=QwoAAA==`，`NVRAM.Delete[7C43…] = boot-args, ForceDisplayRotationInEFI, csr-active-config`
  - `SetApfsTrimTimeout=-1`、`ThirdPartyDrives=true`、`DisableIoMapper=true`、`XhciPortLimit=false`、`AppleXcpmCfgLock=true`
  - `Kernel.Block`：`com.apple.iokit.IONDRVSupport`，Strategy `Exclude`，Enabled true
  - `Booter.MmioWhitelist` 2 项；Booter quirks 同安装版（非 MATs 组合）
  - `UEFI.Quirks.ResizeGpuBars=-1`；`UEFI.APFS.EnableJumpstart=true`；`ScanPolicy=0`；`SecureBootModel=Disabled`
  - `Misc.Debug.Target=3`（模板默认，控制台日志、不写文件）；`Misc.Boot.HideAuxiliary=false`、`Timeout=5`、`ShowPicker=true`
  - `PlatformInfo`：`MacBookPro15,1`，Serial `C02XXXXXXXXX`，MLB `C02XXXXXXXXXXXXXX`，UUID `00000000-0000-0000-0000-000000000000`，ROM base64 `ESIzRFVm` = MAC `AA:BB:CC:DD:EE:FF`
  - `DeviceProperties.Add` 仅 `PciRoot(0x0)/Pci(0x1F,0x3) → layout-id CwAAAA==`(11)
  - `Kernel.Add` 23 项，全部在 `G:\EFI\OC\Kexts` 存在（含 PlugIns 路径已核对）；启用项：Lilu、AMFIPass、VirtualSMC、AppleALC、SMCBatteryManager、SMCProcessor、SMCSuperIO、RestrictEvents、BrightnessKeys、VoodooPS2Controller(+Keyboard)、VoodooI2C(+Services/GPIO/Input)、VoodooI2CHID、RealtekRTL8111、**AirportItlwm**；禁用：WhateverGreen、SMCLightSensor、NVMeFix、itlwm、IntelBluetoothFirmware、IntelBTPatcher、BlueToolFixup。
  - **WhateverGreen 在模板中被故意禁用**：NullMoth `install.sh` 注释说明 WEG 的开机画面拷贝在 NVIDIA 显示首次打开时会触发 `IOFramebuffer::postOpen` panic（除非 `gfxrst=4`）。不要随意改回 true。
  - `AirportItlwm` VTD 构建在 `DisableIoMapper=true`（无 AppleVTD）下预期可用：`ItlDma.cpp` 在无 device mapper / `iommu-parent` 时回退 system mapper 或 `direct`；未实机验证，如黑屏/卡死可先退回 `config-install.plist`。

---

## 4. 极简离线安装步骤（用户版）

1. **启动**：插好 U 盘、西数蓝盘硬盘盒（直插机身 USB 3.0 口）与电源；重启按 F12 → 选 U 盘 `OPENCORE` → OpenCore 菜单选 `macOS Recovery`（带 dmg 的恢复项）。**不需要 Reset NVRAM**（配置里也没开 AllowNvramReset）。
2. **抹盘**：磁盘工具 → 显示 → 显示所有设备 → 选最顶层整块 `250GB / 232.89GB` RTL9201 硬盘盒物理盘 → 抹掉：名称 `macOS`、格式 `APFS`、方案 `GUID 分区图`。退出磁盘工具。
3. **一行命令**（实用工具 → 终端）：
   ```sh
   bash /Volumes/OPENCORE/g
   ```
   `g` 逻辑：先在 `/Volumes/*` 找同时含 `go` + `InstallAssistant.pkg` 的卷 → `diskutil mount UnPlugged` 再找 → 用 `df -P "$SELF_DIR"` 取 OPENCORE 所在整盘 `diskXsY → diskX`，`diskutil list diskX` 中匹配 `Microsoft Basic Data|Windows_NTFS` 的 `$NF` 逐个 `diskutil mount` 并找 → 兜底 `/sbin/mount_exfat /dev/diskXsY /Volumes/u` → 找到后 `cd` 并 `exec bash "$d/go"`。失败时打印中文提示。
   `go`：确认目标卷（优先 `/Volumes/macOS`），输入 `y`；`pkgutil --expand-full` 展开到 `$TARGET/macOS-Installer/pkg`（3–25 分钟无进度）→ 把 `Install*.app` 移到 `$TARGET/macOS-Installer/Install macOS Sequoia.app` → 拷 `InstallAssistant.pkg` 为 `SharedSupport.dmg`（约 14.6GB）→ `startosinstall --volume "$TARGET" --agreetolicense --forcequitapps --nointeraction`（失败回退前台 `InstallAssistant`）。
4. **多阶段重启**：每次重启 F12 → U 盘 OPENCORE → OpenCore 菜单选 `macOS Installer` / `macOS`，直到进桌面（全程离线）。
5. **桌面第 1 行命令**：
   ```sh
   bash /Volumes/UnPlugged/1
   ```
   `1`：`ditto`（无则 `cp -R`）复制 `装完后工具` 到 `~/Desktop/黑苹果后续` → `chmod -R u+rwX`、`.command` 加执行位、`xattr -dr com.apple.quarantine` → `exec bash "$DEST/1-切换配置并重启.command"`。第 1 步脚本会校验并切换 U 盘配置为过渡版、备份 `config-install.plist`、复制 `EFI` 到 `$TOOLS/EFI`、回车后 `sudo shutdown -r now`。
6. **重启后**：F12 → U 盘 OPENCORE → OpenCore 菜单选 `macOS`；进桌面后双击 `~/Desktop/黑苹果后续/2-安装独显驱动.command`（第 2 步，见第 1 节第 4 点）。完成后重启。
7. **最终重启后**：首次独显启动可能停在 `PCI configuration end` 约 1 分钟；Wi-Fi 应可用；如「系统设置 → 隐私与安全性」提示允许 NullMoth 系统扩展，点「允许」并再重启一次。可选验证：`system_profiler SPDisplaysDataType | head -25` 应见 GTX 1650 + `Metal: Supported`。
8. **日常启动**：继续用 U 盘 OPENCORE（已是最终配置）；稳定后可试拔掉 U 盘，F12 选西数蓝盘的 UEFI 项（两处 EFI 内容相同）。

### 4.1 救急
- 黑屏/卡死/进不了桌面：把 `G:\EFI\OC\config-install.plist` 复制覆盖为 `G:\EFI\OC\config.plist`（Windows 下即可操作；或在 Recovery 终端操作），回到安装期配置（不启用独显和 Wi-Fi）。若第 2 步已把最终 EFI 写入西数蓝盘 ESP，则西数蓝盘 ESP 里也带一份 `config-install.plist`，挂载后同样可替换。
- 第 2 步失败：直接再次双击重试（脚本无状态、每次重新校验）。

---

## 5. 脚本清单与审查要点（无 bash 可执行，仅人工审查）

| 文件 | 桌面源码 | U 盘位置 | 要点 |
| --- | --- | --- | --- |
| `g` | `offline\g` | `G:\g` | bash 3.2 兼容；`df -P`、`${DEV%s[0-9]*}`、`diskutil list` 匹配 exFAT/NTFS 分区；`exec bash ./go` |
| `1` | `offline\1` | `F:\1` | `ditto` 复制 + 去 quarantine + 执行第 1 步 `.command`；`$DEST` 含中文已全部加引号 |
| 第 1 步 | `offline\装完后工具\1-切换配置并重启.command` | `F:\装完后工具\` | 校验两份 plist 存在/`plutil -lint`/含 `nvme=-1` 与 `QwoAAA==`；首次才写 `config-install.plist`；写后复检；复制 EFI 副本；回车重启 |
| 第 2 步 | `offline\装完后工具\2-安装独显驱动.command` | `F:\装完后工具\` | 校验 tar + 4 个固件；`csrutil status` 检查；检查 `$TOOLS/EFI`；`trap cleanup EXIT` 清理 `/tmp/nullmoth-install-$$`；`sudo mkdir -p` + `sudo cp` 预置固件到 `/Library/NullMoth/nvfw/nvidia/620.70.06/`；`sudo /bin/bash install.sh`；成功后切 `$TOOLS/EFI/OC/config.plist`、更新 U 盘 OPENCORE 的 `config.plist`、通过 `diskutil list` 找 `Apple_APFS` 行 → 物理分区 `${store%s[0-9]*}s1` 且容器内含 `APFS Volume macOS` → `sudo diskutil mount` + `diskutil info` 取 Mount Point → `sudo rm -rf "$MP/EFI"` + `sudo ditto`；`[ -d /macOS-Installer ] && sudo rm -rf`；回车重启 |

同步与格式：所有脚本/配置均为 UTF-8 无 BOM、LF 换行；桌面 `offline\` → `F:\`/`G:\` 用 PowerShell 按字节复制并已核对 SHA-256 一致。

---

## 6. 待实机验证 / 可能风险（Windows 下无法测试）

1. **恢复模式是否自动挂载 OPENCORE（FAT32）**：`bash /Volumes/OPENCORE/g` 依赖它自动挂载（FAT32 通常会）。若未挂载，文档已给出 `diskutil list` + `diskutil mount /dev/diskXsY` 的备选（多敲 2 行）。`g` 的 exFAT 兜底路径（`mount_exfat /Volumes/u`）也未实测。
2. **OpenCore 选单里的恢复项名称/位置**：`com.apple.recovery.boot` 存在；实际菜单项可能显示为 `macOS Recovery`、`macOS Base System` 或带 dmg 的图标；若不小心进到安装器界面而非 Recovery，需要返回选单或重启重选。
3. **AirportItlwm（VTD 构建）+ `DisableIoMapper=true`**：代码审查倾向可用，未实机验证；若最终重启卡死，先退回 `config-install.plist` 确认系统本身无问题。
4. **NullMoth 驱动在 GTX 1650（1F91）上的实际表现**：官方支持表内但社区实测少；内屏直连独显，预期最终配置下由 NullMoth 接管；首次启动可能停在 `PCI configuration end` 约 1 分钟；可能需要在「隐私与安全性」允许系统扩展后再重启一次。`nullmoth-runtime-check.sh` 对 15.8.4 的检查结果未实机验证。
5. **`diskutil` 解析**：第 2 步找西数蓝盘 ESP 的 `awk`/`grep` 基于标准 `diskutil list` 输出；若失败只打印提示并跳过写 ESP，不影响本次重启（可继续用 U 盘引导，或后续用 MountEFI 手动复制）。
6. **`plutil -lint`、`ditto`、`diskutil mount`、`mount_exfat` 路径**均按 macOS 自带实现编写，未在真机运行。
7. 可选后续清理：boot-args 去 `-v keepsyms=1 debug=0x100`；最终版 `Misc.Debug.Target` 3→0；开启蓝牙三件套测试；USBMap 定制；转内置 2.5 寸 SATA 位。

---

## 7. 本地审计/临时文件（`%TEMP%\opencode\`，可随重启丢失，不必交接）

`cfg_flags.txt`（三份配置关键值 dump）、`cfg_diff.txt`、`merged_cfg_audit2.txt`、`fw_hash_check.txt`、`nvfw_extract.txt`、`deb_dl.txt`、`nm_scripts\pkgroot\{install.sh,fw_fetch.sh,sums_complete.sh}`（从 tar 抽出审查用）、`nvfw_deb_step1/2\`（Ubuntu deb 解包物，已提取 4 个 .bin 到 F: 与桌面）、`sync1.txt`、`efi_size.txt`。F: 上曾有一个 0 字节乱码文件 `HANDOFF-缁橤emini.md` 已删除。
