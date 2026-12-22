#!/bin/bash
# diy-part1.sh —— feeds update 之前执行，当前工作目录是 openwrt/

set -e

echo "==================== DIY part 1 开始 ===================="

# ---------------------------------------------------------------------------
# 加入 OpenWrt-nikki（concord 分支，源码编进固件，不走在线安装）
#   - nikki 依赖 concord 预编译核心（Rust，aarch64 musl）
#   - concord/Makefile 里 CONCORD_VERSION 需要和 release tag 对应：
#     release tag 为 concord-core-v0.1.1，这里统一改成 0.1.1
# ---------------------------------------------------------------------------
NIKKI_DIR="package/OpenWrt-nikki"

if [ ! -d "$NIKKI_DIR" ]; then
	git clone --depth=1 --single-branch -b concord \
		https://github.com/illusory-muse/OpenWrt-nikki.git "$NIKKI_DIR"
fi

sed -i 's/^CONCORD_VERSION:=.*/CONCORD_VERSION:=0.1.1/' "$NIKKI_DIR/concord/Makefile"
grep -n '^CONCORD_VERSION\|^PKG_VERSION' "$NIKKI_DIR/concord/Makefile"

echo "==================== DIY part 1 结束 ===================="
