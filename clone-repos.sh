#!/usr/bin/env bash
# clone-repos.sh — clona y alinea los repos hijos listados en proyecto.yml. Seguro e idempotente.
# Nunca destruye cambios locales: si un clon tiene cambios, se queda en su rama y avisa.
# Flags: --dry-run | -n (o PJ_CLONAR_DRY_RUN=1) simula sin ejecutar gh/git sobre los repos.
set -euo pipefail

dry_run="${PJ_CLONAR_DRY_RUN:-0}"
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run|-n) dry_run=1 ;;
    *) echo "clone-repos: opción desconocida: $1" >&2; exit 2 ;;
  esac
  shift
done

PY="${PY:-$(bash "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/scripts/py.sh")}"; export PY
cd "${PJ_RAIZ:-$(dirname "${BASH_SOURCE[0]}")}"

central_root="${RAVN_HOME_REPOS_ROOT:-$([ -d /z-home-repos ] && echo /z-home-repos || echo "${HOME}/z-home-repos")}"
bare_home="${BARE_HOME:-$central_root/.bare}"
wt_home="${WORKTREES_HOME:-$central_root/repos}"
export BARE_HOME="$bare_home"
export WORKTREES_HOME="$wt_home"

mapfile -t REPOS < <("$PY" -c '
import yaml
p = yaml.safe_load(open("proyecto.yml")) or {}
for r in (p.get("repos") or []) + (p.get("repos_externos") or []):
    print(r["repo"], r["rama"], sep="\t")
')

if [ "${#REPOS[@]}" -eq 0 ]; then
  echo "proyecto.yml no lista repos hijos: este proyecto es de un solo repo. Nada que clonar."
  exit 0
fi

for entry in "${REPOS[@]}"; do
  IFS=$'\t' read -r repo rama <<< "$entry"
  repo_name="${repo##*/}"
  clon="$wt_home/$repo_name"
  if [ "$dry_run" = 1 ]; then
    if [ -d "$bare_home/$repo_name.git" ]; then
      echo "[dry-run] verificaría/actualizaría $repo en $bare_home/$repo_name.git y $clon (rama $rama)"
    else
      echo "[dry-run] clonaría $repo en $bare_home/$repo_name.git y $clon (rama $rama)"
    fi
    continue
  fi
  echo ""
  echo "--- [$repo_name] ($repo -> $rama) ---"
  bare_cmd="${PJ_CLONAR_CMD:-}"
  if [ -z "$bare_cmd" ] && command -v ravn-wt >/dev/null 2>&1; then
    bare_cmd="ravn-wt"
  elif [ -z "$bare_cmd" ] && command -v ravn-git-bare-clone >/dev/null 2>&1; then
    bare_cmd="ravn-git-bare-clone"
  fi
  if [ -n "$bare_cmd" ]; then
    "$bare_cmd" clone "$repo"
    echo "OK: $repo en $bare_home/$repo_name.git y $clon"
    continue
  fi
  echo "Aviso: ravn-wt no está instalado; usando fallback con gh repo clone."
  if [ ! -d "$clon/.git" ]; then
    mkdir -p "$wt_home"
    gh repo clone "$repo" "$clon"
  else
    git -C "$clon" fetch --prune origin
  fi
  if ! git -C "$clon" show-ref --verify --quiet "refs/heads/$rama"; then
    if git -C "$clon" show-ref --verify --quiet "refs/remotes/origin/$rama"; then
      git -C "$clon" branch --track "$rama" "origin/$rama"
    else
      echo "Aviso: $repo no tiene la rama $rama."; continue
    fi
  fi
  actual="$(git -C "$clon" branch --show-current || true)"
  if [ "$actual" != "$rama" ]; then
    if git -C "$clon" diff --quiet && git -C "$clon" diff --cached --quiet; then
      git -C "$clon" checkout -q "$rama"
    else
      echo "Aviso: $clon está en '$actual' con cambios locales; no lo muevo."; continue
    fi
  fi
  if git -C "$clon" diff --quiet && git -C "$clon" diff --cached --quiet; then
    git -C "$clon" pull --rebase --autostash -q || echo "Aviso: no pude actualizar $clon."
  fi
  echo "OK: $clon en $(git -C "$clon" branch --show-current)"
done
echo ""
if [ "$dry_run" = 1 ]; then
  echo "==> [dry-run] Repos del proyecto simulados (sin cambios en disco)."
else
  echo "==> Repos del proyecto verificados."
fi
