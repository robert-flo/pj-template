# pj-template

La plantilla única de los tríos PM/WK/RV (más el OS, el oneshot quirúrgico) para Cursor y agy. Una sola copia de reglas, skills y plantillas; cada hijo versiona solo `proyecto.yml`, `onboarding.yml`, `AGENTS.md`, `README.md`, `.gitignore`, `./pj`, su `Makefile` de atajos y su workflow, y trae lo demás como dependencia al SHA de `template_ref`.

```bash
make nuevo-hijo P=foo   # crea robert-flo/pj-foo en modo dependencia (necesita PJ_TEMPLATE_TOKEN)
make check              # esquema de proyecto.yml, idempotencia, hijo de prueba y humo estático
make humo               # además arranca PM-<proyecto> con agy sin interacción (si está agy)
make deriva             # % de archivos idénticos de cada hijo frente al template actual
make generar            # fichas de agy y adaptadores de Cursor de este repo
make skills SKILLS=../fo-skills  # sincroniza skills desde un checkout local
make help               # todos los targets, agrupados

# en un hijo
make a-pm               # abre el PM en agy al instante (--solo; a-wk, a-rv, a-os; Cursor CLI: c-pm/wk/rv/os)
make ac-pm              # abre el PM en agy en modo handoff (cloud agents, sin herdr; Cursor CLI: make cc-pm)
make listo ac-pm        # actualiza primero y abre el PM en modo handoff (análogo: make listo cc-pm)
make listo a-pm         # actualiza primero (git pull + ./pj listo) y abre el PM (o make listo c-pm)
make sync               # sube template_ref al último main de pj-template y corre ./pj check
# targets propios: creá local.mk en el hijo (make sync no lo pisa; make help los lista)
make fleet | resume | watch  # estado de la flota pj-trio, relevo de un agente caído o sin cuota, alertas de .trio
./pj                    # trae pj-template@template_ref a .pj/ y genera .agents/ y .cursor/
./pj listo [--abrir]    # todo de una tras clonar: pull, template, genera, hooks, onboarding (si falta), agy, clonar, check
./pj onboard            # entrevista del PM (onboarding.yml); 2ª vez: «ya está hecho», muestra y pregunta qué cambiar
./pj clean [--onboarding]  # deshace ./pj listo para repetirlo (--onboarding: también el onboarding); idempotente
./pj hooks              # cada git pull regenera solo (lo instala ./pj listo)
./pj agy [pm|wk|rv|os] [--solo] [args…]     # atajos: make a-pm/wk/rv/os (--solo) o make listo a-pm
./pj cursor [pm|wk|rv|os] [--solo] [args…]  # atajos: make c-pm/wk/rv/os (--solo) o make listo c-pm
./pj agy|cursor pm --solo --handoff        # PM en modo handoff; atajos: make ac-pm / make cc-pm
./pj check | humo | clonar [--dry-run] | enlazar
```

Necesitás `python3` (con el módulo venv); PyYAML y jsonschema se instalan solos en `.pj/venv` desde `requirements.txt`, `gh`, `git` y `make`.

- Cómo crear un hijo y cambiar el template: [`AGENTS.md`](AGENTS.md).
- En Cursor CLI (`make c-pm`), el PM Orquestador despacha tríos efímeros en `herdr` con `pj-trio --kind cursor` y `.cursor/rules/pm-trio-<slug>.mdc` (sin subagentes in-chat; Cursor IDE queda fuera de alcance): [ADR 0025](docs/adr/0025-despacho-cursor-trio-efimero-herdr.md).
- Clones centrales: cada repo vive como bare en `/z-home-repos/.bare/<repo>.git` con worktrees en `/z-home-repos/repos/<repo>/`, gestionados con `ravn-wt` ([ADR 0026](docs/adr/0026-worktrees-del-home-repo.md), [ADR 0027](docs/adr/0027-topologia-centralizada-ravn-wt.md)).
- El OS trabaja como oneshot quirúrgico: un cambio chico por sesión, sin subagentes, code-review ni tdd.
- Onboarding del trío (misión, no tocar, primeros pasos, cómo prueba el WK, qué exige el RV): [ADR 0017](docs/adr/0017-onboarding-del-trio.md).
- Cargar `PJ_TEMPLATE_TOKEN` y los secretos de empaquetado de Arch (incluida una `GPG_PASSPHRASE` vacía): [runbook](docs/runbook-secrets-empaquetado-arch.md).
- Modo handoff del Orquestador (`make ac-pm` / `make cc-pm`: prompts para cloud agents, sin `herdr`, merge siempre con `APRUEBO` sobre el head actual): [ADR 0028](docs/adr/0028-modo-handoff-del-orquestador.md).
- Modo dependencia, esquema, prueba de humo, workflows y el secreto `PJ_TEMPLATE_TOKEN`: [`docs/pj-template.md`](docs/pj-template.md).
- Targets propios de un hijo: `local.mk` en la raíz (no forma parte del molde; `make sync` no lo pisa). `make help` los lista en el grupo «Locales (local.mk)».
- Hijos: [`family.yml`](family.yml).

## Modo handoff

`make a-pm` y `make c-pm` abren el PM Orquestador en modo terminal: despacha y supervisa el trío en `herdr`. `make ac-pm` (agy) y `make cc-pm` (Cursor CLI), del grupo «Agentes — handoff» de `make help`, lo abren en modo handoff, pensado para trabajar los specs desde cloud agents:

- No lanza `pj-trio`, ni dúo, trío u oneshot, ni `watch`, `resume` o `review`; solo arma el prompt del WK (spec entero) o del OS (trivial) desde `.agents/reglas/handoff/prompt-wk-cloud.md` y `prompt-os-cloud.md`, verifica la Respuesta final, pide el RV y evalúa sus comentarios.
- Con `APRUEBO <sha>` sobre el head actual del PR, mergea siempre (el Merge Gate sigue vigente solo en modo terminal) y después actualiza el clon de lectura en `/z-home-repos/repos/<repo>` con `git pull --ff-only`, sin pisar un árbol sucio.
- Trabaja en carriles paralelos, un WK u OS por carril y nunca dos del mismo spec: `ac-` usa las letras A–L y `cc-` M–U, con la etiqueta «Carril A - <nombre corto> (#N)».
- El modo vive en el marcador `.pj/marker/mode`: no se borra al cerrar la sesión, sino que se reescribe en cada apertura del PM (`a-pm`/`c-pm` escriben `terminal`, `ac-pm`/`cc-pm` escriben `handoff`), y `./pj clean` lo quita junto con el resto de `.pj/`. Así el handoff nunca se arrastra a un `a-pm` o `c-pm` posterior. Para actualizar antes de abrir: `make listo ac-pm` o `make listo cc-pm`.

Detalle en [ADR 0028](docs/adr/0028-modo-handoff-del-orquestador.md) y en la sección «Modo handoff» de [`.agents/reglas/pm.md`](.agents/reglas/pm.md).
