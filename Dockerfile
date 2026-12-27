# syntax=docker/dockerfile:1
# check=error=true

# Imagem de produção. Construída na máquina de desenvolvimento e enviada pronta
# para o VPS (veja `builder.local` em config/deploy.yml): o servidor de 2 GB não
# tem folga de memória para rodar `bundle install` + `assets:precompile`.
#
# Para rodar local:
#   docker build -t denfis .
#   docker run -d -p 80:80 -e RAILS_MASTER_KEY=<config/master.key> denfis

# Mantenha em sincronia com .ruby-version. O mise atualiza o Ruby da máquina
# sozinho; quando isso acontecer, as duas pontas precisam subir junto, senão a
# imagem passa a ser construída com um Ruby diferente do que você testa local.
ARG RUBY_VERSION=4.0.7
FROM docker.io/library/ruby:$RUBY_VERSION-slim AS base

WORKDIR /rails

# libjemalloc2 é o alocador que segura a fragmentação de memória do Ruby. Em VPS
# pequeno isso é a diferença entre caber e não caber. A libpq não entra: a gem pg
# pré-compilada já traz a dela.
RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y \
      libjemalloc2 && \
    rm -rf /var/lib/apt/lists /var/cache/apt/archives

ENV RAILS_ENV="production" \
    BUNDLE_DEPLOYMENT="1" \
    BUNDLE_PATH="/usr/local/bundle" \
    BUNDLE_WITHOUT="development:test:assets"

# ---------------------------------------------------------------------------
# Estágio de build: descartado no final, não entra na imagem publicada.
# ---------------------------------------------------------------------------
FROM base AS build

# build-essential e ffi-compiler são exigidos pela gem argon2, que compila a
# biblioteca C do Argon2 na instalação. libpq-dev é para a gem pg.
RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y \
      build-essential \
      git \
      libpq-dev \
      pkg-config && \
    rm -rf /var/lib/apt/lists /var/cache/apt/archives

# Aqui o grupo assets (Tailwind, ~107 MB) entra, porque é ele que compila o CSS.
ENV BUNDLE_WITHOUT="development:test"
COPY Gemfile Gemfile.lock ./
RUN bundle install && \
    rm -rf ~/.bundle/ "${BUNDLE_PATH}"/ruby/*/cache "${BUNDLE_PATH}"/ruby/*/bundler/gems/*/.git && \
    bundle exec bootsnap precompile --gemfile

COPY . .

RUN bundle exec bootsnap precompile app/ lib/

# SECRET_KEY_BASE_DUMMY evita exigir a master key só para compilar asset.
# Este passo também roda o tailwindcss:build, gerando app/assets/builds; o
# BUILD_ASSETS carrega o grupo assets (config/application.rb). Com o CSS pronto,
# o bundle clean tira o Tailwind do que vai para a imagem final.
RUN BUILD_ASSETS=1 SECRET_KEY_BASE_DUMMY=1 ./bin/rails assets:precompile && \
    BUNDLE_WITHOUT="development:test:assets" bundle clean --force && rm -rf packaging tmp/local_secret.txt

# ---------------------------------------------------------------------------
# Imagem final
# ---------------------------------------------------------------------------
FROM base

RUN groupadd --system --gid 1000 rails && useradd rails --uid 1000 --gid 1000 --create-home --shell /bin/bash
COPY --from=build "${BUNDLE_PATH}" "${BUNDLE_PATH}"
COPY --chown=1000:1000 --from=build /rails /rails

# Usuário sem privilégio. O `tmp` precisa ser dele: guarda o file_store do cache,
# onde vive o contador de rate_limit do login (config/environments/production.rb).
USER 1000:1000

ENTRYPOINT ["/rails/bin/docker-entrypoint"]

# Thruster cuida de compressão e cache de assets na frente do Puma.
EXPOSE 80
CMD ["./bin/thrust", "./bin/rails", "server"]
