#!/bin/bash
# 第 2 步：离线安装 NullMoth GTX 1650 驱动；成功后切换到最终的「独显 + Wi-Fi」配置，
# 把 EFI 写入西数蓝盘 ESP，清理安装缓存，然后重启。
#
# 离线固件来源：本目录 nvfw/nvidia/620.70.06/ 下 4 个文件
# （从 Ubuntu 官方 nvidia-firmware-620-server-620.70.06 包提取，SHA-256 与 NullMoth fw_fetch.sh 的官方 pin 完全一致）。
# 脚本会先把它们校验后放到 /Library/NullMoth/nvfw，NullMoth 安装器会自动复用并通过它自己的校验。
set -u
cd "$(dirname "$0")" || exit 1
TOOLS="$(pwd -P)"
TAR="$TOOLS/nullmoth-nvidia-3.4.1.tar.gz"
NVFW="$TOOLS/nvfw/nvidia/620.70.06"
TAR_SHA="10919508bb2e3927e638f90b7b9e95af4aff96107fbd0821dea4c68866d55e2e"
GSP_TU_SHA="92af243e48c22325568ce24ef2edf5fa257b9bacc10a18fd38342cddeaf83fd8"
GSP_GA_SHA="26a32926507e19e8c92911ed6a9b7981c9699c7a10bb78cc76b4f4abcbff84b6"
UCODES_TU_SHA="db482009e834e26e901bfdf1f3428d1ab54b59b645ea9b987d0f6f14f4567a4f"
UCODES_GA_SHA="b8f3d94d33cc284da4e0b758f069271818694b2ce8b50769d6a14b46df5d3cbf"

echo "================================================"
echo " 第 2 步：离线安装 GTX 1650 独显驱动 + 启用 Wi-Fi + 收尾"
echo "================================================"

if [ ! -f "$TAR" ]; then echo "错误：找不到 $TAR"; exit 1; fi
if [ ! -d "$NVFW" ]; then echo "错误：找不到离线固件目录 $NVFW"; exit 1; fi
for f in gsp_tu10x.bin gsp_ga10x.bin ucodes_tu10x.bin ucodes_ga10x.bin; do
    if [ ! -f "$NVFW/$f" ]; then echo "错误：找不到离线固件文件 $NVFW/$f"; exit 1; fi
done

check_sha() {
    # $1=文件 $2=期望的 SHA-256 $3=显示用的名字
    local got
    got="$(shasum -a 256 "$1" | awk '{print $1}')"
    if [ "$got" != "$2" ]; then
        echo "错误：$3 校验失败（可能复制不完整），已停止。"
        echo "  实际 SHA-256：$got"
        exit 1
    fi
}

echo "正在校验离线安装包与显卡固件（约 280MB，需要几十秒）..."
check_sha "$TAR" "$TAR_SHA" "nullmoth-nvidia-3.4.1.tar.gz"
check_sha "$NVFW/gsp_tu10x.bin" "$GSP_TU_SHA" "gsp_tu10x.bin"
check_sha "$NVFW/gsp_ga10x.bin" "$GSP_GA_SHA" "gsp_ga10x.bin"
check_sha "$NVFW/ucodes_tu10x.bin" "$UCODES_TU_SHA" "ucodes_tu10x.bin"
check_sha "$NVFW/ucodes_ga10x.bin" "$UCODES_GA_SHA" "ucodes_ga10x.bin"
echo "校验全部通过。"

SIPNOW="$(csrutil status 2>/dev/null || true)"
echo
echo "当前 SIP 状态（应为 disabled 或 Custom Configuration）："
printf '%s\n' "$SIPNOW"
if printf '%s\n' "$SIPNOW" | grep -q 'status: enabled\.' || printf '%s\n' "$SIPNOW" | grep -q 'Filesystem Protections: enabled'; then
    echo "错误：SIP 仍是开启状态，第 1 步的过渡配置还没生效。请先重启一次，再运行本脚本。"
    exit 1
fi

# 确认工具目录里的 EFI 副本和最终配置都在
if [ ! -f "$TOOLS/EFI/OC/config-nullmoth.plist" ] || [ ! -f "$TOOLS/EFI/OC/config.plist" ]; then
    echo "错误：工具目录里缺少 EFI 副本。请重新运行第 1 步。"
    exit 1
fi
if ! plutil -lint "$TOOLS/EFI/OC/config-nullmoth.plist" >/dev/null 2>&1 \
   || ! grep -q 'nvme=-1' "$TOOLS/EFI/OC/config-nullmoth.plist" \
   || ! grep -q 'QwoAAA==' "$TOOLS/EFI/OC/config-nullmoth.plist" \
   || ! grep -q 'AirportItlwm.kext' "$TOOLS/EFI/OC/config-nullmoth.plist"; then
    echo "错误：最终配置 config-nullmoth.plist 不完整，已停止。"
    exit 1
fi

WORK="/tmp/nullmoth-install-$$"
rm -rf "$WORK"
mkdir -p "$WORK"
cleanup() { rm -rf "$WORK"; }
trap cleanup EXIT

echo
echo "正在解压 NullMoth 离线包..."
if ! tar -xzf "$TAR" -C "$WORK"; then echo "错误：解压失败"; exit 1; fi
if [ ! -f "$WORK/pkgroot/install.sh" ]; then echo "错误：离线包结构异常"; exit 1; fi

echo
echo "正在把离线显卡固件放到 /Library/NullMoth/nvfw（会要求输入开机密码，输入时屏幕不显示字符是正常的）..."
if ! sudo mkdir -p "/Library/NullMoth/nvfw/nvidia/620.70.06" \
   || ! sudo cp "$NVFW/gsp_tu10x.bin" "$NVFW/gsp_ga10x.bin" "$NVFW/ucodes_tu10x.bin" "$NVFW/ucodes_ga10x.bin" "/Library/NullMoth/nvfw/nvidia/620.70.06/"; then
    echo "错误：写入显卡固件失败，未继续安装。"
    exit 1
fi

echo
echo "开始安装独显驱动（全程离线，约 1-3 分钟，请勿关闭本窗口）..."
echo "如果再次提示输入密码，输入时屏幕不显示字符是正常的。"
if ! sudo /bin/bash "$WORK/pkgroot/install.sh"; then
    echo
    echo "驱动安装失败，未继续收尾。请把上面的错误信息拍照/复制给协助者。"
    echo "可以重新双击本脚本再试一次。"
    exit 1
fi
echo
echo "独显驱动安装成功。"

# 切换到最终的「独显 + Wi-Fi」配置（桌面 EFI 副本 + U 盘 OPENCORE）
echo "正在切换到最终的「独显 + Wi-Fi」配置..."
if ! cp -p "$TOOLS/EFI/OC/config-nullmoth.plist" "$TOOLS/EFI/OC/config.plist"; then
    echo "错误：更新桌面 EFI 副本的 config.plist 失败，未重启。"
    exit 1
fi
if ! grep -q 'nvme=-1' "$TOOLS/EFI/OC/config.plist" || ! grep -q 'QwoAAA==' "$TOOLS/EFI/OC/config.plist"; then
    echo "错误：最终配置校验失败，未重启。"
    exit 1
fi

# U 盘分区可能未自动挂载，尝试按卷名挂载一次
if [ ! -d /Volumes/OPENCORE/EFI/OC ]; then
    diskutil mount OPENCORE >/dev/null 2>&1 || true
fi
USB_OC=""
for v in /Volumes/OPENCORE /Volumes/*; do
    if [ -f "$v/EFI/OC/config.plist" ] && [ -f "$v/EFI/OC/config-nullmoth.plist" ] \
       && grep -q 'nvme=-1' "$v/EFI/OC/config-nullmoth.plist" 2>/dev/null \
       && [ "$v/EFI/OC" != "$TOOLS/EFI/OC" ]; then
        USB_OC="$v/EFI/OC"
        break
    fi
done
if [ -n "$USB_OC" ]; then
    if cp -p "$USB_OC/config-nullmoth.plist" "$USB_OC/config.plist"; then
        echo "U 盘引导配置已切换为 独显 + Wi-Fi 最终版。"
    else
        echo "警告：U 盘引导配置写入失败；重启后请从西数蓝盘 EFI 引导。"
    fi
else
    echo "警告：没有找到 U 盘的 OPENCORE 分区来更新配置；重启后请从西数蓝盘 EFI 引导。"
fi

# 找到西数蓝盘的 EFI 分区（macOS 系统卷所在的 APFS 容器，其物理磁盘的第 1 个分区）
echo "正在查找西数蓝盘的 EFI 分区..."
ESP=""
while IFS= read -r line; do
    case "$line" in
        *Apple_APFS*)
            store="$(printf '%s\n' "$line" | awk '{print $NF}')"
            cont="$(printf '%s\n' "$line" | awk '{for(i=1;i<=NF;i++) if($i=="Container"){print $(i+1); break}}')"
            if [ -n "$store" ] && [ -n "$cont" ] \
               && diskutil list "$cont" 2>/dev/null | grep -Eiq 'APFS Volume[[:space:]]+macOS([[:space:]]|$)'; then
                phys="${store%s[0-9]*}"
                ESP="$(diskutil list "$phys" 2>/dev/null | awk '/[[:space:]]EFI[[:space:]]/ {print $NF; exit}')"
                if [ -z "$ESP" ]; then ESP="${phys}s1"; fi
                break
            fi
            ;;
    esac
done < <(diskutil list 2>/dev/null)

if [ -z "$ESP" ]; then
    echo "提示：没有自动识别到西数蓝盘的 EFI 分区；本次仍可重启，但暂时还需要用 U 盘引导。"
else
    echo "找到西数蓝盘 EFI 分区：$ESP"
    sudo diskutil mount "$ESP" >/dev/null 2>&1 || true
    MP="$(diskutil info "$ESP" 2>/dev/null | awk -F: '/Mount Point/ {gsub(/^[ \t]+|[ \t]+$/,"",$2); print $2; exit}')"
    if [ -z "$MP" ] || [ ! -d "$MP" ]; then
        echo "提示：挂载 $ESP 失败，跳过写入 EFI（不影响本次重启）。"
    elif [ ! -f "$TOOLS/EFI/OC/config.plist" ]; then
        echo "提示：工具目录里没有 EFI 副本，跳过写入 EFI。"
    else
        echo "正在把 EFI 写入西数蓝盘 ESP：$MP/EFI"
        sudo rm -rf "$MP/EFI"
        if sudo ditto "$TOOLS/EFI" "$MP/EFI"; then
            sync
            if [ -f "$MP/EFI/OC/config.plist" ] && grep -q 'nvme=-1' "$MP/EFI/OC/config.plist"; then
                echo "EFI 已写入西数蓝盘（以后可以不插 U 盘，从西数蓝盘引导）。"
                diskutil unmount "$MP" >/dev/null 2>&1 || true
            else
                echo "提示：EFI 写入后校验失败；不影响本次重启，可稍后手动挂载 EFI 复制。"
            fi
        else
            echo "提示：写入 EFI 失败；不影响本次重启，可稍后手动复制。"
        fi
    fi
fi

if [ -d /macOS-Installer ]; then
    echo
    echo "正在清理安装缓存 /macOS-Installer（约 15.7GB，可能需要 1-2 分钟）..."
    sudo rm -rf /macOS-Installer || echo "提示：安装缓存未完全删除，可稍后在访达里手动删除。"
fi

echo
echo "全部完成！现在重启，重启后独显加速和 Wi-Fi 会一起生效。"
echo "注意：首次用独显启动可能会停在 PCI configuration end 约 1 分钟，请耐心等待，不要强制关机。"
echo "如果重启后「系统设置 → 隐私与安全性」提示需要允许系统扩展：点「允许」，再重启一次即可。"
echo
read -r -p "按回车立即重启（按 Ctrl+C 可取消，稍后自己重启）..." _
echo "正在重启..."
sudo shutdown -r now
