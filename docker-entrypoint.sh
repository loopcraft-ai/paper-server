#!/bin/sh
set -eu

mkdir -p /data/plugins

# 仅在首次启动时写入默认配置，之后完全保留用户的修改。
for f in eula.txt server.properties; do
    if [ ! -f "/data/$f" ]; then
        cp "/defaults/$f" "/data/$f"
    fi
done

cd /data

# JVM_OPTS 由 docker-compose.yml 传入；留空时使用合理默认值。
if [ -z "${JVM_OPTS:-}" ]; then
    JVM_OPTS="-Xms2G -Xmx2G -XX:+UseG1GC"
fi

echo "Starting Paper ${MC_VERSION} build ${PAPER_BUILD} (Java $(java -version 2>&1 | head -n 1))"
exec java ${JVM_OPTS} -jar /opt/paper/paper.jar --nogui
