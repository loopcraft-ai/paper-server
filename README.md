# Paper 26.3 服务器

用 Podman 在本地运行的 Minecraft Java 版 26.3 服务器（Paper build 273，Java 25）。

- 端口：`25565`
- 数据目录：`./data`（世界存档、配置、插件，容器重建不丢失）
- 模式：离线、无白名单、三个维度均开启 `keep_inventory`（死亡不掉落）
- 服务器设置集中在 `docker-compose.yml`，由 `docker-entrypoint.sh` 在每次启动时写入 `data/server.properties`，手动改 properties 会被覆盖。

## 当前使用的种子

`7965134851` — 全能开局，出生平原 `0,0`，170 格内村庄、试炼密室、废弃传送门、樱花林一应俱全。

| 结构 | 坐标 | 距出生点 |
| --- | --- | --- |
| 樱花林 | `-8, -88` | 88 格 |
| 平原村庄 | `48, 160` | 167 格 |
| 试炼密室 | `160, 48` | 167 格 |
| 废弃传送门 | `64, 144` | ~170 格 |
| 古城 | `-544, 128` | 559 格 |
| 要塞 | `-1564, -444` | 1626 格 |

下界堡垒与要塞都在传送门 218 格内；1500 格内有 10 个村庄，300 格内有尖峭/冰冻尖峰。

## 其他候选种子

以下种子均在 **Java 26.3** 上验证过（来源：Blockaria / MinecraftTools，2026-11~12）。注意 Java 与基岩版的种子不通用，结构坐标不同。

| 种子 | 类型 | 亮点 |
| --- | --- | --- |
| `7174113392652596466` | 村庄开局 | 村庄就在出生点，废弃传送门 170 格，试炼密室 275 格 |
| `6114953163112412634` | 速通 | 出生点废弃传送门，沙漠神殿 48 格，村庄 138 格，均在 138 格内 |
| `2480844646016609498` | 生存孤岛 | 海洋中的森林小岛，海底神殿 299 格、试炼密室 330 格 |
| `2888494643237562995` | 古城 | 草地出生点正下方就是古城，试炼密室 187 格、村庄 273 格 |
| `232560692678685541` | 试炼密室 | 平原出生点正下方即试炼密室，村庄 198 格、废弃传送门 253 格 |
| `1629966482718917383` | 樱花林 | 樱花林出生，试炼密室 151 格、村庄 187 格、古城 272 格 |
| `8366727255273152301` | 林地府邸 | 黑森林出生，林地府邸仅 16 格，硬核向 |
| `2859602876357265903` | 沙漠神殿 | 沙漠神殿在出生点，村庄仅 36 格 |
| `4083710742383724680` | 蘑菇岛 | 蘑菇岛 226 格（无 hostile mob），废弃传送门 66 格、海底神殿 209 格 |
| `2441302901` | 古城富集 | 古城距出生点仅 45 格，1500 格内 11 座古城，下界堡垒 91 格；但早期挖矿易触发幽匿感测体 |
| `-1813745601` | 建筑向 | 恶地 / 丛林 / 樱花林三生态交界，景观与建材兼具 |
| `8624896` | 速通 | 出生点可见外露要塞，北 120 格有村庄 |

## 使用

```powershell
cd D:\Codes\qiulin\paper-server
podman build -t local/paper:26.3-273 .
podman run -d --name minecraft-paper-26.3 --restart unless-stopped -p 25565:25565 `
  -e JVM_OPTS="-Xms2G -Xmx2G -XX:+UseG1GC" `
  -v "D:/Codes/qiulin/paper-server/data:/data" localhost/local/paper:26.3-273
```

`podman compose` 依赖 `wsl.exe`，若被安全策略拦截可改用上面的 `podman run`，效果等价。

### 用 compose 启动（推荐）

```powershell
cd D:\Codes\qiulin\paper-server
podman compose up -d
podman compose logs -f paper
```

若 `docker` CLI 未安装，用独立的 `docker-compose`（v2 以上）：`docker-compose up -d`。二者连的都是 Podman machine 暴露的 Docker 兼容 API（`//./pipe/docker_engine`），效果等价。

若改了 Dockerfile / entrypoint 需要重建镜像：`podman compose up -d --build`。注意重建会从网上下载 Paper JAR，需要本机代理可用。

### 局域网访问

**结论：不需要 portproxy，容器发布 `25565` 后局域网设备可直接连。** 前提是 WSL 用 mirrored 网络，并且关掉 WSL 的入站防火墙。宿主机 `%USERPROFILE%\.wslconfig`：

```ini
[ wsl2 ]
networkingMode=mirrored
autoProxy=true
dnsTunneling=true
firewall=false
```

`networkingMode=mirrored` 让 WSL 直接复用宿主机的网卡和 IP（虚拟机里 `ip addr` 看到的 `eth2` 就是宿主机的局域网地址），所以容器绑在 `0.0.0.0:25565` 的端口对外界可见，不需要任何中间转发。

`firewall=false` 是必需的：mirrored 模式下入站由 Hyper-V 防火墙过滤，`New-NetFirewallRule` 建的经典规则对它不生效，表现就是**端口在监听、规则也显示放行、但外部连接超时**。关掉这层过滤后流量回到经典防火墙，已有规则即可放行。代价是该 WSL 的入站不再受 Hyper-V 防火墙管控，家庭内网可接受。

改完 `.wslconfig` 要到 WSL 侧生效，按这个顺序（不要直接 `wsl --shutdown`，否则 Podman 的 Windows 侧代理进程会残留成孤儿，占着 `\\.\pipe\podman-machine-default` 导致下次 `machine start` 报 "named pipe is still in use"）：

```powershell
podman machine stop
wsl --shutdown
podman machine start
```

**自测陷阱（重要）**：在宿主机上连自己的局域网 IP（如 `192.168.31.100:25565`）会**超时**，这是 Windows 的 loopback 短路 + mirrored 回环转发的假象，**不代表局域网不可用**。判断是否真的通，必须用同一 WiFi 下的另一台设备（手机/另一台电脑）连 `<宿主机局域网IP>:25565`。

若之前加过 `netsh interface portproxy` 规则，现在已不需要，建议删掉以免占用端口（需管理员）：`netsh interface portproxy delete v4tov4 listenaddress=<IP> listenport=25565`。

**与 Docker Desktop 的差异**：Docker Desktop 自带 `com.docker.backend`/vpnkit 用户态代理，`-p` 直接绑 Windows socket；Podman 走 WSL，需要上面这套 mirrored + firewall 配置才有同样效果。本机 `127.0.0.1:25565` 两种方式都能连。

### 换种子

种子只在世界首次生成时生效。改 `docker-compose.yml` 的 `LEVEL_SEED` 后，先停服并**备份/删除 `data/world`**，再重建容器，否则旧存档不会按新种子生成。

### 控制台命令

容器需带 stdin 启动；一次 `podman attach` 输入结束后 stdin 会关闭，需要重建容器才能再发命令。26.x 的 gamerule 用 snake_case，例如 `gamerule keep_inventory true`。
