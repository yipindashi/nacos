#!/usr/bin/env bash
set -euo pipefail

# Nacos 容器入口：直接前台启动 nacos-server.jar（不调用 startup.sh，避免其后台 nohup 与交互式密钥提示）
NACOS_HOME="${NACOS_HOME:-/opt/nacos}"
NACOS_MODE="${NACOS_MODE:-standalone}"
NACOS_DEPLOYMENT_TYPE="${NACOS_DEPLOYMENT_TYPE:-merged}"
NACOS_FUNCTION_MODE="${NACOS_FUNCTION_MODE:-all}"

# 认证必需项：必须为非空（token.key 需为解码后不少于 32 字节的 Base64 字符串），否则 Nacos 拒绝启动
NACOS_TOKEN_SECRET_KEY="${NACOS_TOKEN_SECRET_KEY:-VGhpc0lzTXlDdXN0b21TZWNyZXRLZXkwMTIzNDU2Nzg=}"
NACOS_SERVER_IDENTITY_KEY="${NACOS_SERVER_IDENTITY_KEY:-nacos}"
NACOS_SERVER_IDENTITY_VALUE="${NACOS_SERVER_IDENTITY_VALUE:-nacos}"

if [ "${NACOS_MODE}" = "standalone" ]; then
  read -r -a NACOS_MEMORY_ARGS <<< "${NACOS_MEMORY:--Xms512m -Xmx1g -Xmn256m}"
else
  read -r -a NACOS_MEMORY_ARGS <<< "${NACOS_MEMORY:--Xms2g -Xmx2g -Xmn1g -XX:MetaspaceSize=128m -XX:MaxMetaspaceSize=320m}"
fi

JAVA_OPTS=(
  "${NACOS_MEMORY_ARGS[@]}"
  "-Dnacos.home=${NACOS_HOME}"
  "-Dnacos.deployment.type=${NACOS_DEPLOYMENT_TYPE}"
  "-Dnacos.plugin.auth.nacos.token.secret.key=${NACOS_TOKEN_SECRET_KEY}"
  "-Dnacos.core.auth.server.identity.key=${NACOS_SERVER_IDENTITY_KEY}"
  "-Dnacos.core.auth.server.identity.value=${NACOS_SERVER_IDENTITY_VALUE}"
  "-Dloader.path=${NACOS_HOME}/plugins,${NACOS_HOME}/plugins/health,${NACOS_HOME}/plugins/cmdb,${NACOS_HOME}/plugins/selector"
  "--add-opens=java.base/java.lang=ALL-UNNAMED"
  "--add-opens=java.base/java.lang.reflect=ALL-UNNAMED"
  "--add-opens=java.base/java.util=ALL-UNNAMED"
)

if [ "${NACOS_MODE}" = "standalone" ]; then
  JAVA_OPTS+=("-Dnacos.standalone=true")
fi

# 与上游 startup.sh 一致：functionMode=all 表示不设置该属性（Nacos 将 all 视为非法值并排除 naming 模块）
if [ -n "${NACOS_FUNCTION_MODE}" ] && [ "${NACOS_FUNCTION_MODE}" != "all" ]; then
  JAVA_OPTS+=("-Dnacos.functionMode=${NACOS_FUNCTION_MODE}")
fi

mkdir -p "${NACOS_HOME}/logs" "${NACOS_HOME}/data"
JAVA_BIN="${JAVA_HOME:-/opt/java/openjdk}/bin/java"
if [ ! -x "${JAVA_BIN}" ]; then
  JAVA_BIN="$(command -v java)"
fi

exec "${JAVA_BIN}" "${JAVA_OPTS[@]}" \
  -jar "${NACOS_HOME}/target/nacos-server.jar" \
  --spring.config.additional-location="file:${NACOS_HOME}/conf/" \
  --logging.config="${NACOS_HOME}/conf/nacos-logback.xml" \
  --server.max-http-request-header-size=524288 \
  "$@"
