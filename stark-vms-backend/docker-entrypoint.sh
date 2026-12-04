#!/bin/sh
set -eu
upload_dir="${VMS_UPLOAD_DIR:-/data/vms-uploads}"
mkdir -p "$upload_dir"
# Railway mounts volumes as root. Initialize only the application's subdirectory,
# then run Spring Boot without root privileges.
if [ "$(id -u)" = "0" ]; then
  chown 10001:10001 "$upload_dir"
  exec gosu 10001:10001 java -XX:MaxRAMPercentage=75.0 -jar /app/app.jar
fi
exec java -XX:MaxRAMPercentage=75.0 -jar /app/app.jar
