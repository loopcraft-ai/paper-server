#!/bin/sh
set -eu

mkdir -p /data/plugins

# 首次启动时写入默认配置，之后由下方环境变量覆盖关键项。
for f in eula.txt server.properties; do
    if [ ! -f "/data/$f" ]; then
        cp "/defaults/$f" "/data/$f"
    fi
done

# 将 compose 中的设置写入 server.properties；每次启动以 compose 为准。
set_property() {
    key=$1
    value=$2
    if grep -q "^${key}=" /data/server.properties 2>/dev/null; then
        sed -i "s|^${key}=.*|${key}=${value}|" /data/server.properties
    else
        printf '%s=%s\n' "$key" "$value" >> /data/server.properties
    fi
}

[ -n "${ONLINE_MODE:-}" ] && set_property online-mode "$ONLINE_MODE"
[ -n "${WHITE_LIST:-}" ] && set_property white-list "$WHITE_LIST"
[ -n "${ENFORCE_WHITELIST:-}" ] && set_property enforce-whitelist "$ENFORCE_WHITELIST"
[ -n "${LEVEL_SEED:-}" ] && set_property level-seed "$LEVEL_SEED"

cd /data

if [ -z "${JVM_OPTS:-}" ]; then
    JVM_OPTS="-Xms2G -Xmx2G -XX:+UseG1GC"
fi

echo "Starting Paper ${MC_VERSION} build ${PAPER_BUILD} (Java $(java -version 2>&1 | head -n 1))"

# 有启动命令时，等服务端就绪后通过 stdin 注入；否则直接前台运行。
if [ -n "${STARTUP_COMMANDS:-}" ]; then
    rm -f /tmp/paper-stdin /tmp/paper-console.log
    mkfifo /tmp/paper-stdin
    # 先占住写端，否则 java 读取 FIFO 会一直阻塞在 open()。
    exec 3<>/tmp/paper-stdin
    java ${JVM_OPTS} -jar /opt/paper/paper.jar --nogui < /tmp/paper-stdin 2>&1 | tee /tmp/paper-console.log &
    server_pid=$!
    (
        while ! grep -q 'Done (' /tmp/paper-console.log 2>/dev/null; do
            sleep 1
        done
        printf '%s\n' "$STARTUP_COMMANDS" >&3
    ) &
    trap 'kill $server_pid 2>/dev/null || true' TERM INT
    wait $server_pid
else
    exec java ${JVM_OPTS} -jar /opt/paper/paper.jar --nogui
fi
