#!/usr/bin/env python3
"""Prueba de humo del trío: ¿el PM/WK/RV arranca y encuentra sus reglas y skills?

Estático (siempre, también en CI):
- cada ficha de agy (.agents/agents/{PM,WK,RV}-<p>.md) existe, su frontmatter tiene name/tools/skills
  correctos y las secciones obligatorias;
- cada skill del frontmatter existe en .agents/skills/<s>/SKILL.md;
- toda ruta `.agents/...` o `.cursor/...` citada en fichas y adaptadores de Cursor existe;
- las cinco reglas de rol en Cursor (pm/pm-trio/wk/rv/os) son alwaysApply false y no tienen description;
- plantillas/hijo/pj lanza cursor-agent con --yolo, --trust y la mención @.cursor/rules/;
- no se generan subagentes in-chat en .cursor/agents/;
- si hay specs, la ficha del PM marca el primer trabajo.
- las reglas traen los contratos de herdr: RV ad-hoc con pj-trio review (+ fallback efímero), relevo por cuota
  con pj-trio resume, cierre de --oneshot por el PM Orquestador con pj-trio close y el OS sin autocierre.
- cada ficha manda a cargar logs.md, comun.md y su rol; la del PM trae su primer mensaje armado y, con
  onboarding hecho (ADR 0017), las tres fichas llevan la misión y cada rol su bloque (pasos, pruebas, exige).
Con HUMO_AGY=1 y `agy` en el PATH (make humo / ./pj humo): abre PM-<p> con «hola» (`agy --print`, sin
interacción) y exige el primer mensaje: autochequeo, log de §Lo primero, «soy PM-<p>» y, con onboarding,
la misión y el primer paso. Sin agy, lo avisa y sigue.
"""
import os, pathlib, re, shutil, subprocess, sys
import yaml

TPL = pathlib.Path(__file__).resolve().parent.parent
RAIZ = pathlib.Path(os.environ.get("PJ_RAIZ") or TPL).resolve()
sys.path.insert(0, str(TPL / "scripts"))
import proyecto as proyecto_mod  # noqa: E402
import onboarding as ob  # noqa: E402

SECCIONES = {"PM": ["## Cargás", "## Tus datos", "## El proyecto", "## Primeros pasos", "## Primer mensaje", "## Tus skills"],
             "WK": ["## Cargás", "## Tus datos", "## El proyecto", "## Al empezar", "## Tus skills"],
             "RV": ["## Cargás", "## Tus datos", "## El proyecto", "## Lo que exigís en este proyecto", "## Tus skills"],
             "OS": ["## Cargás", "## Tus datos", "## El proyecto", "## Al empezar", "## Tus skills"]}
RUTA = re.compile(r"`(\.(?:agents|cursor)/[^`*<>{} ]+)`")
err = []


def frontmatter(f):
    t = f.read_text()
    if not t.startswith("---\n"):
        err.append(f"{f.relative_to(RAIZ)}: sin frontmatter"); return {}, t
    _, fm, cuerpo = t.split("---", 2)
    return yaml.safe_load(fm) or {}, cuerpo


def rutas(f, cuerpo):
    for r in RUTA.findall(cuerpo):
        if not (RAIZ / r.rstrip("/")).exists():
            err.append(f"{f.relative_to(RAIZ)}: cita `{r}` y no existe")


p = proyecto_mod.cargar(RAIZ, RAIZ != TPL)
o = ob.cargar(RAIZ)
ALMA = {"PM": ["primeros_pasos"], "WK": ["wk.como_probar"], "RV": ["rv.exige"], "OS": ["wk.como_probar"]}
proy, slug = p["proyecto"], p["proyecto"].lower()
for rol, secs in SECCIONES.items():
    f = RAIZ / f".agents/agents/{rol}-{proy}.md"
    if not f.exists():
        err.append(f"falta {f.relative_to(RAIZ)}"); continue
    fm, cuerpo = frontmatter(f)
    if fm.get("name") != f"{rol}-{proy}": err.append(f"{f.name}: name={fm.get('name')!r}")
    if not fm.get("tools"): err.append(f"{f.name}: sin tools")
    if rol == "PM" and fm.get("mainAgent") is not True: err.append(f"{f.name}: el PM no es mainAgent")
    for s in fm.get("skills") or []:
        if not (RAIZ / ".agents" / s / "SKILL.md").exists(): err.append(f"{f.name}: skill {s} sin .agents/{s}/SKILL.md")
    for s in secs:
        if s not in cuerpo: err.append(f"{f.name}: falta la sección «{s}»")
    if ob.hecho(o):
        if o["mision"].strip()[:40] not in cuerpo: err.append(f"{f.name}: no trae la misión del onboarding")
        for k in ALMA[rol]:
            a, _, b = k.partition(".")
            xs = (o[a][b] if b else o[a]) or []
            if xs and xs[0].strip()[1:30] not in cuerpo: err.append(f"{f.name}: no trae {k} del onboarding")
    elif "Onboarding: **sin hacer**" not in cuerpo:
        err.append(f"{f.name}: sin onboarding y no lo dice")
    if rol == "PM" and f"Hola Roberto, soy PM-{proy}" not in cuerpo: err.append(f"{f.name}: sin primer mensaje armado")
    if f"[log: arranque · cargué .agents/agents/{rol}-{proy}.md ✔" not in cuerpo: err.append(f"{f.name}: sin la línea de autochequeo")
    for r in (".agents/reglas/logs.md", ".agents/reglas/comun.md", f".agents/reglas/{rol.lower()}.md"):
        if f"`{r}`" not in cuerpo: err.append(f"{f.name}: no manda a leer {r}")
    rutas(f, cuerpo)
    if rol == "PM" and p["specs"]:
        prim = next(s for s in p["specs"] if s["primero"])
        if "primer trabajo" not in cuerpo or prim["ref"] not in cuerpo:
            err.append(f"{f.name}: no marca el primer trabajo ({prim['ref']})")

def sin_targets_viejos(nombre, texto):
    m = re.search(r"\bmake (?:agy-|cursor-|(?:pm|os)\b)", texto)
    if m:
        err.append(f"{nombre}: referencia obsoleta a «{m.group(0)}»")

pj_hijo = (TPL / "plantillas/hijo/pj").read_text()
for frag in ("--yolo", "--trust", "@.cursor/rules/", "make a-pm", "make c-pm", "make ac-pm", "make cc-pm", "--handoff", ".pj/marker/mode"):
    if frag not in pj_hijo:
        err.append(f"plantillas/hijo/pj: falta {frag}")
sin_targets_viejos("plantillas/hijo/pj", pj_hijo)
for rol in ("pm", "pm-trio", "wk", "rv", "os"):
    mdc = RAIZ / f".cursor/rules/{rol}-{slug}.mdc"
    if not mdc.exists():
        err.append(f"falta {mdc.relative_to(RAIZ)}"); continue
    fm, cuerpo = frontmatter(mdc)
    if fm.get("alwaysApply") is not False: err.append(f"{mdc.name}: alwaysApply no es false")
    if "description" in fm: err.append(f"{mdc.name}: tiene description")
    if rol == "pm":
        for frag in ("make c-pm", "make listo c-pm", "pj-trio", "--kind cursor", "--oneshot", "pj-trio watch"):
            if frag not in cuerpo:
                err.append(f"{mdc.name}: falta despacho en herdr («{frag}»)")
    if rol == "pm-trio":
        for frag in ("kickoff.md", "herdr agent prompt", "herdr agent wait --timeout 600000", "wk.md", "rv.md", "Merge Danger"):
            if frag not in cuerpo:
                err.append(f"{mdc.name}: falta flujo de PM efímero en herdr («{frag}»)")
    sin_targets_viejos(mdc.name, cuerpo)
    rutas(mdc, cuerpo)
agentes_cursor = RAIZ / ".cursor/agents"
if agentes_cursor.exists():
    sobrantes = sorted(p.name for p in agentes_cursor.iterdir() if p.is_file())
    if sobrantes:
        err.append(f".cursor/agents/ no debe tener subagentes in-chat generados: {sobrantes}")
for r in ("logs", "comun", "pm", "wk", "rv", "os"):
    regla = RAIZ / f".agents/reglas/{r}.md"
    if not regla.exists(): err.append(f"falta .agents/reglas/{r}.md")
    else: sin_targets_viejos(f".agents/reglas/{r}.md", regla.read_text())

# Contratos de herdr que llegan al hijo por las reglas (#256): RV ad-hoc con pj-trio review (+ fallback
# efímero), relevo por cuota con pj-trio resume, cierre de --oneshot por el PM Orquestador y OS sin autocierre.
CONTRATOS = {
    "pm": ["pj-trio review <proyecto> <pr> --repo <miembro> [--kind cursor|agy]", "herdr agent wait",
           "--until working", "fuera de `.trio/`",
           "pj-trio resume <proyecto> <ticket> --kind <cursor|agy> --role <rol> --repo <miembro> --ticket-repo <owner/repo>",
           "HANDOFF.md", "pj-trio close", "gh pr view <M> --json state,mergedAt", "needs-roberto"],
    "comun": ["pj-trio review"],
    "os": ["git branch -D", "`idle`", "pj-trio close"],
}
for r, frags in CONTRATOS.items():
    regla = RAIZ / f".agents/reglas/{r}.md"
    if not regla.exists(): continue
    txt = regla.read_text()
    for frag in frags:
        if frag not in txt: err.append(f".agents/reglas/{r}.md: falta «{frag}»")
os_regla = RAIZ / ".agents/reglas/os.md"
if os_regla.exists() and re.search(r"cerr[áa]s tu workspace|herdr workspace close", os_regla.read_text()):
    err.append(".agents/reglas/os.md: el OS no cierra su workspace (lo cierra el PM Orquestador con pj-trio close)")

# Modo handoff del PM Orquestador (#130): §Lo primero lee el marcador de modo, la sección «Modo handoff»
# existe con el merge siempre con APRUEBO y la actualización del clon local tras cada merge, el despacho
# local solo aparece para prohibirlo, y la regla de carriles trae prefijo y rango por origen.
pm_regla = RAIZ / ".agents/reglas/pm.md"
if pm_regla.exists():
    txt = pm_regla.read_text()
    primero = re.search(r"^## Lo primero.*?(?=^## )", txt, re.M | re.S)
    sec = re.search(r"^## Modo handoff.*?(?=^## )", txt, re.M | re.S)
    if not primero or ".pj/marker/mode" not in primero.group(0) or "[log: modo" not in primero.group(0):
        err.append(".agents/reglas/pm.md: §Lo primero no lee .pj/marker/mode ni nombra el modo en el autochequeo")
    if not sec:
        err.append(".agents/reglas/pm.md: falta la sección «## Modo handoff»")
    else:
        s = sec.group(0)
        for frag in ("make ac-pm", "make cc-pm", ".pj/marker/mode",
                     "mergea **siempre**, sin aplicar el Merge Gate",
                     "/z-home-repos/repos/<repo> switch", "git pull --ff-only",
                     "no pisás nada", "lo avisás", "PENDIENTE", "nunca `--admin` ni `push --force`"):
            if frag not in s:
                err.append(f".agents/reglas/pm.md §Modo handoff: falta «{frag}»")
        for line in s.splitlines():
            if re.search(r"pj-trio|herdr|oneshot|dúo", line) and not re.search(r"no (lanzás|usás|cerrás|hay)|nunca", line):
                err.append(f".agents/reglas/pm.md §Modo handoff: la línea manda a usar el despacho local: {line.strip()[:90]}")
        for frag in ("Carril ", "ac-", "cc-", "bt-", "A–L", "M–U", "V–Z", "-carril-<LETRA>-<ROL>-<N>.md",
                     "ac-carril-A-WK-128.md", "cc-carril-M-OS-134.md", "bt-carril-V-RV-100.md",
                     "¿Comenzamos con el carril", "(A-L/M-U/V-Z)"):
            if frag not in s:
                err.append(f".agents/reglas/pm.md §Modo handoff: falta el carril «{frag}»")
    # Verificación de la Respuesta final y corrección (#132): la regla del PM verifica cada ítem de la
    # Respuesta final contra GitHub antes de pasar al RV, clasifica los comentarios del RV y arma el
    # prompt del FIX sobre la misma rama y el mismo PR.
    for frag in ("no pasás al RV si algo no cierra", "- Veredicto:", "El sha del último commit",
                 "CI verde", "Door:", "Blast Radius:", "Propuesta:", "bloqueante", "vale corregir",
                 "ignorar", "fix de PR bloqueado", "la misma rama y el mismo PR"):
        if frag not in txt:
            err.append(f".agents/reglas/pm.md: falta «{frag}» de la verificación o la corrección")
    ficha_pm = RAIZ / f".agents/agents/PM-{proy}.md"
    if ficha_pm.exists() and "§Modo handoff" not in ficha_pm.read_text():
        err.append(f"{ficha_pm.name}: no remite a pm.md §Modo handoff")
    pm_mdc = RAIZ / f".cursor/rules/pm-{slug}.mdc"
    if pm_mdc.exists() and "§Modo handoff" not in pm_mdc.read_text():
        err.append(f"{pm_mdc.name}: no remite a pm.md §Modo handoff")

# Templates de handoff (#131): llegan al hijo con las reglas, empiezan con {{CARRIL}}, comparten la
# forma de la Respuesta final y el hueco del RV queda reservado (sin variantes ni template extra).
handoff_dir = RAIZ / ".agents/reglas/handoff"
if handoff_dir.exists():
    for nombre, frags in (
        ("prompt-wk-cloud.md", ("todos sus sub-issues", "rama del spec", "Closes de cada sub-issue")),
        ("prompt-os-cloud.md", ("issue/{{N}}-{{SLUG}}", "Es un cambio quirúrgico", "Closes #{{N}}")),
    ):
        f = handoff_dir / nombre
        if not f.exists():
            err.append(f"falta .agents/reglas/handoff/{nombre}")
            continue
        t2 = f.read_text()
        if not t2.startswith("{{CARRIL}}"):
            err.append(f".agents/reglas/handoff/{nombre}: no empieza con la primera línea {{CARRIL}}")
        # #174: la primera línea lleva también el rol: {{CARRIL}} — Prompt para <ROL>.
        primera = t2.splitlines()[0] if t2.splitlines() else ""
        if not re.match(r"^\{\{CARRIL\}\} — Prompt para (WK|OS|RV|FIX)\b", primera):
            err.append(f".agents/reglas/handoff/{nombre}: la primera línea no lleva el rol «{{{{CARRIL}}}} — Prompt para <ROL>»")
        for frag in ("Veredicto: ", "PR: <link>", "RESULTADO", "HALLAZGOS", "Hallazgo: ", "Pendiente: ",
                     "Propuesta: ", "25asab015@ujmd.edu.sv", "sin firma ni pie de agente",
                     "https://raw.githubusercontent.com/robert-flo/assets/main") + frags:
            if frag not in t2:
                err.append(f".agents/reglas/handoff/{nombre}: falta «{frag}»")
        if re.search(r"Grok ?Bot|fleet", t2):
            err.append(f".agents/reglas/handoff/{nombre}: referencia al bot de Grok o a la flota de bots")
    extra = [x.name for x in handoff_dir.iterdir() if x.is_file() and x.name not in ("prompt-wk-cloud.md", "prompt-os-cloud.md")]
    if extra:
        err.append(f".agents/reglas/handoff: archivos fuera de la lista (sin variantes, sin el template del RV): {extra}")

for e in err: print("FALLA humo:", e)
if err: sys.exit(1)
print(f"ok   humo estático: PM/WK/RV/OS-{proy} encuentran reglas, skills y adaptadores de Cursor")

if os.environ.get("HUMO_AGY") == "1":
    agy = shutil.which("agy")
    if not agy:
        print("aviso humo: agy no está en el PATH; solo corrió la parte estática"); sys.exit(0)
    pedido = os.environ.get("HUMO_PEDIDO", "hola")
    try:
        r = subprocess.run([agy, "--agent", f"PM-{proy}", "--print", pedido, "--print-timeout", "300s"],
                           cwd=RAIZ, capture_output=True, text=True, timeout=360)
        out = (r.stdout + r.stderr).strip()
    except subprocess.TimeoutExpired:
        out, r = "(timeout)", None
    print("agy dijo:\n" + out[-2500:])
    espera = ["[log: arranque · cargué", "pm.md §Lo primero", f"soy PM-{proy}"]
    if ob.hecho(o):
        espera += [o["mision"].strip()[:40], o["primeros_pasos"][0].strip()[1:30]]
    else:
        espera += ["./pj onboard"]
    faltan = [e for e in espera if e.lower() not in out.lower()]
    if r is None or r.returncode != 0 or faltan:
        print(f"FALLA humo agy: el primer mensaje de PM-{proy} no trae {faltan} (¿./pj listo? ¿agy logueado?)")
        sys.exit(1)
    print(f"ok   humo agy: PM-{proy} abrió con autochequeo, §Lo primero y su primer mensaje")
