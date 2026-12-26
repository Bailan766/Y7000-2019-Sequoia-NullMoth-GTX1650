拯救者 Y7000 2019（i7-9750H / GTX 1650 直连内屏 / Intel AC9560 / ALC257）
macOS Sequoia 15.8.4 全离线安装 + NullMoth 独显驱动 + Wi-Fi 一步到位版
================================================================================
更新：2026-12-25（极简三步版：恢复环境 1 行 + 桌面 1 行 + 双击 1 次）

一、整体方案
- 目标系统装在西数蓝盘 250GB SATA SSD（RTL9201 USB 硬盘盒）上；装好后 EFI 也写入西数蓝盘自己的 EFI 分区。
- 内置三星 PM981 只留给 Windows：安装版和最终版配置都带 nvme=-1（macOS 内核里屏蔽 PM981），全程不碰 PM981 的 EFI。
- 安装用 G:\EFI\OC\config.plist（未改动，AirportItlwm/蓝牙保持关闭，保证安装器稳定）。
- 装完驱动后再启用 Wi-Fi（AirportItlwm.kext 2.4.0 Sequoia VTD 构建）；蓝牙三件套暂时保持关闭，稳定后再另行开启。
- 所有脚本均为 LF 换行的 UTF-8，源码在桌面「offline\」，并同步到 U 盘 F: / G:。

二、你只需要输入这两行 + 双击一次
1. 恢复环境终端（抹掉西数蓝盘并退出磁盘工具后）：
       bash /Volumes/OPENCORE/g
   → g 自动挂载 UnPlugged 并运行 go；确认目标卷后输入 y，全程离线展开安装并拉起安装器。
2. 装完进入 macOS 桌面后，终端：
       bash /Volumes/UnPlugged/1
   → 自动把「装完后工具」复制到桌面「黑苹果后续」，切到过渡配置（放宽 SIP），提示后重启。
3. 重启进桌面后，打开桌面「黑苹果后续」，双击：
       2-安装独显驱动.command
   → 校验离线包与固件 → 安装 NullMoth 3.4.1 GTX 1650 驱动 → 切换到最终「独显 + Wi-Fi」配置
     → EFI 写入西数蓝盘 → 删除 /macOS-Installer → 提示后自动重启。
4. 重启后（首次独显启动可能停在 PCI configuration end 约 1 分钟，耐心等）：
   Wi-Fi 应已可用；若「系统设置 → 隐私与安全性」提示允许 NullMoth 系统扩展，点「允许」再重启一次。

三、过渡配置与最终配置（都在 U 盘 OPENCORE/EFI/OC/ 里）
- config.plist             当前生效配置。安装时 = 安装版；第 1 步后 = 过渡版；第 2 步后 = 最终版。
- config-stage1.plist      过渡版 = 安装版 + 仅把 csr-active-config 从 00000000 改为 430A0000(0x0A43)。
                           不启用独显/Wi-Fi，只用于让 NullMoth 安装器通过 SIP 检查，保证重启能回桌面。
- config-nullmoth.plist    最终版 = NullMoth 独显模板 + 以下合并：
                             · boot-args 末尾追加 nvme=-1
                             · Kernel.Quirks: SetApfsTrimTimeout=-1、ThirdPartyDrives=true
                             · 禁用 NVMeFix（nvme=-1 下无需）
                             · 启用 AirportItlwm；保持 itlwm、蓝牙三件套（IntelBluetoothFirmware/IntelBTPatcher/BlueToolFixup）禁用
                             · 保留模板：csr 0x0A43、AMFIPass=true、WhateverGreen=false、IONDRVSupport 屏蔽、
                               ResizeGpuBars=-1、revpatch=auto,sbvmm nvfb=1 nvaccel=1 nvfbheads=4 -nvkmsmosmooth
                               amfi_get_out_of_my_way=0x1 amfi=0x80 ipc_control_port_options=0
                             · Booter quirks 保持与非 MATs 兼容组合：EnableWriteUnprotector=true、
                               RebuildAppleMemoryMap=false、SyncRuntimePermissions=false、DevirtualiseMmio=false；
                               DisableIoMapper=true 不变。
- config-nullmoth-original.plist   合并前原始模板备份（未改动）。
- config-install.plist      第 1 步运行时自动从当时的 config.plist 备份，救急用。
- 切换时不需要 Reset NVRAM：两份配置的 NVRAM → Delete 都在开机时清理旧的 boot-args/csr 值再写入新值。

四、离线驱动包与固件（都在 UnPlugged\装完后工具\）
- nullmoth-nvidia-3.4.1.tar.gz（189,804,043 字节，SHA-256 10919508…5e2e，与 SHA256SUMS.txt 一致）
  真正安装时 install.sh 会自己复制到 root 私有目录，按包内 SHA256SUMS 全量校验（含 sums_complete.sh），
  要求：x86_64、macOS 15 或 26、SIP 已放宽（csr-active-config 0x0A43）、NVIDIA 10DE:1F91 在支持列表。
- nvfw\nvidia\620.70.06\ 四个固件文件（共 103,619,368 字节，约 99MB）：
    gsp_tu10x.bin    sha256 92af243e48c22325568ce24ef2edf5fa257b9bacc10a18fd38342cddeaf83fd8
    gsp_ga10x.bin    sha256 26a32926507e19e8c92911ed6a9b7981c9699c7a10bb78cc76b4f4abcbff84b6
    ucodes_tu10x.bin sha256 db482009e834e26e901bfdf1f3428d1ab54b59b645ea9b987d0f6f14f4567a4f
    ucodes_ga10x.bin sha256 b8f3d94d33cc284da4e0b758f069271818694b2ce8b50769d6a14b46df5d3cbf
  来源：Ubuntu 官方 multiverse 包 nvidia-firmware-620-server-620.70.06_620.70.06-0ubuntu0.24.04.1_amd64.deb
        （Aliyun 镜像，deb SHA-256 7b4863a48d1d41dbf57eddfad41184bfdcf18b0fe9e372a0c7b0f5024d532b03）。
  四个文件的 SHA-256 与 NullMoth 3.4.1 fw_fetch.sh 内置的 NVIDIA-Linux-x86_64-620.70.06.run 官方 pin 完全一致。
  因此不再需要下载 550MB 的 .run：第 2 步脚本校验这 4 个文件后，把它们放到 /Library/NullMoth/nvfw/nvidia/620.70.06/，
  NullMoth 的 fw_fetch.sh 检测到「已安装固件全部匹配 pin」就直接复用（固件获取与安装全程离线）。
- 1401-Mac-3.4.1.dmg 仅 3.3MB，是官方联网下载器，离线流程不要用；HeliPort.dmg 是 itlwm 备用方案，本流程不用。

五、关键预期与注意
- GTX 1650（TU117，设备 ID 1F91）在 NullMoth 支持列表内，但社区主要验证的是 RTX 50 系；本机未实机验证。
- NullMoth 模板故意禁用 WhateverGreen（避免其开机画面拷贝在独显首次接管显示时触发 IOFramebuffer::postOpen panic）；
  Y7000 内屏直连 GTX 1650，最终配置由独显驱动接管显示。
- 如果第 1 步重启后进不了桌面：用 U 盘启动，在 OpenCore 菜单进 Recovery；或在 Windows 下用 G:\EFI\OC\config-install.plist
  覆盖 G:\EFI\OC\config.plist，即可回到安装时的保底配置（不启用独显和 Wi-Fi）。
- 出现黑屏/卡死：先用上面的方法换回 config-install.plist；救急时 Wi-Fi 可暂时不用。
- 安装阶段不需要 Wi-Fi（AirportItlwm 关闭），进桌面第 1 步重启后仍关闭，第 2 步完成并再次重启后才启用。
- SMBIOS：MacBookPro15,1，三码与 ROM（= 本机有线网卡 MAC AA:BB:CC:DD:EE:FF）在两份配置中一致；
  登录 iCloud 等 iServices 前建议自行用 GenSMBIOS 重新生成专属三码。
- 声卡 layout-id=11（0B000000）；没声可试 18（12000000）/99/66/13（改 DeviceProperties 或 -alcid，未实机验证）。
- 蓝牙三件套（IntelBluetoothFirmware/IntelBTPatcher/BlueToolFixup）已保留在配置中但禁用；确认系统稳定后可再启用测试。
- 稳定后可选清理：去掉 boot-args 的 -v keepsyms=1 debug=0x100；把 Misc → Debug → Target 改回 0。
- 从 U 盘引导和从西数蓝盘 ESP 引导的 EFI 内容相同；建议先一直插着 U 盘，确认稳定后再试拔掉 U 盘启动。
- 后续若拿到 2.5 寸 SATA 排线，可把西数蓝盘从硬盘盒拆出装进机身左下角 SATA 位，系统与 EFI 均无需重做。

六、桌面与 U 盘文件对应
- 桌面「y7000 黑苹果\offline\」是脚本/配置/文档的编辑区：
    go、g、1、config-stage1.plist、config-nullmoth.plist、离线安装步骤-必看.txt、装完后工具\（两个 .command、nvfw\、说明）
- F:\（UnPlugged）：go、1、离线安装步骤-必看.txt、HANDOFF-给Gemini.md、装完后工具\（安装包、nvfw\、两个 .command、说明、小工具）
- G:\（OPENCORE）：g、离线安装步骤-必看.txt、HANDOFF-给Gemini.md、EFI\OC\（config.plist 及备份/过渡/最终配置）
- 详细交接与排错背景见桌面「HANDOFF-给Gemini.md」（F:、G: 根目录各有一份同步副本）。
