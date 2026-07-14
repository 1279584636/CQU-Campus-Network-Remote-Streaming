# 重庆大学校园网远程串流指南

[![OpenWrt](https://img.shields.io/badge/OpenWrt-22.03-blue.svg)](https://openwrt.org/)
[![Moonlight](https://img.shields.io/badge/Moonlight-Sunshine-orange.svg)](https://moonlight-stream.org/)
[![Platform](https://img.shields.io/badge/Platform-RAX3000M-brightgreen.svg)]()

> 在重庆大学校园网（无公网 IP、无 IPv6、硬 NAT）环境下，实现从实验室/教室远程串流宿舍电脑的完整方案。

---

## 📖 项目背景

重庆大学的校园网是一个大局域网，通常分配 `10.x.x.x` 的内网 IP。主要痛点：

- **多设备限制**：校园网账号限制设备数量（2 移动端 + 1 PC 端）
- **无公网 IP**：学校不提供公网 IPv4 或 IPv6
- **硬 NAT**：对称型 NAT 导致 P2P 打洞工具（如 Tailscale）完全不可用
- **IP 动态变化**：DHCP 分配的 IP 会不定期变化

本项目旨在**彻底解决校内远程串流问题**，让你在教室、图书馆都能流畅串流宿舍电脑。

---

## ⚠️ 方案局限性（请务必阅读）

经过实测，以下**校外访问方案在重庆大学均不可行**：

| 方案 | 测试结果 | 原因 |
|------|---------|------|
| 学校官方 VPN | ❌ 失败 | 无法转发 Moonlight UDP 视频流 |
| 公网 IPv6 | ❌ 不可用 | 学校不提供公网 IPv6 地址 |
| Tailscale 打洞 | ❌ 失败 | 对称型 NAT（硬 NAT），延迟 1000ms+ |

**结论**：本教程**仅适用于校园网内部**（宿舍 ↔ 教室/图书馆）。校外访问目前没有可靠的解决方案。

---

## 🎯 最终效果

| 场景 | 连接方式 | 延迟 | 画质 | 状态 |
|------|---------|------|------|------|
| 宿舍内（局域网） | 内网 IP 直连 | ~10ms | 4K 60fps | ✅ 完美 |
| 教室/实验室（校园网） | 路由器 WAN IP + 端口转发 | ~15-20ms | 1080p 60fps | ✅ 流畅 |
| 校外（任何方案） | — | — | — | ❌ 不可用 |

---

## 📚 与现有教程的关系

本教程与酷安 [@舰娘指航](https://www.coolapk.com/feed/62335057) 的《零门槛串流术》是**互补关系**：

| 对比项 | 酷安通用教程 | 本教程（校园网特供） |
|--------|------------|-------------------|
| 覆盖内容 | Sunshine/Moonlight 基础配置、IPv6 公网串流 | 校园网大内网环境下的远程串流 |
| 适用场景 | 有公网 IPv6 的家庭网络 | 无公网 IP 的校园网 |
| 核心方案 | DDNS + IPv6 | 端口转发 + WOL + Telegram Bot IP 推送 |

> **建议**：如果你是第一次接触 Moonlight 串流，建议先跟着酷安教程完成前三步（确保局域网串流正常），再来参考本教程的校园网特供部分。

---

## 🛠 硬件与软件清单

### ⚠️ 刚需说明

| 要求 | 说明 |
|------|------|
| **路由器（必需）** | 必须有一台刷写了 OpenWrt/Kwrt 的路由器。普通路由器或电脑直连无法实现端口转发、WOL 唤醒等功能。 |
| **有线连接（必需）** | 电脑**必须通过网线连接路由器**，不能用 WiFi。原因：① WOL 依赖有线网卡；② 有线连接延迟更低、更稳定；③ 无线网卡关机后会断电，无法被唤醒。 |

### 硬件清单

| 设备 | 型号/配置 | 备注 |
|------|----------|------|
| 路由器 | **中国移动 RAX3000M eMMC 算力版** | ⚠️ 必需，刷 OpenWrt/Kwrt |
| 电脑（服务端） | **机械革命 翼龙15 Pro** / R7-8845HS + RTX 4060 | ⚠️ 必须插网线连接路由器 |
| 客户端设备 | 手机/平板/笔记本 | 安装 Moonlight，WiFi 连接即可 |

### 🛒 路由器购买建议

**强烈建议在闲鱼购买已刷好第三方系统的版本**：

| 方案 | 优点 | 缺点 |
|------|------|------|
| 闲鱼购买已刷机版本 | ✅ 到手即用，无需折腾刷机 | ❌ 价格比原厂稍贵 |
| 购买原厂自行刷机 | ✅ 价格便宜 | ❌ 需要拆机、TTL 线，对新手极不友好，容易变砖 |

> **建议**：搜索“RAX3000M 刷好 OpenWrt”或“RAX3000M 已刷”，购买已刷好的版本。

### 软件清单

| 软件 | 用途 |
|------|------|
| [Kwrt 固件](https://www.right.com.cn/forum/thread-8432699-1-1.html) | OpenWrt 第三方固件（已集成 UA2F） |
| [Sunshine](https://github.com/LizardByte/Sunshine) | 服务端串流软件 |
| [Moonlight](https://moonlight-stream.org/) | 客户端串流软件 |

---

## 📋 前置条件

### 1. 确认校园网内网互通（关键！）

在开始所有配置之前，**必须确认宿舍和教室的网络是互通的**：

1. 在宿舍 OpenWrt 后台查看 WAN 口 IP（如 `10.244.9.195`）
2. **带上笔记本电脑**，连接到教室或图书馆的校园网
3. 打开终端（CMD），执行：

```bash
ping 10.244.9.195
```

4. **判断**：
   - ✅ **有回复（实测约 6ms）**：网络互通，本方案适用
   - ❌ **请求超时**：学校做了 VLAN 隔离，端口转发方案无效

### 2. 确认 NAT 类型（了解即可）

如果你考虑过使用 Tailscale/ZeroTier：

- **实测结论**：重庆大学校园网为**对称型 NAT（硬 NAT）**，Tailscale 无法打洞
- **具体表现**：连接后延迟高达 **1000ms+**，丢包严重
- **建议**：放弃虚拟组网方案

### 3. 完成 Moonlight + Sunshine 基础配置

如果还没配置好局域网串流，先跟着酷安教程完成前三步：

👉 [酷安教程：零门槛解锁多终端串流术](https://www.coolapk.com/feed/62335057)

确保**宿舍 WiFi 下**平板/手机能正常串流电脑后，再继续。

---

## 🚀 核心配置步骤

### 一、OpenWrt 基础设置

#### 1.1 刷写固件

> **固件来源**：恩山无线论坛 [逆风飞叶](https://www.right.com.cn/forum/thread-8432699-1-1.html)
>
> 下载地址：`https://www.123684.com/s/Y5n7Vv-Art3A`

- **默认后台地址**：`192.168.5.1`
- **默认用户名/密码**：`root` / `root`
- **固件特点**：已集成 UA2F 插件，可绕过校园网多设备限制

#### 1.2 绑定电脑静态 IP

为防止电脑 IP 变化导致端口转发失效：

1. 进入 **网络 → DHCP/DNS → 静态地址分配**
2. 添加规则：
   - **MAC 地址**：选择电脑的**有线网卡** MAC
   - **IP 地址**：`192.168.5.100`（或任意好记的地址）
3. 保存并应用

> **注意**：有线网卡和无线网卡的 MAC 地址不同！务必绑定**有线网卡**的 MAC。

---

### 二、端口转发配置

#### 2.1 Moonlight 需要转发的端口

| 协议 | 外部端口 | 内部端口 | 说明 |
|------|---------|---------|------|
| TCP | 47984, 47989, 48010 | 同左 | 控制信号、配对 |
| UDP | 47998, 47999, 48000, 48002, 48010 | 同左 | 视频流、音频流 |

#### 2.2 在 OpenWrt 中添加端口转发

1. 进入 **网络 → 防火墙 → 端口转发**
2. 逐条添加上述端口规则
3. **高级设置 → 源 IP 地址**：填入 `10.0.0.0/8`（仅允许校园网内访问）
4. **内部 IP 地址**：指向电脑静态 IP（如 `192.168.5.100`）

#### 2.3 （可选）远程访问路由器后台

如需在教室访问路由器管理界面：

| 协议 | 外部端口 | 内部 IP | 内部端口 |
|------|---------|---------|---------|
| TCP | 8080 | 192.168.5.1 | 80 |

> ⚠️ **安全提醒**：务必在高级设置中限制源 IP 为 `10.0.0.0/8`。

---

### 三、网络唤醒（WOL）配置

#### 3.1 电脑端设置

**BIOS 设置：**
- 开启 **Wake on LAN** 或 **Power on by PCIE Device**
- 关闭 **ErP** / **EuP** 节能模式（如有）

**Windows 设置：**

1. 打开 **设备管理器 → 网络适配器**，双击有线网卡
2. **电源管理** 选项卡：
   - ✅ 勾选“允许此设备唤醒计算机”
   - ❌ **取消勾选**“允许计算机关闭此设备以节约电源”（关键！）
3. **高级** 选项卡：
   - 开启“魔术封包唤醒”或“Wake on Magic Packet”

**关闭 Windows 快速启动：**

控制面板 → 电源选项 → 选择电源按钮的功能 → 取消勾选“启用快速启动”

#### 3.2 路由器端配置

**安装 etherwake：**

```bash
opkg update
opkg install etherwake
```

**测试唤醒（SSH 中执行）：**

```bash
etherwake -i br-lan 28:D0:43:97:44:2C
```
（将 MAC 地址替换为你的有线网卡 MAC）

**在 OpenWrt 网页中唤醒：**

1. 进入 **网络 → 网络唤醒（Wake on LAN）**
2. 确保勾选 **“发送到广播地址”**
3. 选择电脑，点击“唤醒主机”

> 如果网页中找不到“网络唤醒”，请在软件包中安装 `luci-app-wol` 和 `etherwake`。

---

### 四、动态 IP 解决方案（Telegram Bot）

校园网 WAN 口 IP 会不定期变化，通过 Telegram Bot 可随时查询最新 IP。

#### 4.1 创建 Telegram Bot

1. 在 Telegram 搜索 `@BotFather`，发送 `/newbot` 创建机器人
2. 记录获得的 **Bot Token**
3. 搜索 `@userinfobot` 获取你的 **Chat ID**
4. 在 Telegram 中搜索你的机器人，点击 **Start**

#### 4.2 部署查询脚本

**一键写入脚本（SSH 中执行）：**

```bash
cat << 'EOF' > /root/tg_polling.sh
#!/bin/sh

TG_BOT_TOKEN="你的_BOT_TOKEN"
ALLOWED_CHAT_ID="你的_CHAT_ID"
OFFSET_FILE="/tmp/tg_bot_offset"

if [ -f "$OFFSET_FILE" ]; then
    OFFSET=$(cat "$OFFSET_FILE")
else
    OFFSET=0
fi

while true; do
    RESPONSE=$(curl -s --max-time 45 "https://api.telegram.org/bot${TG_BOT_TOKEN}/getUpdates?offset=${OFFSET}&timeout=30")

    if [ -z "$RESPONSE" ] || ! echo "$RESPONSE" | grep -q '"ok":true'; then
        sleep 5
        continue
    fi

    UPDATE_ID=$(echo "$RESPONSE" | jsonfilter -e '@.result[0].update_id')

    if [ -n "$UPDATE_ID" ]; then
        CHAT_ID=$(echo "$RESPONSE" | jsonfilter -e '@.result[0].message.chat.id')
        TEXT=$(echo "$RESPONSE" | jsonfilter -e '@.result[0].message.text')

        if [ "$CHAT_ID" = "$ALLOWED_CHAT_ID" ]; then
            if [ "$TEXT" = "/ip" ] || [ "$TEXT" = "ip" ]; then
                CURRENT_IP=$(ubus call network.interface.wan status | jsonfilter -e '@["ipv4-address"][0].address')
                if [ -z "$CURRENT_IP" ]; then
                    CURRENT_IP="未获取到校园网 IP"
                fi
                MESSAGE="🌐 宿舍路由器当前内网 IP：%0A$CURRENT_IP"
                curl -s -X POST "https://api.telegram.org/bot${TG_BOT_TOKEN}/sendMessage" \
                    -d "chat_id=${ALLOWED_CHAT_ID}" \
                    -d "text=${MESSAGE}" > /dev/null
            fi
        fi

        OFFSET=$((UPDATE_ID + 1))
        echo "$OFFSET" > "$OFFSET_FILE"
    fi

    sleep 1
done
EOF
```

**赋予权限并启动：**

```bash
chmod +x /root/tg_polling.sh
nohup /root/tg_polling.sh > /dev/null 2>&1 &
```

#### 4.3 开机自启

进入 **系统 → 启动项 → 本地启动脚本**，在 `exit 0` 上方添加：

```bash
nohup /root/tg_polling.sh > /dev/null 2>&1 &
```

#### 4.4 使用方法

在 Telegram 中向机器人发送 `/ip` 或 `ip`，即可获取宿舍路由器当前 WAN IP。

---

### 五、客户端连接与远程访问

#### 5.1 校园网内使用 Moonlight 串流
在教室或图书馆等校园网环境下，打开设备上的 Moonlight 客户端，点击右上角的 **"+"** 号（Add PC），手动输入 **宿舍路由器的 WAN 口 IP**（即通过 Telegram Bot 获取到的 IP）来进行连接，**不要**输入电脑局域网的内网 IP。

#### 5.2 校园网内远程访问路由器后台
如果你在教室需要访问宿舍路由器的后台网页，在浏览器地址栏中必须加上你在配置端口转发时设置的**外部端口**。例如，如果你在步骤 2.3 中配置的外部端口是 `8080`，则在浏览器中输入 `http://路由器WAN口IP:8080` 即可访问。

---

## 🔒 安全配置建议

| 配置项 | 建议值 | 说明 |
|--------|--------|------|
| 源 IP 白名单 | `10.0.0.0/8` | 仅允许校园网内访问 |
| SSH 端口 | `2222`（自定义） | 避免被扫描 |
| Web 后台端口 | `8080`（自定义） | 同上 |
| OpenWrt 密码 | 12 位以上乱码 | 最后防线 |

**不要**在端口转发中填写 MAC 地址过滤——跨网段时 MAC 地址会被替换。

---

## 🐛 常见问题

### Q1：在教室 Ping 不通宿舍路由器怎么办？

说明学校做了 VLAN 隔离，本方案无效。可尝试 Tailscale/ZeroTier（但硬 NAT 环境下成功率极低）。

### Q2：为什么不用 Tailscale/ZeroTier？

实测 Tailscale 在重庆大学校园网：
- 打洞失败，走了国外中转节点（Relay）
- 延迟高达 **1000ms+**，丢包率 75%
- 原因是**对称型 NAT（硬 NAT）**

### Q3：WOL 唤醒后 Moonlight 连不上？

1. 检查电脑是否获取到 IP（路由器 DHCP 列表查看）
2. 检查端口转发是否指向了**有线网卡**的 IP
3. 确认 Windows 防火墙允许 Sunshine 通过

### Q4：Telegram Bot 收不到消息？

1. 确认路由器代理软件（OpenClash/PassWall）正常运行
2. 运行 `ps | grep tg_polling.sh` 检查脚本是否存活
3. 如进程已死，用 `nohup` 重新启动

### Q5：远程访问路由器 Web 界面显示白屏（TTYD 终端无法加载）？

TTYD 终端走 `7681` 端口，需额外添加端口转发：
- 外部端口：`7681`，内部 IP：`192.168.5.1`，内部端口：`7681`

### Q6：更换网线后 Moonlight 连不上了？

有线/无线网卡的 MAC 和 IP 不同。检查端口转发中的内部 IP 是否指向**当前有线网卡**的 IP。

### Q7：能校外访问吗？

**不能。** 重庆大学校园网：无公网 IPv4/IPv6，VPN 无法转发 UDP 串流流量，Tailscale 因硬 NAT 无法打洞。本教程仅适用于校园网内部。

---

## 📁 项目结构

```
CQU-Campus-Network-Remote-Streaming/
├── README.md
├── scripts/
│   └── tg_polling.sh      # Telegram Bot 查询脚本
└── docs/
    ├── 01-prerequisites.md
    ├── 02-port-forwarding.md
    ├── 03-wol.md
    ├── 04-telegram-bot.md
    └── 05-troubleshooting.md
```

---

## 📚 参考资料

- [恩山无线论坛：CMCC RAX3000M eMMC 版 OpenWrt 固件](https://www.right.com.cn/forum/thread-8432699-1-1.html)
- [酷安：零门槛解锁多终端串流术](https://www.coolapk.com/feed/62335057)
- [Sunshine 官方文档](https://github.com/LizardByte/Sunshine)
- [Moonlight 官方文档](https://moonlight-stream.org/)

---

## 📄 许可证

MIT License

---

## 📮 联系方式 / 反馈

如果在配置过程中遇到问题，或者有更好的建议，欢迎通过以下方式联系我：

1. **提交 Issue**：你可以直接在 GitHub 仓库中提交 [Issue](https://github.com/1279584636/CQU-Campus-Network-Remote-Streaming/issues) 描述你的问题。
2. **邮箱**：1279584636@qq.com

---

## 🙏 贡献

欢迎提交 Issue 或 PR！

---

## 附录 A：（未实测）Telegram Bot 远程唤醒思路

> ⚠️ **以下内容为思路记录，未经过完整测试，仅供参考。**

在 `tg_polling.sh` 中增加 `/wol` 命令分支，可实现 Telegram 远程唤醒：

```bash
# 在 case 分支中增加：
"/wol"|"wol")
    etherwake -i br-lan 28:D0:43:97:44:2C
    MESSAGE="💻 唤醒指令已发送，请等待 1-2 分钟"
    curl -s -X POST "https://api.telegram.org/bot${TG_BOT_TOKEN}/sendMessage" \
        -d "chat_id=${ALLOWED_CHAT_ID}" \
        -d "text=${MESSAGE}" > /dev/null
    ;;
```

**前提**：电脑已完成 WOL 配置且插着网线。
