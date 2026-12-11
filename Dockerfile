FROM eclipse-temurin:25-jre

ARG MC_VERSION=26.3
ARG PAPER_BUILD=273
ARG PAPER_SHA256=2279e4e07120679c8847eee24565b37494b8189b7fd9f33767a3757f2f041364
# 下载地址来自 Fill API v3 返回的 downloads."server:default".url
ARG PAPER_URL=https://fill-data.papermc.io/v1/objects/2279e4e07120679c8847eee24565b37494b8189b7fd9f33767a3757f2f041364/paper-26.3-273.jar

ENV DEBIAN_FRONTEND=noninteractive \
    MC_VERSION=${MC_VERSION} \
    PAPER_BUILD=${PAPER_BUILD}

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl \
    && rm -rf /var/lib/apt/lists/*

RUN mkdir -p /opt/paper /defaults \
    && curl -fsSL -o /opt/paper/paper.jar "${PAPER_URL}" \
    && echo "${PAPER_SHA256}  /opt/paper/paper.jar" | sha256sum -c -

COPY eula.txt server.properties /defaults/
COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

WORKDIR /data
EXPOSE 25565/tcp

ENTRYPOINT ["docker-entrypoint.sh"]
