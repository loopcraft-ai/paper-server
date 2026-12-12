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
docker compose up -d
docker compose logs -f paper
```

`podman compose` 在 Windows 上依赖 `wsl.exe`，若被安全策略拦截可直接用 `docker compose`——它连的是同一个 Podman 引擎（Docker 兼容 API），效果等价。

若改了 Dockerfile / entrypoint 需要重建镜像：`docker compose up -d --build`。注意重建会从网上下载 Paper JAR，需要本机代理可用。

### 局域网访问

Podman 的 WSL 后端只把端口映射到宿主机 `127.0.0.1`（Windows 侧 `netstat` 看不到 `0.0.0.0:25565` 的监听，靠 WSL 的 localhost 转发），所以外部设备访问不到，需要用 portproxy 做一层转发。这是 Docker Desktop 不需要、而 Podman 需要的原因（见下）。

**核心约束**：portproxy 的监听地址不能用 `0.0.0.0`。`0.0.0.0:25565` 会连同 `127.0.0.1:25565` 一起占住，容器发布端口时报 `address already in use` 起不来。正确做法是监听**具体的局域网 IP**。

先确认当前局域网 IP（DHCP 会变，`ipconfig` 里的 WLAN 地址），再在管理员 PowerShell 执行：

```powershell
# 删除失效/冲突的旧规则（换成实际的监听地址；如果记不清，用 show all 看）
netsh interface portproxy show all
netsh interface portproxy delete v4tov4 listenaddress=<旧IP> listenport=25565

# 按当前局域网 IP 重建
netsh interface portproxy add v4tov4 listenaddress=192.168.31.100 listenport=25565 connectaddress=127.0.0.1 connectport=25565
```

防火墙规则已经存在（常规规则 `Minecraft Paper 25565` + Hyper-V 规则同名），一般不需要重复添加。若 `Get-NetFirewallRule -DisplayName "Minecraft Paper 25565"` 查不到，再补：

```powershell
New-NetFirewallRule -DisplayName "Minecraft Paper 25565" -Direction Inbound -Protocol TCP -LocalPort 25565 -Action Allow -Profile Any
```

局域网设备连 `<当前局域网IP>:25565`，本机连 `127.0.0.1:25565`，端口都是 25565。

撤销：

```powershell
netsh interface portproxy delete v4tov4 listenaddress=192.168.31.100 listenport=25565
Remove-NetFirewallRule -DisplayName "Minecraft Paper 25565"
```

**为什么 Docker Desktop 不用这套**：Docker Desktop 的 Windows 端有 `com.docker.backend`/vpnkit 这类用户态端口代理，`-p` 直接把 Windows socket 绑到 `0.0.0.0`，局域网原生可达，只有首次绑定时弹一次防火墙授权。Podman 的 WSL 后端没有这层，端口只经 WSL 的转发暴露到 `127.0.0.1`。想彻底摆脱手工 portproxy，可以让 Podman 用 gvproxy（user-mode networking）或改用 Docker Desktop，但当前环境两者都不可行/已卸载。

### 换种子

种子只在世界首次生成时生效。改 `docker-compose.yml` 的 `LEVEL_SEED` 后，先停服并**备份/删除 `data/world`**，再重建容器，否则旧存档不会按新种子生成。

### 控制台命令

容器需带 stdin 启动；一次 `podman attach` 输入结束后 stdin 会关闭，需要重建容器才能再发命令。26.x 的 gamerule 用 snake_case，例如 `gamerule keep_inventory true`。
