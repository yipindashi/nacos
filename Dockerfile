# syntax=docker/dockerfile:1
# 构建阶段：Maven + JDK 17 编译 Nacos 发行包（控制台静态资源已提交在仓库中，无需再构建前端）
FROM maven:3.9.9-eclipse-temurin-17 AS build
WORKDIR /src
COPY . .
RUN mvn -B -Prelease-nacos,!dev \
      -Dmaven.test.skip=true -Drat.skip=true -Dspotbugs.skip=true \
      -Dcheckstyle.skip=true -Dspotless.check.skip=true \
      clean install \
    && DIST_DIR="$(dirname "$(dirname "$(find distribution/target -type f -name startup.sh | head -n 1)")")" \
    && test -f "${DIST_DIR}/target/nacos-server.jar" \
    && mkdir -p /out \
    && cp -a "${DIST_DIR}" /out/nacos

# 运行阶段：仅保留 JRE 与 Nacos 发行目录
FROM eclipse-temurin:17-jre-jammy
ENV NACOS_HOME=/opt/nacos
COPY --from=build /out/nacos /opt/nacos
COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod +x /usr/local/bin/docker-entrypoint.sh
WORKDIR /opt/nacos
EXPOSE 8848 9848 8080
ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
