FROM eclipse-temurin:21-jdk AS build
WORKDIR /app
COPY . .
RUN chmod +x gradlew && ./gradlew bootJar --no-daemon

FROM eclipse-temurin:21-jre
RUN apt-get update && apt-get install -y --no-install-recommends gosu && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY --from=build /app/build/libs/*.jar /app/app.jar
COPY docker-entrypoint.sh /app/docker-entrypoint.sh
RUN chmod +x /app/docker-entrypoint.sh && mkdir -p /data/vms-uploads && chown 10001:10001 /data/vms-uploads
ENV VMS_UPLOAD_DIR=/data/vms-uploads
ENV TZ=Asia/Dhaka
ENTRYPOINT ["/app/docker-entrypoint.sh"]
