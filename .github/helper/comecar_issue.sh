#!/usr/bin/env bash
# Começa uma issue: cria a branch dela A PARTIR DA develop ATUAL, vincula à issue e entra nela.
#
#   .github/helper/comecar_issue.sh <nº da issue>
#
# Precisa do `gh` autenticado (gh auth login) e ser rodado dentro do clone do projeto.
# A branch nasce de origin/develop no momento em que você começa, então não nasce desatualizada.
# O nome segue o padrão tipo/número-resumo (ex.: style/1002-1-login-tela-de-login), que é o que
# o Kanban usa para achar a issue. Se a branch da issue já existir, o script só entra nela.
set -euo pipefail

REPO="${KANBAN_REPO:-IN-Junior-UFF/rocket-in}"
n="${1:-}"
if [[ ! "$n" =~ ^[0-9]+$ ]]; then
  sed -n '2,9p' "$0"
  exit 2
fi

title=$(gh issue view "$n" -R "$REPO" --json title -q .title)

# "STYLE:1002-1/Tela de login" -> style/1002-1-tela-de-login
name=$(python3 -I - "$title" <<'PY'
import re, sys, unicodedata
title = sys.argv[1]
m = re.match(r"^(STYLE|FEAT):(\d+(?:-\d+)?)/(.+)$", title)
if not m:
    sys.exit("A issue \"%s\" não tem título no padrão TIPO:NÚMERO/descrição (ou é um EPICO, que não tem branch)." % title)
kind, num, rest = m.groups()
t = unicodedata.normalize("NFKD", rest).encode("ascii", "ignore").decode().lower()
t = re.sub(r"[^a-z0-9]+", "-", t).strip("-")
if len(t) > 42:
    t = t[:42].rsplit("-", 1)[0]
print("%s/%s-%s" % (kind.lower(), num, t))
PY
)

if [[ -n "$(git status --porcelain --untracked-files=no)" ]]; then
  echo "Você tem alterações não commitadas. Faça commit ou 'git stash' antes de trocar de branch." >&2
  exit 1
fi

git fetch -q origin
if git ls-remote --exit-code --heads origin "$name" >/dev/null 2>&1; then
  echo "A branch $name já existe: entrando nela."
  git checkout -q -B "$name" "origin/$name"
  echo "Dica: se a main andou, rode 'git merge origin/develop' antes de continuar."
else
  gh issue develop "$n" -R "$REPO" --name "$name" --base develop --checkout
fi

echo
echo "Pronto. Você está em: $(git branch --show-current)"
echo "Trabalhe, faça commits e 'git push'. Ao abrir o Pull Request, escreva 'Closes #$n' na descrição."
