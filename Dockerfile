# syntax=docker/dockerfile:1
# Imagem do Rocket{IN}: Frappe + Payments + o código deste repositório (app `lms`).
# Padrão do frappe_docker (images/layered/Containerfile): build com frappe/build, runtime com frappe/base.
#
# Este repositório exige Frappe v17 (pyproject.toml), que ainda não tem tags: Frappe e Payments
# seguem a `develop`. Para fixar uma versão, passe --build-arg FRAPPE_REF=... PAYMENTS_REF=...
# (branch ou tag). O código do LMS vem do contexto de build, não do GitHub.

ARG FRAPPE_IMAGE_TAG=develop

FROM frappe/build:${FRAPPE_IMAGE_TAG} AS builder

ARG FRAPPE_REF=develop
ARG PAYMENTS_REF=develop

# O build do Vite estoura o limite padrão de memória do Node.
ENV NODE_OPTIONS=--max-old-space-size=4096

USER frappe
WORKDIR /home/frappe

RUN bench init \
      --frappe-branch="${FRAPPE_REF}" \
      --frappe-path=https://github.com/frappe/frappe \
      --no-procfile \
      --no-backups \
      --skip-redis-config-generation \
      --skip-assets \
      frappe-bench

WORKDIR /home/frappe/frappe-bench

RUN bench get-app --skip-assets --branch "${PAYMENTS_REF}" https://github.com/frappe/payments

# bench get-app só aceita repositório git: o código do contexto vira um repositório temporário.
COPY --chown=frappe:frappe . /tmp/lms
RUN cd /tmp/lms \
 && git init -q \
 && git add -A \
 && git -c user.name=build -c user.email=build@localhost commit -qm build \
 && cd /home/frappe/frappe-bench \
 && bench get-app --skip-assets /tmp/lms \
 && rm -rf /tmp/lms

RUN bench build --production \
 && echo "{}" > sites/common_site_config.json \
 && find apps -mindepth 2 -maxdepth 2 -name .git -exec rm -rf {} + \
 && rm -rf apps/*/frontend/node_modules \
 && chmod -R g=u /home/frappe/frappe-bench


FROM frappe/base:${FRAPPE_IMAGE_TAG} AS runtime

LABEL org.opencontainers.image.source="https://github.com/IN-Junior-UFF/rocket-in"
LABEL org.opencontainers.image.description="Rocket{IN}: Frappe Learning da IN Junior"

USER frappe
COPY --from=builder --chown=frappe:0 /home/frappe/frappe-bench /home/frappe/frappe-bench
WORKDIR /home/frappe/frappe-bench

# Assets ficam na camada da imagem; o entrypoint cria o link dentro do volume de sites.
RUN chmod g=u /home/frappe/frappe-bench \
 && cp -r sites/assets assets \
 && rm -rf sites/assets

VOLUME ["/home/frappe/frappe-bench/sites", "/home/frappe/frappe-bench/logs"]

USER root
COPY --chmod=755 deploy/entrypoint.sh /usr/local/bin/entrypoint.sh
COPY --chmod=755 deploy/start.sh /usr/local/bin/start.sh

USER frappe
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["start.sh"]
