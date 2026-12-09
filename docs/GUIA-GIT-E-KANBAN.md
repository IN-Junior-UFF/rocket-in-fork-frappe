# Guia: da issue ao merge, com o Kanban andando sozinho

Este guia mostra como pegar uma issue, trabalhar na branch dela e entregar, de um jeito que o
**cartão no Kanban se mova sozinho**. Se você seguir os passos 1 a 6, não precisa arrastar cartão.

- Quadro: <https://github.com/orgs/IN-Junior-UFF/projects/16> (aba *Projects* da organização)
- Colunas: **Backlog → Sprint Planning → Em andamento → Em revisão → Concluído**
- Regra de ouro: **uma issue = uma branch = um Pull Request.**

---

## 1. O que move o cartão

| O que você faz | O cartão vai para |
|---|---|
| Dá o **primeiro `git push`** na branch da issue | **Em andamento** (se estava em *Backlog* ou *Sprint Planning*) |
| **Abre o Pull Request** (pronto para revisão) | **Em revisão** |
| Abre o PR como **rascunho** (*Draft*) | continua **Em andamento** |
| Marca o rascunho como **pronto para revisão** | **Em revisão** |
| Volta o PR para rascunho, ou fecha o PR **sem** merge | **Em andamento** |
| O PR tem **merge** na `main` | **Concluído** (e a issue fecha) |
| A issue é **fechada** de qualquer forma | **Concluído** |
| A issue é **reaberta** | **Em andamento** |

> O primeiro push só move cartões que ainda estão em *Backlog* ou *Sprint Planning*. Um cartão que já está
> em *Em revisão* ou *Concluído* não volta para trás por causa de um push.

O que liga tudo isso são **duas coisas que você precisa respeitar**:

1. **O nome da branch** (`style/1002-1-login-...`), que já vem pronto na issue.
2. **`Closes #N` na descrição do PR**, com o número da issue.

---

## 2. Pegando uma issue

1. Abra o quadro e escolha um cartão **seu** (veja o campo *Assignees*), de preferência o de **menor número**
   (o número é a prioridade) e que esteja em *Backlog* ou *Sprint Planning*.
2. Abra a issue. A **branch dela já existe**. Você vê o nome em dois lugares:
   - na lateral direita, em **Development**;
   - no fim da descrição, na parte **Como entregar**.
3. Confira se a issue tem **Depende de: #N**. Se a dependência ainda não foi para *Concluído*, comece por ela
   ou combine com o outro dev.

> **Se você não vê a branch em *Development***, crie pelo terminal (passo 3, opção B).

---

## 3. Baixando a branch da issue

Você **não cria** a branch. Você baixa a que já existe e traz a `main` para dentro dela.

**Opção A, a de sempre:**

```bash
git fetch origin
git checkout style/1002-1-login-tela-de-login-com-a-identidade-in   # copie o nome da issue
git merge origin/main                                               # traz README, manuais e workflows
```

**Opção B, pelo `gh` (já cria e vincula a branch, se ela ainda não existir):**

```bash
gh issue develop 4 --checkout -R IN-Junior-UFF/rocket-in            # 4 = número da issue
git merge origin/main
```

Por que o `git merge origin/main`? Porque a branch foi criada antes de a documentação e o workflow do Kanban
entrarem na `main`. **Sem esse merge, o primeiro push não move o cartão**, porque o workflow não existe na sua
branch. Faça uma vez, no começo.

Confira onde você está: `git branch --show-current` deve mostrar o nome da branch da issue.

---

## 4. Trabalhando

Edite, teste e faça commits no padrão (Conventional Commits), com o escopo da tela:

```bash
git add frontend/src/pages/Login.vue
git commit -m "style(login): aplica a identidade visual na tela de login"
git push
```

Veja os detalhes de estilização em [`MANUAL-FRONTEND.md`](MANUAL-FRONTEND.md). Antes de abrir o PR, rode
`cd frontend && yarn test` (principalmente o teste de cores).

**No primeiro `git push`, o cartão vai para *Em andamento*.** Dá para ver o resultado na aba *Actions* do
repositório (workflow **Kanban**) e no quadro, em até 1 minuto.

---

## 5. Abrindo o Pull Request

```bash
gh pr create --base main --title "style(login): aplica a identidade visual na tela de login" \
  --body "Closes #4

## O que mudou
- ...

## Antes e depois
(prints do desktop e do celular)"
```

Ou pelo site: aba *Pull requests* → *New pull request* → base **`main`**, compare com a sua branch.

Obrigatório na descrição:

- **`Closes #N`** (com o número da issue). Isso faz o GitHub fechar a issue no merge e o Kanban mover o
  cartão. Escreva `Closes #4`, não "resolve a 4" nem "issue 4".
- **Prints de antes e depois**, no desktop e no celular, quando a mudança é visual.
- O checklist do manual (`MANUAL-FRONTEND.md`, seção 12).

Ainda não terminou, mas quer mostrar? Abra como **rascunho** (*Draft*): `gh pr create --draft ...`. O cartão fica em
*Em andamento* até você clicar em **Ready for review**, e aí vai para **Em revisão**.

---

## 6. Revisão e merge

- O **outro dev de frontend** revisa. Responda os comentários com novos commits **na mesma branch** (o
  cartão continua em *Em revisão*) e resolva as conversas (*Resolve conversation*), porque a `main` exige
  todas resolvidas.
- A `main` exige **1 aprovação** de outra pessoa. Você não aprova o próprio PR.
- Com a aprovação, faça o **merge** (squash). Ao mergear, a issue fecha e o cartão vai para **Concluído**.
- Depois do merge, **apague a branch** (o GitHub oferece o botão) e volte para a `main`:
  `git checkout main && git pull`.

> A branch de entrega é a **`main`** (este repositório não usa `develop`).

---

## 7. O que quebra a automação (evite)

| Erro | Efeito | Como evitar |
|---|---|---|
| **Renomear a branch** | O workflow não acha a issue pelo nome | Não renomeie. Se precisar, escreva `Closes #N` no PR |
| Criar a **própria branch** com outro nome | Idem, e a branch não aparece em *Development* | Use a branch que a issue já traz |
| **Esquecer `Closes #N`** no PR | O cartão não vai para *Concluído* no merge e a issue não fecha | Sempre escreva. Se esqueceu, edite a descrição do PR |
| Fazer **vários assuntos** no mesmo PR | Só uma issue é fechada | Um PR por issue |
| Abrir o PR para outra branch que não a `main` | O workflow só enxerga PRs para a `main` | Base sempre `main` |
| **Não fazer** `git merge origin/main` | O primeiro push não move o cartão | Faça no passo 3 |
| Branch de **épico** (`epico/...`) | Épico não tem PR; ele fecha à mão quando todas as subtarefas fecharem | Feche o épico manualmente |

---

## 8. Se o cartão não se moveu

1. Abra o repositório → aba **Actions** → workflow **Kanban** e veja a última execução.
   - Aviso *"Secret KANBAN_TOKEN não configurado"*: avise a liderança (seção 9).
   - Mensagem *"Nenhuma issue associada"*: a branch foi renomeada ou falta `Closes #N`.
2. Confira o nome da branch e o `Closes #N` do PR.
3. Sem tempo para investigar? **Arraste o cartão à mão** no quadro. Vale tanto quanto a automação.

Também dá para mover pelo terminal, com o `gh` autenticado (`gh auth refresh -s project`):

```bash
.github/helper/kanban_move.sh move 4 "Em andamento"
.github/helper/kanban_move.sh move 4 "Em revisão"
```

---

## 9. Para a liderança: ligando a automação (uma vez só)

O workflow `.github/workflows/kanban-automacao.yml` precisa de um **token com acesso aos projetos da
organização**. O token padrão do Actions (`GITHUB_TOKEN`) não tem. Sem o secret, o workflow não falha: só avisa.

1. Crie um token: GitHub → *Settings* da conta → *Developer settings* → *Personal access tokens* →
   **Tokens (classic)** → *Generate new token*, com os escopos **`repo`** e **`project`**. Prefira uma
   conta de serviço, não uma pessoa, e defina uma validade.
2. Guarde como secret do repositório:

   ```bash
   gh secret set KANBAN_TOKEN -R IN-Junior-UFF/rocket-in
   # cole o token quando pedir
   ```

3. Teste: dê um push numa branch de issue que esteja em *Backlog* e confira se o cartão vai para *Em andamento*.

**Sem criar token**, dá para ligar só a parte do **Concluído** com as automações nativas do quadro:
abra o quadro → **⋯** → **Workflows** → ative **Item closed** e **Pull request merged**, ambos com
*Set Status: Concluído*. *Em andamento* e *Em revisão* continuariam à mão.

> Cuidado com o token: ele dá acesso ao repositório e aos projetos. Nunca o coloque em arquivo, issue ou
> mensagem de commit; só em *Secrets*.

---

## Resumo de uma linha

**Pegue a branch da issue → `git merge origin/main` → commite e dê push → abra o PR para a `main` com `Closes #N` → revisão → merge.**
