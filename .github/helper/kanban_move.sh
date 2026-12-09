#!/usr/bin/env bash
# Move cartões do quadro Kanban do Rocket-IN. Usado por .github/workflows/kanban-automacao.yml
# e também à mão (precisa do `gh` autenticado com os escopos `repo` e `project`).
#
#   kanban_move.sh move <nº da issue> "<coluna>" [se-backlog|nao-regredir]
#   kanban_move.sh from-branch <nome da branch>      imprime o nº da issue dessa branch
#
# Colunas: Backlog | Em andamento | Em revisão | Concluído
#   se-backlog   só move se o cartão ainda está em Backlog ou Sprint Planning
#   nao-regredir não move se o cartão já está em Concluído
#
# Variáveis (com padrão): KANBAN_ORG, KANBAN_REPO, KANBAN_PROJECT.
set -euo pipefail

ORG="${KANBAN_ORG:-IN-Junior-UFF}"
REPO="${KANBAN_REPO:-IN-Junior-UFF/rocket-in}"
PROJECT="${KANBAN_PROJECT:-16}"

# A branch `style/1002-1-login-...` pertence à issue de título `STYLE:1002-1/...`.
from_branch() {
  local branch="$1"
  if [[ ! "$branch" =~ ^(style|feat|epico)/([0-9]+(-[0-9]+)?)- ]]; then
    return 0
  fi
  local kind num prefix
  kind=$(printf '%s' "${BASH_REMATCH[1]}" | tr '[:lower:]' '[:upper:]')
  num="${BASH_REMATCH[2]}"
  prefix="${kind}:${num}/"
  gh issue list -R "$REPO" --state all --limit 100 --search "\"${prefix}\" in:title" \
    --json number,title \
    -q "[.[] | select(.title | startswith(\"${prefix}\"))][0].number // empty"
}

move() {
  local issue="$1" target="$2" mode="${3:-}"
  local owner="${REPO%%/*}" name="${REPO##*/}"

  local project
  project=$(gh api graphql -F num="$PROJECT" -f org="$ORG" -f query='
    query($org: String!, $num: Int!) {
      organization(login: $org) { projectV2(number: $num) {
        id
        field(name: "Status") { ... on ProjectV2SingleSelectField { id options { id name } } }
      } }
    }' -q '.data.organization.projectV2')
  local project_id field_id option_id
  project_id=$(jq -r '.id' <<<"$project")
  field_id=$(jq -r '.field.id' <<<"$project")
  option_id=$(jq -r --arg t "$target" '.field.options[] | select(.name == $t) | .id' <<<"$project")
  if [[ -z "$option_id" ]]; then
    echo "Coluna \"$target\" não existe no quadro. Colunas: $(jq -r '[.field.options[].name] | join(", ")' <<<"$project")" >&2
    return 1
  fi

  local info
  info=$(gh api graphql -F num="$issue" -f owner="$owner" -f name="$name" -f query='
    query($owner: String!, $name: String!, $num: Int!) {
      repository(owner: $owner, name: $name) { issue(number: $num) {
        id
        projectItems(first: 20) { nodes {
          id
          project { id }
          fieldValueByName(name: "Status") { ... on ProjectV2ItemFieldSingleSelectValue { name } }
        } }
      } }
    }' -q '.data.repository.issue')
  if [[ "$info" == "null" || -z "$info" ]]; then
    echo "Issue #$issue não encontrada em $REPO" >&2
    return 1
  fi

  local item_id current
  item_id=$(jq -r --arg p "$project_id" '[.projectItems.nodes[] | select(.project.id == $p)][0].id // empty' <<<"$info")
  current=$(jq -r --arg p "$project_id" '[.projectItems.nodes[] | select(.project.id == $p)][0].fieldValueByName.name // "Backlog"' <<<"$info")

  if [[ -z "$item_id" ]]; then
    # A issue ainda não está no quadro (ex.: issue nova): adiciona.
    item_id=$(gh api graphql -f project="$project_id" -f content="$(jq -r '.id' <<<"$info")" -f query='
      mutation($project: ID!, $content: ID!) {
        addProjectV2ItemById(input: {projectId: $project, contentId: $content}) { item { id } }
      }' -q '.data.addProjectV2ItemById.item.id')
    current="Backlog"
  fi

  if [[ "$current" == "$target" ]]; then
    echo "#$issue já está em \"$target\"."
    return 0
  fi
  if [[ "$mode" == "se-backlog" && "$current" != "Backlog" && "$current" != "Sprint Planning" ]]; then
    echo "#$issue está em \"$current\"; não move (só sai de Backlog ou Sprint Planning)."
    return 0
  fi
  if [[ "$mode" == "nao-regredir" && "$current" == "Concluído" ]]; then
    echo "#$issue já está Concluído; não move."
    return 0
  fi

  gh api graphql -f project="$project_id" -f item="$item_id" -f field="$field_id" -f option="$option_id" -f query='
    mutation($project: ID!, $item: ID!, $field: ID!, $option: String!) {
      updateProjectV2ItemFieldValue(input: {
        projectId: $project, itemId: $item, fieldId: $field, value: {singleSelectOptionId: $option}
      }) { projectV2Item { id } }
    }' >/dev/null
  echo "#$issue: \"$current\" -> \"$target\""
}

case "${1:-}" in
  move) shift; move "$@" ;;
  from-branch) shift; from_branch "$@" ;;
  *) sed -n '2,15p' "$0"; exit 2 ;;
esac
