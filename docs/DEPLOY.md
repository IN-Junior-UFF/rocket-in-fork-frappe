# Deploy do Rocket{IN}

Como o código chega ao ar, como voltar atrás e onde olhar quando algo der errado.

## Como funciona

```text
push na main ──► lint + frontend ──► imagem Docker ──► (aprovação) ──► deploy na VPS
                                     └ GHCR             └ ambiente "production"
```

1. Um push na `main` (o PR `develop` → `main`) roda o lint e os testes do frontend.
2. Se passarem, o job **Imagem Docker (GHCR)** constrói a imagem (`Dockerfile` na raiz: Frappe + Payments + este
   código) e publica em `ghcr.io/in-junior-uff/rocket-in` com duas tags: `sha-<commit>` e `latest`.
3. O job **Deploy (produção)** espera a aprovação de Davi ou Douglas (ambiente `production`). Aprovado, abre uma
   conexão SSH na VPS e roda `scripts/deploy.sh`, que puxa a imagem `sha-<commit>`, sobe os containers e aplica as
   migrações.

O workflow é `.github/workflows/rocketin-ci-cd.yml`. Também dá para disparar à mão: **Actions → Rocket-IN CI/CD →
Run workflow** (só na `main`).

O deploy usa sempre a tag `sha-<commit>`, nunca `latest`: a tag é imutável e é ela que permite o rollback.

## Onde fica na VPS

| O quê | Onde |
|---|---|
| Pasta do projeto | `/home/deploy/projetos/rocket-in/` (compose, scripts e `.env`) |
| Banco | MariaDB do `injunior-infra` (serviço `mariadb`, rede `injunior-network`) |
| Redis (cache e fila) | containers do próprio projeto, só na rede interna |
| Proxy e HTTPS | Caddy do `injunior-infra` → `rocketin-frontend:8080` |

O compose e os scripts vêm da pasta [`deploy/`](../deploy), que o workflow envia a cada deploy. Só o `.env` é manual.

## Configuração inicial (uma vez)

### No GitHub

1. **Settings → Environments → production → Required reviewers**: Davi e Douglas.
2. **Secrets de Actions**: `NEW_VPS_HOST`, `NEW_VPS_PORT`, `NEW_VPS_USER`, `NEW_VPS_KEY`. São os mesmos que os outros
   projetos da IN usam para a VPS da infra e já existem na organização; confirme que o repositório tem acesso a
   eles (*Organization settings → Secrets*).
3. Opcional, em **Variables**: `DEPLOY_HEALTHCHECK_URL` (ex.: `https://learn.injunior.dev/api/method/ping`).

Sem os secrets, o deploy termina com um aviso e **não falha**; a imagem é publicada do mesmo jeito.

### Na VPS

O `injunior-infra` precisa estar com o MariaDB no ar (`docker compose ps mariadb`).

```bash
mkdir -p /home/deploy/projetos/rocket-in && cd /home/deploy/projetos/rocket-in
# copie deploy/.env.example deste repositório para cá como .env
chmod 600 .env
```

Preencha o `.env`:

- `MARIADB_ROOT_PASSWORD`: o mesmo valor do `.env` do `injunior-infra`.
- `ADMIN_PASSWORD`: senha do `Administrator` (`openssl rand -hex 16`). Não use `admin`.

Rode o primeiro deploy pelo GitHub e, depois dele, crie o site:

```bash
cd /home/deploy/projetos/rocket-in && ./scripts/create-site.sh
```

O `create-site.sh` usa o `root` do MariaDB só para o `bench new-site` criar o banco e o usuário do site. O
`--mariadb-user-host-login-scope='%'` é obrigatório: sem ele o Frappe prende o usuário ao IP do container, e o site
quebra quando o container é recriado.

### Apontar o domínio para este stack

O Caddy da infra faz proxy de `learn.injunior.dev` para `cursos-frontend:8080`, o nome do stack antigo
(`injunior-cursos`). Há duas formas de trocar, e **só uma** pode estar ativa:

- **Sem mexer no Caddy:** pare o stack antigo e ponha `FRONTEND_ALIAS=cursos-frontend` no `.env` deste projeto.
- **Mexendo no Caddy:** troque o upstream em `compose/caddy/Caddyfile` do `injunior-infra` para
  `rocketin-frontend:8080` e rode `./scripts/service.sh recreate caddy`.

## Fazer um deploy

Merge do PR `develop` → `main`. Acompanhe em **Actions**; quando o job de deploy pedir, aprove em **Review
deployments**.

## Voltar atrás (rollback)

Pegue a tag do commit que estava bom (`sha-xxxxxxx`, as 7 primeiras letras do commit; a lista está em
*Packages → rocket-in* no GitHub) e, na VPS:

```bash
cd /home/deploy/projetos/rocket-in
./scripts/deploy.sh ghcr.io/in-junior-uff/rocket-in:sha-xxxxxxx
```

Se a imagem não estiver mais na VPS, ela é baixada de novo; para isso o `docker login ghcr.io` precisa estar válido
(o deploy automático usa um token que expira com o job). O caminho mais simples é rodar de novo o workflow de um
commit antigo pelo GitHub.

> **Migrações não voltam.** O rollback troca o código, mas não desfaz migrações de banco já aplicadas. O backup
> diário da infra (e o `bench backup` do hook) é o caminho para voltar o banco.

## Ver o que está acontecendo

```bash
cd /home/deploy/projetos/rocket-in
docker compose ps                                  # estado dos containers
docker compose logs -f --tail=100 rocketin-backend # logs da aplicação (também: rocketin-worker, rocketin-scheduler)
```

Os logs também aparecem no Dozzle (`logs.injunior.dev`). Os comandos `docker compose` precisam do `.env` ao lado,
então rode-os dentro da pasta do projeto.

## Backup

`scripts/backup-hook.sh` é chamado pelo backup diário da infra e grava `<timestamp>.rocketin.*` em
`/var/backups/injunior/`: banco, arquivos públicos (imagens dos cursos), arquivos privados (entregas dos alunos) e
`site_config.json`. Além disso, o banco já entra no dump do MariaDB da infra (`*.mariadb.*`).

## A imagem

- **Versões:** este repositório exige Frappe v17 (`pyproject.toml`), que ainda não tem tags; Frappe e Payments
  seguem a `develop`. Isso significa que dois builds do mesmo commit, em dias diferentes, podem sair diferentes.
  Para fixar, passe `--build-arg FRAPPE_REF=<tag-ou-branch> --build-arg PAYMENTS_REF=<tag-ou-branch>`.
- **Build local** (demora e usa bastante memória; a imagem é grande):

  ```bash
  docker build -t rocket-in:local .
  ```

- O build precisa de uns 4 GB de RAM livres para o Vite. No GitHub o runner tem o suficiente.
