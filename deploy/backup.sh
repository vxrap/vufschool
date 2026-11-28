#!/usr/bin/env bash
# Резервная копия базы и загруженных фото в /var/backups/vufschool; копии старше 14 дней удаляются.
#   sudo bash deploy/backup.sh
# Каждую ночь в 3:30 (sudo crontab -e), путь — к вашей копии репозитория:
#   30 3 * * * bash /root/vufschool/deploy/backup.sh >> /var/log/vufschool-backup.log 2>&1
# В копиях — персональные данные из заявок: каталог доступен только root.
set -euo pipefail
cd "$(dirname "$0")"

dest=/var/backups/vufschool
stamp=$(date +%F-%H%M)
mkdir -p "$dest"
chmod 700 "$dest"

docker compose exec -T db sh -c 'pg_dumpall -U "$POSTGRES_USER"' | gzip > "$dest/db-$stamp.sql.gz"
docker run --rm --volumes-from "$(docker compose ps -q web):ro" -v "$dest:/backup" postgres:17-alpine \
  tar czf "/backup/storage-$stamp.tgz" -C /rails storage

find "$dest" -name 'db-*.sql.gz' -mtime +14 -delete
find "$dest" -name 'storage-*.tgz' -mtime +14 -delete
echo "$(date '+%F %T') готово: $dest/db-$stamp.sql.gz, $dest/storage-$stamp.tgz"
