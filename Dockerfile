# check=error=true

# Продовый образ: собирает админку (Vue) и Rails-приложение в один контейнер.
# На сервере его собирает и запускает deploy/compose.yml вместе с PostgreSQL и HTTPS (docs/deploy-regru.md).
# Отдельный запуск и требования к прокси — README, раздел «Продакшен». Разработка — docker-compose.yml.
# Директивы # syntax нет намеренно: сборка не тянет фронтенд Dockerfile из Docker Hub.

ARG RUBY_VERSION=3.4.13
ARG NODE_VERSION=22

# --- Админка: Vue + Vite → backend/public/admin --------------------------------------------
FROM docker.io/library/node:${NODE_VERSION}-slim AS admin
WORKDIR /src/admin
COPY admin/package.json admin/package-lock.json ./
RUN npm ci --no-audit --no-fund
COPY admin/ ./
RUN mkdir -p /src/backend/public && npm run build

# --- Базовый слой Rails -----------------------------------------------------------------------
FROM docker.io/library/ruby:${RUBY_VERSION}-slim AS base
WORKDIR /rails

RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y curl libjemalloc2 libvips42t64 postgresql-client && \
    ln -s /usr/lib/$(uname -m)-linux-gnu/libjemalloc.so.2 /usr/local/lib/libjemalloc.so && \
    rm -rf /var/lib/apt/lists /var/cache/apt/archives

ENV RAILS_ENV="production" \
    BUNDLE_DEPLOYMENT="1" \
    BUNDLE_PATH="/usr/local/bundle" \
    BUNDLE_WITHOUT="development:test" \
    LD_PRELOAD="/usr/local/lib/libjemalloc.so"

# --- Сборка гемов и ассетов -------------------------------------------------------------------
FROM base AS build

RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y build-essential git libpq-dev libyaml-dev pkg-config && \
    rm -rf /var/lib/apt/lists /var/cache/apt/archives

COPY backend/vendor/* ./vendor/
COPY backend/Gemfile backend/Gemfile.lock ./
RUN bundle install && \
    rm -rf ~/.bundle/ "${BUNDLE_PATH}"/ruby/*/cache "${BUNDLE_PATH}"/ruby/*/bundler/gems/*/.git && \
    bundle exec bootsnap precompile -j 1 --gemfile

COPY backend/ .
COPY --from=admin /src/backend/public/admin ./public/admin
# Оболочка админки живёт вне public/: её отдаёт только AdminSpaController (no-store, CSP, noindex).
COPY --from=admin /src/backend/app/views/admin_spa/shell.html ./app/views/admin_spa/shell.html

RUN bundle exec bootsnap precompile -j 1 app/ lib/ && \
    SECRET_KEY_BASE_DUMMY=1 ./bin/rails assets:precompile && \
    rm -f tmp/local_secret.txt

# --- Итоговый образ: только то, что нужно для работы, от непривилегированного пользователя ----
FROM base

RUN groupadd --system --gid 1000 rails && \
    useradd rails --uid 1000 --gid 1000 --create-home --shell /bin/bash
USER 1000:1000

COPY --chown=rails:rails --from=build "${BUNDLE_PATH}" "${BUNDLE_PATH}"
COPY --chown=rails:rails --from=build /rails /rails

# Thruster отвечает 413 на тело больше 12 МБ ещё до Rails (фото до 10 МБ + multipart).
# Puma слушает только loopback: снаружи контейнера доступен лишь Thruster на 80-м порту.
# Задачи (уведомления о заявках, удаление файлов, ежедневная уборка) выполняет Solid Queue внутри Puma.
ENV MAX_REQUEST_BODY=12582912 \
    BINDING=127.0.0.1 \
    SOLID_QUEUE_IN_PUMA=true

ENTRYPOINT ["/rails/bin/docker-entrypoint"]
EXPOSE 80
CMD ["./bin/thrust", "./bin/rails", "server"]
