#!/usr/bin/env bash
# Prueba de scripts/extras.py: literales, globs y rechazos. La corre check.sh en pj-template (y CI).
# Imprime ok/FALLA; sale con 1 si algo falla.
set -euo pipefail
T="$(cd "$(dirname "$0")/.." && pwd)"
PY="${PY:-$(bash "$T/scripts/py.sh")}"
fallas=0; ok(){ echo "ok   $*"; }; mal(){ echo "FALLA $*"; fallas=$((fallas+1)); }
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
cd "$tmp"; git init -q
mkdir -p docs/adr
for f in GLOSSARY.md CLAUDE.md demo.code-workspace docs/adr/0001-a.md docs/agents.md pj Makefile proyecto.yml; do
  printf 'x\n' > "$f"
done
git add -A; git add -f demo.code-workspace   # el gitignore global suele ignorar *.code-workspace
escribe(){ printf 'extras:\n' > proyecto.yml; local e; for e in "$@"; do printf '  - "%s"\n' "$e" >> proyecto.yml; done; }
corre(){ "$PY" "$T/scripts/extras.py" proyecto.yml "$@"; }

if [ "$(escribe GLOSSARY.md CLAUDE.md; corre)" = $'GLOSSARY.md\nCLAUDE.md' ]; then
  ok "extras literales"; else mal "extras literales"; fi
if [ "$(escribe 'docs/**' '*.code-workspace'; corre)" = $'docs/adr/0001-a.md\ndocs/agents.md\ndemo.code-workspace' ]; then
  ok "extras con globs"; else mal "extras con globs"; fi
if [ "$(escribe 'docs/*' GLOSSARY.md 'docs/**'; corre)" = $'docs/adr/0001-a.md\ndocs/agents.md\nGLOSSARY.md' ]; then
  ok "sin duplicados entre glob y literal"; else mal "sin duplicados entre glob y literal"; fi
if [ "$(escribe; corre --con-zonas)" = $'CLAUDE.md\ndemo.code-workspace\ndocs/adr/0001-a.md\ndocs/agents.md' ]; then
  ok "zonas del hijo por defecto (match-opcionales)"; else mal "zonas del hijo por defecto (match-opcionales)"; fi
if [ "$(escribe GLOSSARY.md; corre --con-zonas)" = $'GLOSSARY.md\nCLAUDE.md\ndemo.code-workspace\ndocs/adr/0001-a.md\ndocs/agents.md' ]; then
  ok "extras explícitos + zonas sin duplicados"; else mal "extras explícitos + zonas sin duplicados"; fi

rechaza(){ local d="$1"; shift; escribe "$@"
  if corre >/dev/null 2>&1; then mal "aceptó: $d"; else ok "rechaza: $d"; fi; }
rechaza "glob sin coincidencias" 'nope/**'
rechaza "glob que pisa un archivo de pj-template" '*'
rechaza "literal sin versionar" 'NOEXISTE.md'
rechaza "literal de pj-template" 'pj'
rechaza "ruta con .." '../x'
escribe 'nope/**'
if corre --con-zonas >/dev/null 2>&1; then mal "aceptó: glob explícito sin coincidencias aun con zonas"; else ok "rechaza: glob explícito sin coincidencias aun con zonas"; fi

echo "prueba-extras: $fallas fallas"
[ "$fallas" -eq 0 ]
