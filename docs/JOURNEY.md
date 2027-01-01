# 一路的艰辛：Y7000 2019 黑苹果实录

> 2026-12-12 以 1300 元从拍机堂拿下二手拯救者 Y7000 2019，
> 2027-01-01 在电脑店里，macOS Sequoia 15.8.4 桌面上认出了
> NVIDIA GeForce GTX 1650 4 GB。
>
> 这中间，差点卖掉它。

## 机器

| 项目 | 配置 |
| --- | --- |
| 机型 | Lenovo Legion Y7000 2019 |
| CPU | Intel Core i7-9750H（2.6 GHz 六核） |
| 独显 | NVIDIA GeForce GTX 1650 4 GB |
| 内存 | 16 GB 2667 MHz DDR4 |
| 原盘 | 512 GB 三星固态（Windows） |
| macOS 盘 | 西数蓝盘（后加，装入机身 2.5 寸位） |
| 网卡 | Intel AC 9560 |
| 内屏 | 15.7 英寸 1920 × 1080 |
| 系统 | macOS Sequoia 15.8.4 |

序列号为 INVALID，疑似换过主板或刷 BIOS 未写回，联想保修查不了。
键盘部分失灵，电池健康 82%，固态健康 99%。

## 时间线

### 2026-12-12：1300 元拿下

二手，配置对得上拍机堂记录。买它的目的很明确：coding，
以及折腾黑苹果。

### 2026-12-18：到手验机

AIDA64 + FurMark 双烤，显卡最高约 54°C。
当天就开始研究 macOS：先想 Sonoma + UHD 630 核显、屏蔽独显。

### 2026-12-19 凌晨：一句「1650 驱动不了」被推翻

最初的判断是 GTX 1650 在 macOS 上没驱动。
查证后发现 NullMoth 项目支持 GTX 1650（需 Sequoia 15.5+），
方向改成 Sequoia 15 + NullMoth。

这一晚的坑一个接一个：

- EFI 拼得太快，里面的 AirportItlwm 是 Sonoma 版，
  放进 Sequoia 连不上 Wi-Fi、还可能 panic；
- U 盘被误格成 exFAT、只拷了 EFI——exFAT 引导不了，
  还缺恢复镜像，正确做法是 Rufus Large FAT32 +
  macrecovery 恢复镜像 + EFI 并排；
- 给 macOS 分 150 GB 的方案，也改成了整块西数蓝盘。

### 2026-12-25：买西数蓝盘

决定自己拆机换盘。拆机已拆过好几次，这一步不慌。

### 2026-12-26：风扇不转

风扇停转、CPU 被限制在 30%，性能模式已最高。
关机拔电、长按电源 30 秒重置 EC，恢复。

### 2026-12-27：差点卖掉

一度决定卖掉 Y7000、改买小屏平板刷 macOS，
文案都写好了：连蓝盘 2200 元，键盘部分失灵照实写。
重点看了联想 Y700 四代。
最后没卖——这是整个故事最关键的一次刹车。

### 2026-12-31：系统先进蓝盘

macOS Sequoia 15.8.4 先装进西数蓝盘，
接续方案写成四步，完整版在桌面「黑苹果完整步骤.txt」。
当天停在第 1 步：拆机装盘。

### 2027-01-01 下午：电脑店里收尾

硬盘装好。插 64 GB U 盘，F12 选 U 盘，
OpenCore 选 macos，进桌面。

终端跑后续工具复制脚本，工具拷到桌面「黑苹果后续」。
没装独显驱动的桌面，卡得理直气壮。

然后是当天最折磨的一段：

1. 跑 `2-安装独显驱动.command`，报错：
   SIP 仍是开启状态，第 1 步的过渡配置还没生效。
2. 回去跑 `1-切换配置并重启.command`，
   显示已切换 `config.plist = config-stage1.plist`，
   重启、F12、进 macos、再跑 2——还是 SIP enabled。
3. 真正的原因：配置换了，NVRAM 里还是旧的。
   OpenCore 菜单按空格，选 **Reset NVRAM**，
   重启后再进 macos，SIP 变成 Custom Configuration，
   脚本终于往下走。
4. 输开机密码（输错一次，Sorry, try again），
   NullMoth 离线包校验、解压、固件落盘、
   内核集合测试、备份、安装，一路 ok。
5. 脚本把最终的「独显 + Wi-Fi」配置切好，
   EFI 写进西数蓝盘的 ESP（disk0s2），
   提示：以后可以不插 U 盘，从蓝盘引导。
6. 重启时手慢，OpenCore 默认进了 Windows，
   黑屏蓝屏：`SYSTEM_THREAD_EXCEPTION_NOT_HANDLED (0x7E)`。
   结论：Windows 不要从 OpenCore 进，
   要进就 F12 选 Windows Boot Manager 走原引导。
7. 再进 macos，苹果标志进度条走得很慢，然后黑屏，
   CapsLock 没反应——卡死了。
   原因还是那个：最终配置换完，没重置 NVRAM。
   长按电源关机，F12、Reset NVRAM、再进 macos。
8. 这次进度条走完，登录界面出现。
   进桌面，Wi-Fi 能扫到手机热点，
   Dock 和菜单栏的透明效果都在。
9. 关于本机：MacBook Pro，
   2.6 GHz 六核 Intel Core i7，
   **NVIDIA GeForce GTX 1650 4 GB**，
   16 GB 2667 MHz DDR4，
   macOS Sequoia 15.8.4，
   内建显示器 15.7 英寸 1920 × 1080。

独显这关，过了。

## 踩过的坑（给后来人）

- **换 config 必须 Reset NVRAM。**
  不管是放宽 SIP 的过渡配置，还是最终的独显 + Wi-Fi 配置，
  只换 `config.plist` 不重置 NVRAM，等于没换。
  症状分别是 SIP 仍 enabled、和开机黑屏卡死。
- **Windows 不要从 OpenCore 启动。**
  当前配置下会蓝屏 0x7E。
  进 Windows 用 F12 选 Windows Boot Manager；
  已通过前置部署 **rEFInd 0.14.2** 彻底绕开 OpenCore 原生引导 Windows 解决。
- **AirportItlwm 版本要对系统。**
  Sonoma 版驱动放进 Sequoia 连不上网还可能 panic，
  恢复在线安装阶段老实插网线。
- **U 盘格式别想当然。**
  exFAT 引导不了；恢复镜像 + EFI 要并排放在能引导的分区上。
- **首次独显启动慢、可能停在 PCI configuration end 约 1 分钟，**
  别急着强制关机；但黑屏且 CapsLock 无反应，就是真卡死了。
- **OpenCore 默认项是 Windows 时手要快，**
  或者提前把默认项改成 macos，
  不然一走神就进 Windows 蓝屏。

### 2027-01-01 傍晚：回家验完

- 开机自动进 OpenCore 菜单，菜单里没有 U 盘项，
  西数蓝盘 ESP 独立引导验证通过。
- 启动磁盘设为 macos，重启光标自动落 macos 并自动进入。
- 连家里 Wi-Fi 打开百度，上网正常；时区改回上海。
- 系统报告确认 **Metal 3** 支持，内屏 1920 × 1080 @ 144 Hz。
- boot-args 去掉 `-v` 和 `debug=0x100`，开机只剩苹果标；
  SMBIOS 改 Custom 模式（`CustomSMBIOSGuid` + `UpdateSMBIOSMode=Custom`），
  只对 macOS 伪装。
- Windows 从 OpenCore 进仍蓝屏 0x7E：
  SMBIOS 改 Custom 后仍蓝；临时禁用
  SSDT-EC-USBX-LAPTOP、SSDT-XOSI 与 _OSI 改名补丁后仍蓝，
  这三样排除。进 Windows 继续 F12 选 Windows Boot Manager。

### 2027-01-01 随后：rEFInd 双系统菜单收官

- 既然双盘各自有独立 ESP、且 F12 直进 Windows 100% 稳定，不再继续反复重启死磕 OpenCore 引导 Windows，改在西数蓝盘 `EFI/BOOT/BOOTx64.efi` 前置部署官方 **rEFInd 0.14.2**（不放 `drivers_x64`，`use_nvram false`，`scanfor manual,external`）：Windows 项原生直链三星 PM981 的 `\EFI\Microsoft\Boot\bootmgfw.efi`，macOS 项链到西数蓝盘的 `\EFI\OC\OpenCore.efi`（`ostype MacOS` + `graphics on`）。
- 部署后第一次从 rEFInd 进 macOS 曾卡苹果界面，排查发现不是 rEFInd 的问题，而是之前排查 `0x7E` 时蓝盘 `config.plist`（及旧备份）还留着禁用掉的 `SSDT-EC-USBX-LAPTOP`、`SSDT-XOSI`、`_OSI to XOSI rename` 以及 `NormalizeHeaders` / `SyncTableIds` / `EnableVectorAcceleration`。全部恢复启用并 Reset NVRAM 后秒进桌面。
- 进联想 BIOS（`F2` → `Boot`）把西数蓝盘固定到第一启动项，解决 Windows 启动后自动抢回第一顺位的问题。
- 确认 rEFInd 进 Windows 与 macOS 都正常后，将 OpenCore 的 `Misc -> Boot -> ShowPicker` 改为 `false` 隐藏第二层菜单（临时需要 OpenCore 菜单时按住 `Esc` 呼出），双系统一步到位。

## 还没完的事

- [x] 拔 U 盘，验证西数蓝盘 ESP 能独立引导 macOS
- [x] 验证 GTX 1650 的 Metal 加速（Metal 3，144 Hz）
- [x] 连 Wi-Fi 实测上网
- [ ] 系统设置里允许 NullMoth 系统扩展（如有提示）
- [x] 解决双系统无缝启动：前置 rEFInd 0.14.2 绕开 OpenCore 原生引导 Windows（彻底告别 0x7E），BIOS 固定西数蓝盘第一启动项，并隐藏 OpenCore 第二层菜单
- [x] 时区改回上海
- [ ] 卖 Y7000 换小屏平板的计划，正式取消还是继续搁置

## 一句话总结

1300 元的二手游戏本，差点 2200 元卖掉，
最后在电脑店的桌子上，跑起了认独显的 Sequoia。
