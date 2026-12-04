# 0028. Modo handoff del PM Orquestador

Fecha: 2026-12-02 · Estado: aceptado
Origen: Roberto / pj-template#128. Enmienda [0014](0014-el-pm-mergea-tras-apruebo.md), [0024](0024-convencion-simetrica-a-c-y-listo.md) y [0025](0025-despacho-cursor-trio-efimero-herdr.md).

## Contexto
El Orquestador despacha y supervisa en `herdr` ([0021](0021-flujo-herdr-y-politica-merge-danger.md), [0025](0025-despacho-cursor-trio-efimero-herdr.md)), lo que exige la máquina local con `herdr` y `ravn-trio`. Para specs que se trabajan desde cloud agents, el trío local queda fuera del circuito: falta un modo en el que el Orquestador solo prepare prompts, verifique respuestas y mergee.

## Decisión
1. **Modo handoff por marcador:** `make ac-pm` (prefijo `ac-`, carriles A–L) y `make cc-pm` (prefijo `cc-`, carriles M–U) abren el Orquestador con `./pj <motor> pm --handoff`, que escribe `handoff` en el marcador de modo `.pj/marker/mode` (no se borra al cerrar la sesión: cada apertura del PM lo reescribe, `a-pm`/`c-pm` con `terminal`, y `./pj clean` lo quita con el resto de `.pj/`; nunca se arrastra a un `a-pm` o `c-pm` posterior). El orquestador fuera del repo usa el prefijo `bt-` y los carriles V–Z. Sin marcador o con modo terminal, todo queda como hoy: el despacho en `herdr` de [0021](0021-flujo-herdr-y-politica-merge-danger.md) y [0025](0025-despacho-cursor-trio-efimero-herdr.md) es el modo terminal.
2. **Circuito sin despacho:** en handoff el Orquestador no lanza `pj-trio`, ni dúo, ni trío, ni oneshot, ni `watch`, ni `resume`, ni `review`, ni cierra workspaces de `herdr`; entrega el prompt del WK (spec entero) u OS (trivial) desde los templates `.agents/reglas/handoff/prompt-wk-cloud.md` y `prompt-os-cloud.md`, verifica la Respuesta final, pide el RV (template pendiente) y evalúa los comentarios. El board es solo GitHub Issues.
3. **Merge siempre con `APRUEBO` sobre el head actual:** con `APRUEBO <sha>` sobre el head actual del PR, el Orquestador mergea siempre, sin aplicar el Merge Gate (también con `Door: one-way` o Blast Radius no Low); esta excepción enmienda [0014](0014-el-pm-mergea-tras-apruebo.md) solo para el modo handoff. En modo terminal el gate sigue vigente. Después de cada merge, el Orquestador actualiza el clon local de lectura del repo que lo recibió (`git -C /z-home-repos/repos/<repo> switch <main|master>` y `git pull --ff-only`), sin pisar un árbol sucio y avisando si el clon no existe.
4. **Carriles:** trabajo en paralelo de specs o issues distintos, un cloud WK o un OS por carril, nunca dos del mismo spec (ni de un sub-issue de ese spec que viva en otro repo); etiqueta fija de por vida «Carril A - <nombre corto> (#N)»; cada prompt va en `<origen>-carril-<LETRA>-<ROL>-<N>.md`.

## Consecuencias
- `.agents/reglas/pm.md` lleva la sección «Modo handoff» con el circuito, la verificación de la Respuesta final, los comentarios del RV, la corrección y los carriles; la ficha de agy y la regla de Cursor del Orquestador remiten a esa sección, sin ficha ni regla por modo.
- `plantillas/hijo/pj` con la bandera `--handoff` (solo rol PM) y el marcador efímero; `plantillas/hijo/Makefile` con `ac-pm` y `cc-pm` (targets enmendados en [0024](0024-convencion-simetrica-a-c-y-listo.md)).
- `herdr` queda como plataforma del modo terminal únicamente ([0021](0021-flujo-herdr-y-politica-merge-danger.md), [0025](0025-despacho-cursor-trio-efimero-herdr.md) enmendados en ese sentido).
- El template del RV y el del prompt de corrección en la nube quedan pendientes (hueco explícito).

