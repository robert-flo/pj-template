#!/usr/bin/env bash
# Prueba de --dry-run / -n en clone-repos.sh, ./pj clonar, ./pj listo (--dry-run, --no-clonar,
# PJ_SIN_CLONAR=1) y detección automática de worktree (.git como archivo), con gh falso en PATH.
set -euo pipefail
T="$(cd "$(dirname "$0")/.." && pwd)"
PY="${PY:-$(bash "$T/scripts/py.sh")}"
fallas=0; ok(){ echo "ok   $*"; }; mal(){ echo "FALLA $*"; fallas=$((fallas+1)); }
trap 'echo "FALLA prueba-clonar-dry-run: se cortó en la línea $LINENO"' ERR
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
PYTHONUSERBASE="$("$PY" -m site --user-base || true)"; export PYTHONUSERBASE
export HOME="$tmp/home" PJ_TEMPLATE_DIR="$T" PJ_SIN_GH=1 PY
export RAVN_HOME_REPOS_ROOT="$tmp/central"
export GIT_CONFIG_GLOBAL="$tmp/gitconfig" GIT_AUTHOR_NAME=prueba GIT_AUTHOR_EMAIL=p@x GIT_COMMITTER_NAME=prueba GIT_COMMITTER_EMAIL=p@x
mkdir -p "$HOME" "$tmp/bin" "$tmp/central"
git config --file "$GIT_CONFIG_GLOBAL" init.defaultBranch master

cat > "$tmp/bin/gh" <<'GH'
#!/usr/bin/env bash
echo "FALLA: se invocó gh $*" >&2
exit 99
GH
chmod +x "$tmp/bin/gh"
export PATH="$tmp/bin:$PATH"

git init -q --bare "$tmp/hijo.git"
h="$tmp/hijo"; git clone -q "$tmp/hijo.git" "$h" 2>/dev/null
cd "$h"
mkdir -p .github/workflows
cp "$T/plantillas/hijo/pj" pj
cp "$T/plantillas/hijo/Makefile" Makefile
cp "$T/plantillas/hijo/pj-template.yml" .github/workflows/
cp "$T/plantillas/hijo/gitignore" .gitignore
cat > proyecto.yml <<'YML'
proyecto: "demo"
area: "hijo de prueba de dry-run"
rama_base: "master"
template_ref: "0000000000000000000000000000000000000000"
repos:
  - repo: robert-flo/repo-uno
    rama: main
  - repo: robert-flo/repo-dos
    rama: master
repos_externos:
  - repo: omacom/omarchy-pkgs
    rama: master
specs: []
notas: |
  Hijo de prueba.
YML
printf '# demo\n\nHijo de prueba.\n' > README.md
printf '# AGENTS.md — demo\n' > AGENTS.md
PJ_RAIZ="$h" "$PY" "$T/scripts/generar.py" >/dev/null
git add -A && git commit -qm inicial && git push -q origin HEAD:master 2>/dev/null

esperar_dry_run(){
  local desc="$1" out="$2"
  if grep -qF "[dry-run] clonaría robert-flo/repo-uno en $tmp/central/.bare/repo-uno.git y $tmp/central/repos/repo-uno (rama main)" "$out" \
     && grep -qF "[dry-run] clonaría robert-flo/repo-dos en $tmp/central/.bare/repo-dos.git y $tmp/central/repos/repo-dos (rama master)" "$out" \
     && ! grep -qi 'clon viejo' "$out"; then
    ok "$desc"
  else
    mal "$desc"
    cat "$out"
  fi
}

# 0) .gitignore generado en el hijo incluye /.bares/ y /repos/
if grep -qxF '/.bares/' "$h/.gitignore" && grep -qxF '/repos/' "$h/.gitignore"; then
  ok ".gitignore generado del hijo incluye /.bares/ y /repos/"
else
  mal ".gitignore generado del hijo no incluye /.bares/ y /repos/"
  cat "$h/.gitignore"
fi

# 1) clone-repos.sh --dry-run, -n, PJ_CLONAR_DRY_RUN=1
PJ_RAIZ="$h" bash "$T/clone-repos.sh" --dry-run >"$tmp/o1" 2>&1
esperar_dry_run "clone-repos.sh --dry-run simula sin llamar a gh" "$tmp/o1"

PJ_RAIZ="$h" bash "$T/clone-repos.sh" -n >"$tmp/o2" 2>&1
esperar_dry_run "clone-repos.sh -n simula sin llamar a gh" "$tmp/o2"

PJ_RAIZ="$h" PJ_CLONAR_DRY_RUN=1 bash "$T/clone-repos.sh" >"$tmp/o3" 2>&1
esperar_dry_run "PJ_CLONAR_DRY_RUN=1 clone-repos.sh simula sin llamar a gh" "$tmp/o3"

# 2) ./pj clonar --dry-run y -n
./pj clonar --dry-run >"$tmp/o4" 2>&1
esperar_dry_run "./pj clonar --dry-run simula sin llamar a gh" "$tmp/o4"

./pj clonar -n >"$tmp/o5" 2>&1
esperar_dry_run "./pj clonar -n simula sin llamar a gh" "$tmp/o5"

# 3) ./pj listo --dry-run
./pj listo --dry-run </dev/null >"$tmp/o6" 2>&1
esperar_dry_run "./pj listo --dry-run simula clonar sin llamar a gh" "$tmp/o6"
grep -q "check: todo bien" "$tmp/o6" && ok "./pj listo --dry-run corre check hasta todo bien" || { mal "./pj listo --dry-run: check"; cat "$tmp/o6"; }

# 4) ./pj listo --no-clonar y PJ_SIN_CLONAR=1
./pj listo --no-clonar </dev/null >"$tmp/o7" 2>&1
if ! grep -q '\[dry-run\]' "$tmp/o7" && ! grep -q 'Repos del proyecto' "$tmp/o7" && grep -q 'salto clonar' "$tmp/o7" && grep -q 'check: todo bien' "$tmp/o7"; then
  ok "./pj listo --no-clonar salta clonar"
else
  mal "./pj listo --no-clonar"
  cat "$tmp/o7"
fi

PJ_SIN_CLONAR=1 ./pj listo </dev/null >"$tmp/o8" 2>&1
if ! grep -q '\[dry-run\]' "$tmp/o8" && ! grep -q 'Repos del proyecto' "$tmp/o8" && grep -q 'salto clonar' "$tmp/o8" && grep -q 'check: todo bien' "$tmp/o8"; then
  ok "PJ_SIN_CLONAR=1 ./pj listo salta clonar"
else
  mal "PJ_SIN_CLONAR=1 ./pj listo"
  cat "$tmp/o8"
fi

# 5) Worktree (.git como archivo): ./pj listo sin flags detecta worktree y corre clonar en --dry-run
git -C "$h" worktree add -q "$tmp/wt" -b wt-test
[ -f "$tmp/wt/.git" ] || { mal "no se creó .git como archivo en el worktree"; exit 1; }
( cd "$tmp/wt" && ./pj listo </dev/null ) >"$tmp/o9" 2>&1
if grep -q "worktree detectado" "$tmp/o9" && grep -q "check: todo bien" "$tmp/o9"; then
  esperar_dry_run "worktree (.git archivo): ./pj listo detecta worktree y corre clonar en --dry-run" "$tmp/o9"
else
  mal "worktree (.git archivo): ./pj listo no avisó o falló check"
  cat "$tmp/o9"
fi

# 6) Stub de ravn-git-bare-clone con PJ_CLONAR_CMD: verifica BARE_HOME, WORKTREES_HOME y los encabezados por repo y rama
cat > "$tmp/bin/stub-bare" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
echo "CALL BARE_HOME=$BARE_HOME WORKTREES_HOME=$WORKTREES_HOME ARGS=$*" >> "$STUB_LOG"
repo="${2##*/}"
mkdir -p "$BARE_HOME/$repo.git" "$WORKTREES_HOME/$repo"
STUB
chmod +x "$tmp/bin/stub-bare"
export STUB_LOG="$tmp/stub.log"
: > "$STUB_LOG"
PJ_RAIZ="$h" PJ_CLONAR_CMD="$tmp/bin/stub-bare" bash "$T/clone-repos.sh" >"$tmp/o10" 2>&1
if grep -qxF "CALL BARE_HOME=$tmp/central/.bare WORKTREES_HOME=$tmp/central/repos ARGS=clone robert-flo/repo-uno" "$STUB_LOG" \
   && grep -qxF "CALL BARE_HOME=$tmp/central/.bare WORKTREES_HOME=$tmp/central/repos ARGS=clone robert-flo/repo-dos" "$STUB_LOG" \
   && grep -qxF -- "--- [repo-uno] (robert-flo/repo-uno -> main) ---" "$tmp/o10" \
   && grep -qxF -- "--- [repo-dos] (robert-flo/repo-dos -> master) ---" "$tmp/o10" \
   && ! grep -qi 'clon viejo' "$tmp/o10" \
   && [ -d "$tmp/central/.bare/repo-uno.git" ] \
   && [ -d "$tmp/central/repos/repo-uno" ]; then
  ok "stub ravn-git-bare-clone usa .bare/ y repos/ centrales y encabeza con repo y rama"
else
  mal "stub ravn-git-bare-clone"
  cat "$STUB_LOG"
  cat "$tmp/o10"
fi

# 7) dry-run cuando ya existe .bare/repo-uno.git
PJ_RAIZ="$h" bash "$T/clone-repos.sh" --dry-run >"$tmp/o11" 2>&1
if grep -qF "[dry-run] verificaría/actualizaría robert-flo/repo-uno en $tmp/central/.bare/repo-uno.git y $tmp/central/repos/repo-uno (rama main)" "$tmp/o11"; then
  ok "--dry-run detecta .bare/repo-uno.git existente"
else
  mal "--dry-run no detectó .bare/repo-uno.git existente"
  cat "$tmp/o11"
fi

# 8) repos_externos: se clonan en la raíz central como los demás y generan reglas duras de solo lectura
PJ_RAIZ="$h" bash "$T/clone-repos.sh" --dry-run >"$tmp/o12" 2>&1
if grep -qF "[dry-run] verificaría/actualizaría omacom/omarchy-pkgs en $tmp/central/.bare/omarchy-pkgs.git y $tmp/central/repos/omarchy-pkgs (rama master)" "$tmp/o12" \
   && grep -qxF "CALL BARE_HOME=$tmp/central/.bare WORKTREES_HOME=$tmp/central/repos ARGS=clone omacom/omarchy-pkgs" "$STUB_LOG"; then
  ok "clone-repos --dry-run incluye los repos_externos"
else
  mal "clone-repos --dry-run no incluye los repos_externos"
  cat "$tmp/o12"
fi
f="$h/.agents/agents/PM-demo.md"
if grep -qF 'Nunca empujar a `omacom/omarchy-pkgs`' "$f" \
   && grep -qF 'Nunca abrir PRs hacia upstream `omacom/omarchy-pkgs`' "$f" \
   && grep -qF 'solo lectura' "$f"; then
  ok "generar mete las reglas duras de solo lectura de los repos externos en las fichas"
else
  mal "generar no metió las reglas duras de los repos externos en las fichas"
  grep -n "omarchy\|upstream\|externo" "$f" || echo "(sin rastros en la ficha)"
fi

# 9) Rutas centrales literales: con la raíz por defecto del ADR 0027 el dry-run imprime
#    /z-home-repos/.bare/<repo>.git y /z-home-repos/repos/<repo> (sin tocar disco).
RAVN_HOME_REPOS_ROOT=/z-home-repos PJ_RAIZ="$h" bash "$T/clone-repos.sh" --dry-run >"$tmp/o13" 2>&1
if grep -qE '^\[dry-run\] (clonaría|verificaría/actualizaría) robert-flo/repo-uno en /z-home-repos/\.bare/repo-uno\.git y /z-home-repos/repos/repo-uno \(rama main\)$' "$tmp/o13" \
   && grep -qE '^\[dry-run\] (clonaría|verificaría/actualizaría) omacom/omarchy-pkgs en /z-home-repos/\.bare/omarchy-pkgs\.git y /z-home-repos/repos/omarchy-pkgs \(rama master\)$' "$tmp/o13"; then
  ok "--dry-run imprime las rutas centrales literales /z-home-repos/.bare/<repo>.git y /z-home-repos/repos/<repo>"
else
  mal "--dry-run no imprime las rutas centrales literales"
  cat "$tmp/o13"
fi

# 10) Fallback sin ravn-wt: gh repo clone deja el clon en la raíz central, nunca en el hijo.
if command -v ravn-wt >/dev/null 2>&1 || command -v ravn-git-bare-clone >/dev/null 2>&1; then
  echo "aviso fallback gh: ravn-wt instalado en esta máquina, salto la prueba"
else
  mkdir -p "$tmp/bin-gh"
  cat > "$tmp/bin-gh/gh" <<'GH'
#!/usr/bin/env bash
[ "$1 $2" = "repo clone" ] || { echo "FALLA: gh $*" >&2; exit 99; }
git clone -q "$GH_REMOTOS/${3##*/}.git" "$4"
GH
  chmod +x "$tmp/bin-gh/gh"
  for r in repo-uno repo-dos omarchy-pkgs; do
    git init -q --bare "$tmp/remotos/$r.git"; git clone -q "$tmp/remotos/$r.git" "$tmp/sem-$r" 2>/dev/null
    git -C "$tmp/sem-$r" commit -q --allow-empty -m inicial
    git -C "$tmp/sem-$r" push -q origin HEAD:main HEAD:master 2>/dev/null
  done
  rm -rf "$tmp/central"
  PATH="$tmp/bin-gh:$PATH" GH_REMOTOS="$tmp/remotos" PJ_RAIZ="$h" bash "$T/clone-repos.sh" >"$tmp/o14" 2>&1 || true
  if [ -d "$tmp/central/repos/repo-uno/.git" ] && [ "$(git -C "$tmp/central/repos/repo-uno" branch --show-current)" = main ] \
     && [ -d "$tmp/central/repos/repo-dos/.git" ] && [ "$(git -C "$tmp/central/repos/repo-dos" branch --show-current)" = master ] \
     && grep -qxF "OK: $tmp/central/repos/repo-uno en main" "$tmp/o14" \
     && [ -z "$(find "$h" -mindepth 2 -maxdepth 2 -name .git -not -path "$h/.git")" ]; then
    ok "fallback gh repo clone clona en la raíz central y no en el hijo"
  else
    mal "fallback gh repo clone"
    cat "$tmp/o14"
  fi
  PATH="$tmp/bin-gh:$PATH" GH_REMOTOS="$tmp/remotos" PJ_RAIZ="$h" bash "$T/clone-repos.sh" >"$tmp/o15" 2>&1 || true
  grep -qxF "OK: $tmp/central/repos/repo-uno en main" "$tmp/o15" && ! grep -q 'FALLA' "$tmp/o15" \
    && ok "fallback gh: segunda corrida actualiza (ya existe → actualiza)" || { mal "fallback gh: segunda corrida"; cat "$tmp/o15"; }
fi

# 11) Estático: el modelo de clones heredados (dir, clon viejo) no vuelve al schema ni a clone-repos.sh.
if ! grep -qwE 'dir|clon viejo' "$T/clone-repos.sh"; then
  ok "clone-repos.sh no menciona dir ni clones viejos"
else
  mal "clone-repos.sh todavía menciona dir o clones viejos"; grep -nwE 'dir|clon viejo' "$T/clone-repos.sh"
fi
for f in plantillas/hijo/pj scripts/onboard.py; do
  if ! grep -nE '\bdir:|\$\{?dir\b|\[["'"'"']dir["'"'"']\]|["'"'"']dir["'"'"']' "$T/$f"; then
    ok "$f no lee dir de proyecto.yml"
  else
    mal "$f todavía lee dir"
  fi
done
# onboard.py busca el stack en <WORKTREES_HOME o RAVN_HOME_REPOS_ROOT/repos>/<repo> (fallback /z-home-repos, $HOME/z-home-repos).
if "$PY" - "$T" "$tmp" <<'PY'
import os, sys, pathlib, importlib
sys.path.insert(0, sys.argv[1] + "/scripts"); t = sys.argv[2]
r = {"repo": "a/demo", "rama": "main"}
def clon(**env):
    for k in ("RAVN_HOME_REPOS_ROOT", "WORKTREES_HOME"): os.environ.pop(k, None)
    os.environ.update(env); import onboard; return str(importlib.reload(onboard).clon_de(r))
assert clon(RAVN_HOME_REPOS_ROOT="/z-home-repos") == "/z-home-repos/repos/demo", clon(RAVN_HOME_REPOS_ROOT="/z-home-repos")
assert clon(RAVN_HOME_REPOS_ROOT=t + "/c") == t + "/c/repos/demo"
assert clon(RAVN_HOME_REPOS_ROOT=t + "/c", WORKTREES_HOME=t + "/w") == t + "/w/demo"
esperado = "/z-home-repos/repos/demo" if os.path.isdir("/z-home-repos") else os.path.expanduser("~/z-home-repos/repos/demo")
assert clon() == esperado, (clon(), esperado)
PY
then ok "onboard.py busca el clon en la raíz central (/z-home-repos/repos/<repo>, RAVN_HOME_REPOS_ROOT, WORKTREES_HOME)"
else mal "onboard.py no busca el clon en la raíz central"; fi
# 12) Layout real de ravn-wt (hallazgo del review de #117): el contenedor <repo>/ tiene un
#     archivo .git que apunta al bare y el código vive en <repo>/<rama>/. Si clon_de() se
#     queda en el contenedor, archivos_de() lista main/rv/… y stack() devuelve ([], []).
#     Verificado en vivo con pj-template (main), rf-dotfiles (master) y ravn-trio (main).
bare_wt="$tmp/central/.bare/con-wt.git"
git init -q --bare "$bare_wt"
sem_wt="$tmp/sem-con-wt"; git clone -q "$bare_wt" "$sem_wt" 2>/dev/null
printf 'check:\n\ttrue\n' > "$sem_wt/Makefile"
printf '#!/bin/sh\n' > "$sem_wt/x.sh"
printf '{}\n' > "$sem_wt/package.json"
git -C "$sem_wt" add -A && git -C "$sem_wt" commit -qm stack && git -C "$sem_wt" push -q origin HEAD:master
mkdir -p "$tmp/central/repos/con-wt"
git --git-dir="$bare_wt" worktree add -q "$tmp/central/repos/con-wt/master" master
printf 'gitdir: %s\n' "$bare_wt" > "$tmp/central/repos/con-wt/.git"
# El layout es el real: .git archivo en el contenedor, archivos de stack en <repo>/<rama>/.
[ -f "$tmp/central/repos/con-wt/.git" ] && [ ! -d "$tmp/central/repos/con-wt/.git" ] \
  && [ -f "$tmp/central/repos/con-wt/master/Makefile" ] && [ ! -e "$tmp/central/repos/con-wt/Makefile" ] \
  || { mal "no armé el layout ravn-wt (.git archivo en el contenedor, stack en <rama>/)"; ls -la "$tmp/central/repos/con-wt" "$tmp/central/repos/con-wt/master" 2>/dev/null; }
# Clon plano (fallback gh repo clone): se mantiene el caso <repo>/ con .git directorio y el código ahí.
git clone -q "$bare_wt" "$tmp/central/repos/plano" 2>/dev/null
if "$PY" - "$T" "$tmp/central" <<'PY'
import inspect, os, sys, importlib
sys.path.insert(0, sys.argv[1] + "/scripts")
os.environ["RAVN_HOME_REPOS_ROOT"] = sys.argv[2]
os.environ.pop("WORKTREES_HOME", None)
import onboard; importlib.reload(onboard)
# Control positivo: stack() encuentra Makefile, package.json y el script en <repo>/<rama>/.
r = {"repo": "robert-flo/con-wt", "rama": "master"}
d = onboard.clon_de(r)
assert str(d) == sys.argv[2] + "/repos/con-wt/master", d
nombres, mk = onboard.archivos_de(r)
assert "Makefile" in nombres and "x.sh" in nombres and "package.json" in nombres, nombres
assert "check:" in mk, mk
probar, exige = onboard.stack(nombres, mk, "`con-wt`")
assert any("make check" in p for p in probar), probar
assert any("npm test" in p for p in probar), probar
assert any("shellcheck" in e for e in exige), exige
assert "master" not in nombres and "rv" not in nombres, nombres
# Clon plano: sigue leyendo <WORKTREES_HOME>/<repo>/.
plano = {"repo": "robert-flo/plano", "rama": "master"}
d2 = onboard.clon_de(plano)
assert str(d2) == sys.argv[2] + "/repos/plano", d2
n2, mk2 = onboard.archivos_de(plano)
assert "Makefile" in n2 and "check:" in mk2, (n2, mk2)
# Aserción estática: no volver a leer solo el contenedor (el run real del RV dio stack() == ([], [])).
src = inspect.getsource(onboard.clon_de) + inspect.getsource(onboard.archivos_de)
assert "rama" in src and ("contenedor / rama" in src or "/ rama" in src or 'r.get("rama")' in src), src
PY
then ok "onboard.py lee el stack del worktree <repo>/<rama> (layout ravn-wt) y del clon plano"
else mal "onboard.py no lee el stack del worktree <repo>/<rama>"; fi
if "$PY" - "$T/schema/proyecto.schema.json" <<'PY'
import json, sys, jsonschema
s = json.load(open(sys.argv[1]))
r = s["properties"]["repos"]["items"]
assert "dir" not in r["properties"] and "dir" not in r["required"], "repos todavía conoce dir"
assert "Home Repo" not in s["properties"]["repos_externos"].get("description", ""), "repos_externos describe el modelo viejo"
base = {"proyecto": "x", "area": "abc", "rama_base": "main", "specs": [], "notas": ""}
item = {"repo": "a/b", "rama": "main"}
jsonschema.validate({**base, "repos": [item], "repos_externos": [item]}, s)
for k in ("repos", "repos_externos"):
    d = {**base, "repos": []}; d[k] = [{**item, "dir": "b"}]
    try: jsonschema.validate(d, s)
    except jsonschema.ValidationError: continue
    raise AssertionError(f"{k} acepta dir")
PY
then ok "schema: repos y repos_externos validan sin dir y rechazan dir"
else mal "schema: repos/repos_externos y dir"; fi
# ./pj onboard reescribe el bloque repos: con onboarding.reemplazar_repos; lo que escribe tiene que validar.
if "$PY" - "$T" <<'PY'
import sys, yaml, json, jsonschema
sys.path.insert(0, sys.argv[1] + "/scripts"); import onboarding as ob
txt = ob.reemplazar_repos("proyecto: x\narea: abc\nrama_base: main\nrepos: []\nspecs: []\nnotas: ''\n",
                          [{"dir": "b", "repo": "a/b", "rama": "main", "nota": "n"}])
jsonschema.validate(yaml.safe_load(txt), json.load(open(sys.argv[1] + "/schema/proyecto.schema.json")))
PY
then ok "onboarding.reemplazar_repos escribe repos: que valida contra el schema (sin dir)"
else mal "onboarding.reemplazar_repos escribe repos: inválido"; fi

[ "$fallas" -eq 0 ] || exit 1
