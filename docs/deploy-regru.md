# Запуск сайта на reg.ru

Сайт работает как три контейнера на одном облачном сервере: PostgreSQL, приложение (Rails и админка) и Caddy.
Caddy сам получает и продлевает HTTPS-сертификат. Всё описано в [`deploy/compose.yml`](../deploy/compose.yml).

> **Обычный хостинг не подойдёт.** Тариф «Хост-0» рассчитан на PHP-сайты: Docker, PostgreSQL и постоянно
> работающие процессы (приём заявок, уведомления) на нём не запустить. Нужен облачный сервер (VPS) в Рег.облаке.
> Домен vufschool.ru остаётся в reg.ru, его нужно только направить на новый сервер.

## 0. Идентификация в reg.ru

В личном кабинете висят два предупреждения:

- нужно пройти идентификацию через Госуслуги — с 1 сентября 2026 года без неё недоступны операции с доменами .ru;
- нужно подтвердить данные администратора домена vufschool.ru.

Пройдите обе сразу (кнопка «Узнать подробнее» на главной кабинета). Иначе можно упереться в запрет на шаге 2,
при смене DNS домена.

## 1. Заказать облачный сервер

reg.ru → «Облачные серверы» (Рег.облако) → «Создать сервер»:

- **Образ:** вкладка «Приложения и панели управления» → **Docker** (Ubuntu 26.04 LTS): Docker уже установлен.
  Можно взять и чистую Ubuntu — тогда Docker ставится на шаге 3.
- **Регион:** Москва.
- **Тариф:** «Стандартный», **Stdp C2-M2-D40** (2 ядра, 2 ГБ памяти, 40 ГБ NVMe).
  - По конфигуратору на 28.11.2026: около 1 290 ₽ в месяц плюс плавающий IP — около 190 ₽ в месяц.
  - В работе сайт с базой занимают около 0,4 ГБ памяти, но 1 ГБ мало для сборки.
  - Если школа — юрлицо, посмотрите тариф «Free Tier C2-M4-D40» с пометкой «бесплатно для юрлиц»; условия — на странице заказа.
- **SSH-ключ:** добавьте свой публичный ключ. Если его нет, создайте в PowerShell командой `ssh-keygen -t ed25519`
  и вставьте содержимое файла `C:\Users\<вы>\.ssh\id_ed25519.pub`.
- **Резервное копирование reg.ru** — по желанию, как дополнение к собственным копиям (шаг 7).

По 152-ФЗ данные заявок должны храниться в России — дата-центр reg.ru в Москве это обеспечивает.
Тариф «Производительный ФЗ-152» (аттестованная инфраструктура) нужен при повышенных требованиях к защите,
этот вопрос лучше уточнить у юриста.

## 2. Направить домен на сервер

1. Скопируйте IP-адрес нового сервера из панели Рег.облака.
2. Личный кабинет → «Домены» → vufschool.ru → «DNS-серверы и управление зоной».
3. Сейчас у домена DNS-серверы хостинга (`ns1.hosting.reg.ru`). Выберите **DNS-серверы REG.RU**
   (`ns1.reg.ru`, `ns2.reg.ru`) и в зоне домена добавьте две A-записи:
   - `@` → IP сервера;
   - `www` → IP сервера.
4. Если на хостинге есть почта `@vufschool.ru`, до смены DNS перенесите её MX-записи (или подключите почту
   reg.ru или Яндекс 360). Иначе письма перестанут приходить.

Обновление DNS занимает от нескольких минут до нескольких часов. Проверить в PowerShell: `nslookup vufschool.ru` —
в ответе должен быть IP сервера.

## 3. Подготовить сервер (один раз)

Подключитесь из PowerShell: `ssh root@<IP сервера>`. Дальше команды выполняются на сервере.

```bash
apt update && apt upgrade -y

# Только если выбрали чистую Ubuntu, а не образ Docker:
apt install -y docker.io docker-compose-v2 git

# Файл подкачки: со 2 ГБ памяти сборка идёт спокойнее
fallocate -l 2G /swapfile && chmod 600 /swapfile && mkswap /swapfile && swapon /swapfile
echo '/swapfile none swap sw 0 0' >> /etc/fstab

# Снаружи нужны только SSH и веб
ufw allow OpenSSH && ufw allow 80/tcp && ufw allow 443/tcp && ufw allow 443/udp && ufw --force enable

# Проверка Docker
docker run --rm hello-world
```

Если `docker run --rm hello-world` не может скачать образ, включите прокси Docker Hub от reg.ru и повторите проверку.
Когда файла `/etc/docker/daemon.json` ещё нет:

```bash
echo '{ "registry-mirrors": ["https://docker-hub.reg.ru"] }' > /etc/docker/daemon.json
systemctl restart docker
```

Если файл уже есть, добавьте в него ключ `"registry-mirrors"`, не стирая остальное.

## 4. Скачать код с GitHub

Репозиторий приватный. Серверу нужен отдельный ключ только на чтение (deploy key):

```bash
ssh-keygen -t ed25519 -f ~/.ssh/vufschool_deploy -N "" -C "vufschool-server"
cat ~/.ssh/vufschool_deploy.pub
```

Скопируйте выведенную строку и добавьте её в GitHub: репозиторий vxrap/vufschool → Settings → Deploy keys →
Add deploy key. Галочку «Allow write access» **не** ставьте. Затем:

```bash
printf 'Host github.com\n  IdentityFile ~/.ssh/vufschool_deploy\n  IdentitiesOnly yes\n' >> ~/.ssh/config
git clone git@github.com:vxrap/vufschool.git ~/vufschool
```

## 5. Настроить

```bash
cd ~/vufschool/deploy
cp ../.env.example .env
chmod 600 .env
openssl rand -hex 64   # значение для SECRET_KEY_BASE
openssl rand -hex 24   # значение для DB_PASSWORD
nano .env
```

Что заполнить в `.env`:

| Переменная | Значение |
|---|---|
| `DOMAIN` | `vufschool.ru` |
| `APP_HOST` | `https://vufschool.ru` |
| `APP_HOSTS` | `vufschool.ru,www.vufschool.ru` |
| `SECRET_KEY_BASE` | первая строка от `openssl rand -hex 64` |
| `DB_PASSWORD` | строка от `openssl rand -hex 24` |
| `ADMIN_EMAIL`, `ADMIN_PASSWORD` | почта и временный пароль первого администратора (не короче 10 символов) |
| `TELEGRAM_BOT_TOKEN`, `SMTP_*` | по желанию: их можно задать и позже в админке |

`DB_HOST` и `TRUSTED_PROXIES` оставьте пустыми: база и Caddy работают на том же сервере.
Сохраните файл в nano: Ctrl+O, Enter, Ctrl+X.

## 6. Запустить

```bash
docker compose up -d --build
docker compose ps
```

Первая сборка занимает 5–10 минут. Через 1–2 минуты после неё у `web` появится статус `healthy`.
Посмотреть журнал сайта: `docker compose logs -f web` (выход — Ctrl+C).

Caddy получит сертификат, как только домен будет указывать на сервер. Если DNS ещё не обновился, Caddy повторит попытку сам.

Дальше:

1. Откройте https://vufschool.ru и https://vufschool.ru/admin.
2. Войдите с `ADMIN_EMAIL` и `ADMIN_PASSWORD` и **смените пароль в профиле**.
3. Удалите строку `ADMIN_PASSWORD` из `deploy/.env` и выполните `docker compose up -d`.
4. В админке пройдите чек-лист на сводке: фото преподавателей, отзывы, реквизиты, политика и оферта, уведомления.

## 7. Резервные копии

```bash
bash ~/vufschool/deploy/backup.sh
```

Скрипт кладёт копию базы и загруженных фото в `/var/backups/vufschool` и удаляет копии старше 14 дней.
Чтобы копии делались каждую ночь, выполните `crontab -e` и добавьте строку:

```
30 3 * * * bash /root/vufschool/deploy/backup.sh >> /var/log/vufschool-backup.log 2>&1
```

Копии на том же сервере не спасут, если сломается сам сервер. Время от времени скачивайте их к себе
(PowerShell: `scp root@<IP>:/var/backups/vufschool/* .`) или включите резервное копирование reg.ru.

Восстановление на чистую базу — команды выполняются из `~/vufschool/deploy`:

```bash
docker compose down
docker volume rm vufschool_db                     # стирает текущую базу!
docker compose up -d db
gunzip -c /var/backups/vufschool/db-<дата>.sql.gz | docker compose exec -T db psql -U vuf -d postgres
docker run --rm -v vufschool_storage:/rails/storage -v /var/backups/vufschool:/backup postgres:17-alpine \
  tar xzf /backup/storage-<дата>.tgz -C /rails
docker compose up -d
```

## 8. Обновления

Новую версию из GitHub ставит одна команда:

```bash
cd ~/vufschool && git pull && cd deploy && docker compose up -d --build && docker image prune -f
```

Миграции базы выполняются автоматически при старте. Сайт недоступен 10–30 секунд, пока перезапускается контейнер.

## Если что-то не так

- **Браузер ругается на сертификат или сайт не открывается.** Смотрите `docker compose logs caddy`.
  Обычно домен ещё не указывает на сервер или закрыты порты 80 и 443.
- **Ошибка 502.** Приложение ещё запускается. Проверьте `docker compose ps` и `docker compose logs web`.
- **Не скачиваются образы при сборке.** Включите прокси Docker Hub (шаг 3).
- **Не уходят письма о заявках.** Используйте SMTP с портом 465 или 587 (Яндекс 360, Mail.ru, почта reg.ru):
  порт 25 у облачных серверов обычно закрыт. Без TLS приложение письма не отправляет — см. журнал `[LeadNotifier] email:`.

## После переезда

- Тариф «Хост-0» и «Антивирус для сайта» больше не нужны: отключите их автопродление (оба действуют до 23.12.2026).
  Автопродление домена vufschool.ru оставьте.
- Требования безопасности к работе сайта описаны в [docs/security-audit.md](security-audit.md), раздел
  «Что остаётся сделать владельцу». Этот способ запуска уже выполняет требования к прокси: Caddy ставит
  настоящий адрес клиента, а наружу открыты только порты 80 и 443.
