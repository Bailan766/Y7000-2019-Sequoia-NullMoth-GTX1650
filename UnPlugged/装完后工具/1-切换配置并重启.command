#!/bin/bash
# 第 1 步：先把 U 盘 OPENCORE 分区切换到「放宽 SIP」的过渡配置，然后重启。
# 这一步还不启用独显/显卡驱动配置，确保重启后仍能正常进桌面。
set -u
cd "$(dirname "$0")" || exit 1
TOOLS="$(pwd -P)"

echo "========================================"
echo " 第 1 步：准备安装驱动（放宽 SIP）"
echo "========================================"

if [ ! -d /Volumes/OPENCORE/EFI/OC ]; then
    diskutil mount OPENCORE >/dev/null 2>&1 || true
fi
# 找到 U 盘的 OPENCORE 分区（要求三个配置都在，且过渡/最终配置都含 nvme=-1）
EFI=""
for v in /Volumes/OPENCORE /Volumes/*; do
    if [ -f "$v/EFI/OC/config.plist" ] && [ -f "$v/EFI/OC/config-stage1.plist" ] \
       && [ -f "$v/EFI/OC/config-nullmoth.plist" ] \
       && grep -q 'nvme=-1' "$v/EFI/OC/config-stage1.plist" 2>/dev/null \
       && grep -q 'nvme=-1' "$v/EFI/OC/config-nullmoth.plist" 2>/dev/null; then
        EFI="$v/EFI"
        break
    fi
done

if [ -z "$EFI" ]; then
    echo "错误：没有找到带新配置的 U 盘 OPENCORE 分区。"
    echo "请确认 U 盘还插着、并且 EFI/OC 里有 config-stage1.plist 和 config-nullmoth.plist，然后重试。"
    exit 1
fi
OC="$EFI/OC"
echo "找到引导分区：$EFI"

if ! plutil -lint "$OC/config-stage1.plist" >/dev/null 2>&1; then
    echo "错误：config-stage1.plist 格式校验失败，未做任何修改。"
    exit 1
fi
if ! plutil -lint "$OC/config-nullmoth.plist" >/dev/null 2>&1; then
    echo "错误：config-nullmoth.plist 格式校验失败，未做任何修改。"
    exit 1
fi
if ! grep -q 'QwoAAA==' "$OC/config-stage1.plist"; then
    echo "错误：config-stage1.plist 缺少 csr 0x0A43，未做任何修改。"
    exit 1
fi

# 保留最初的安装版配置，供万一需要救急时换回
if [ ! -f "$OC/config-install.plist" ]; then
    cp -p "$OC/config.plist" "$OC/config-install.plist" || { echo "错误：备份 config.plist 失败"; exit 1; }
fi

cp -p "$OC/config-stage1.plist" "$OC/config.plist" || { echo "错误：写入 config.plist 失败"; exit 1; }
if ! grep -q 'QwoAAA==' "$OC/config.plist" || ! grep -q 'nvme=-1' "$OC/config.plist"; then
    echo "错误：写入后校验失败。"
    exit 1
fi
echo "已切换：config.plist = config-stage1.plist（仅放宽 SIP，仍用原安装版显示设置）"

# 把引导 EFI 复制一份到桌面工具目录，供第 2 步安装完驱动后更新并写入西数蓝盘 ESP
rm -rf "$TOOLS/EFI"
if command -v ditto >/dev/null 2>&1; then
    ditto "$EFI" "$TOOLS/EFI" || { echo "错误：复制 EFI 到工具目录失败"; exit 1; }
else
    cp -R "$EFI" "$TOOLS/EFI" || { echo "错误：复制 EFI 到工具目录失败"; exit 1; }
fi
echo "EFI 副本已保存。"

echo
echo "第 1 步完成，现在需要重启电脑一次。"
echo "重启后，双击桌面的「黑苹果后续」文件夹里的："
echo "    2-安装独显驱动.command"
echo "第 2 步会安装独显驱动、启用 Wi-Fi、拷贝 EFI 到西数蓝盘并清理安装缓存，然后再次重启。"
echo
read -r -p "按回车立即重启（按 Ctrl+C 可取消，稍后自己重启）..." _
echo "正在重启..."
sudo shutdown -r now
