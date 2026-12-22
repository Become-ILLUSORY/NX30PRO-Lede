# NX30PRO-Lede

H3C Magic NX30 Pro（MTK U-Boot layout）的 ImmortalWrt 云编译/本地编译仓库。

| 项 | 值 |
|---|---|
| 硬件 | MT7981B（2×Cortex-A53 @1.3GHz）/ 256MB DDR / 128MB NAND |
| 源码树 | [`chasey-dev/immortalwrt-mt798x-rebase`](https://github.com/chasey-dev/immortalwrt-mt798x-rebase) @ `25.12` |
| 内核 | 6.12（当前构建 6.12.118） |
| 机型 | `h3c_magic-nx30-pro-mtkuboot`（MTK U-Boot layout，NMBM） |
| 包管理 | apk |
| 默认 LAN | 192.168.1.1（root 默认无密码，刷完请先设密码） |

> 走 MTK U-Boot（hanwckf `bl-mt798x`）布局，不是 OpenWrt U-Boot layout；不要选错 `h3c_magic-nx30-pro`。

---

## 仓库文件

| 文件 | 说明 |
|---|---|
| `H3C-NX30PRO.config` | 最终 `.config`（单机型，已 defconfig 验证） |
| `diy-part1.sh` | feeds 之前执行：拉取 OpenWrt-nikki（concord 分支）到 `package/OpenWrt-nikki`，并把 `concord/Makefile` 的 `CONCORD_VERSION` 对齐到 release tag `0.1.1` |
| `files/etc/uci-defaults/99-zram-zstd` | 首次启动：zram 压缩算法设为 zstd、`swappiness=100`（写入 `/etc/sysctl.conf` 并立即生效） |
| `.github/workflows/openwrt-builder.yml` | GitHub Actions 云编译（产物上传 artifact + Release） |
| `Dockerfile` / `docker-compose.yml` | 本地 Docker 编译环境（`myflavor/immortalwrt-build` + 升级 GNU Make 4.3，非 root 用户 `builder`） |

---

## 固件内容

在 `defconfig/mt7981-ax3000.config` 基础上裁剪为单机型并做了以下调整：

### 新增
- **natmap** + `luci-app-natmap`（含中文）
- **OpenWrt-nikki（concord 分支）**：`nikki`、`luci-app-nikki`、`concord`（aarch64 musl 预编译核心，从 release `concord-core-v0.1.1` 下载，编进固件，不走在线安装）、`curl`、`yq`、`ip-full`（替代 `ip-tiny`）
  - 依赖已保留：`kmod-inet-diag`、`kmod-tun`、`kmod-nft-socket`、`kmod-nft-tproxy`、`kmod-dummy`、`ca-bundle`、`firewall4`
- **zram zstd**：内核 zram 后端切为 ZSTD（`CONFIG_KERNEL_ZRAM_BACKEND_ZSTD` / `DEF_COMP_ZSTD`），配合 `99-zram-zstd`

### 瘦身 / 替换
- 加密栈：`apk-openssl` → `apk-mbedtls`、`libustream-openssl` → `libustream-mbedtls`、`curl` 用 `LIBCURL_MBEDTLS`，去掉 `libopenssl3`（~5.8MB）及相关引擎；`luci-lib-nixio` 设为 `notls`
- 移除：`wpad-openssl`（MTK `mt_wifi` 不走 hostapd）、`openssh-keygen` + `libfido2` 依赖链、`openssl-util`、`ca-certificates`（保留 `ca-bundle`）、`blockd`/`block-mount`/VFAT/autofs/ATA/SCSI/NLS（无 USB）、`kmod-ebtables*`
- squashfs 块大小 `256K` → `1024K`
- 保留功能包：`luci-app-mtwifi-cfg`、`luci-app-turboacc-mtk`、`luci-app-eqos-mtk`、`luci-app-upnp`、`luci-theme-argon`、`kmod-mt_wifi`/`kmod-warp`/`kmod-mediatek_hnat`、`htop`/`nano`/`tcpdump`

当前构建约 238 个包，`...-squashfs-factory.bin` ≈ 30.5 MiB，`...-squashfs-sysupgrade.bin` ≈ 28.6 MiB（rootfs squashfs ≈ 24.2 MiB，concord 二进制占大头）。

---

## 编译

### GitHub Actions
推送到任意分支或手动触发 `workflow_dispatch` 即可，产物在 Actions artifact 和 Release（tag 为构建时间）。

### 本地 Docker
```bash
docker compose build
mkdir -p immortalwrt
docker compose up -d
docker exec -it immortalwrt-build bash

# 容器内（源码目录 /home/builder/immortalwrt）
git clone --depth=1 --single-branch -b 25.12 https://github.com/chasey-dev/immortalwrt-mt798x-rebase.git .
# 把本仓库的 diy-part1.sh / files/ / H3C-NX30PRO.config 放进源码树对应位置后：
./scripts/feeds update -a && ./scripts/feeds install -a
cp H3C-NX30PRO.config .config
make defconfig
make download -j$(nproc)
make -j$(nproc)
```

产物在 `bin/targets/mediatek/filogic/`。

---

## 刷机

- **首次 / 从其他布局**：MTK U-Boot Web Failsafe 刷 `immortalwrt-mediatek-filogic-h3c_magic-nx30-pro-mtkuboot-squashfs-factory.bin`
  - 电脑静态 IP `192.168.1.2` → 断电按住 reset 上电 → `http://192.168.1.1` 上传 factory.bin
- **已有 ImmortalWrt**：刷 `...-squashfs-sysupgrade.bin`
- **从 24.10 NMBM layout 升级**：机型名从 `h3c,magic-nx30-pro-nmbm` 改为 `h3c,magic-nx30-pro-mtkuboot`，LuCI 普通升级会被机型校验拦下；需用 U-Boot failsafe 刷 factory.bin，或 SSH `sysupgrade -n -F`。跨大版本（opkg→apk、WiFi 配置格式不同）建议不保留配置。

---

## 使用注意

### nikki（concord）面板
concord 核心**不会自动下载 dashboard**，包里也不带任何面板。「打开面板」读取 `/etc/nikki/run/ui/`（`ui_path` 默认 `ui`，设置了 `UI Name` 则在 `ui/<name>/`）。把 zashboard 等静态构建解压进去即可，例如 zashboard `dist-cdn-fonts.zip`：
```bash
# 路由器上
mkdir -p /etc/nikki/run/ui
# 将 dist 内文件解压到 /etc/nikki/run/ui/（含 index.html）
```
之后面板地址：`http://<router>:9090/ui/`。

### 重要：DNS 配置不要带 `#自动选择`
如果订阅 profile 的 `dns.nameserver` 写成 `https://8.8.8.8/dns-query#自动选择`，而 profile 里没有叫 `自动选择` 的代理组，concord 会把 `自动选择` 当作**网卡名**去查，内核找不到就反复调用 `/sbin/modprobe`（每秒 ~40 次 fork），导致双核 CPU 100%。解决方法：删掉 `#...` 后缀，或改成实际存在的代理组名（如 `#节点选择`）。更新订阅后如果又出现该后缀需要再删一次。

### IPv6（纯 SLAAC）
- WAN（PPPoE）：`option ipv6 'auto'`、`option delegate '1'`
- WAN DHCP：`ignore=1`
- LAN：`ip6assign=64`；DHCP=lan：`ra=server`、`ra_slaac=1`、`ra_flags=none`、`dhcpv6=disabled`、`ndp=disabled`、`ra_dns=1`、`master=0`
- 多余的 `wan6`（eth1 上的 DHCPv6 客户端）可以删除，PPPoE 自动生成的 `wan_6` 负责 IPv6-PD
- 公网访问设备需在防火墙「通信规则」加 wan→lan、family ipv6、指定端口的放行规则

### 其他
- 旧 firmware 的 Wi-Fi/PPPoE/订阅等配置均不保存在本仓库中
