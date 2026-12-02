# Glosario de los tríos

Origen: fleet GLOSSARY.md (solo los términos que no dependen de una plataforma).

## Proyecto
Un cuerpo de trabajo de Roberto con un solo trío; vive en un meta-repo `pj-<proyecto>` hecho con este template.
_Evitar_: usar «proyecto» para un solo repo.

## Repo
Cada repo es una historia independiente con sus issues, glosario y ADRs. Un proyecto puede abarcar varios (ADR 0003).

## Prefijos
`pj-`: meta-repo de un proyecto (trío y `proyecto.yml`). `rf-`: carpeta local de un repo propio de `robert-flo`. `fo-`: carpeta local de un fork (`fo-skills`).

## Trío
El equipo fijo de un proyecto: `PM-<proyecto>`, `WK-<proyecto>` y `RV-<proyecto>` (ADR 0001).
_Evitar_: equipo, squad.

## Onboarding
Lo propio de un proyecto que reciben las fichas del trío: misión, lo que no se toca, reglas, primeros pasos del PM, cómo prueba el WK y qué exige el RV. Vive en `onboarding.yml` del hijo y lo escribe `./pj onboard` (ADR 0017).
_Evitar_: alma, personalidad (la voz es común a todos, en `comun.md`).

## Autochequeo
La primera línea de la primera respuesta de cada rol: `[log: arranque · cargué <ficha> ✔, … · fuente=archivo]`. Prueba que cargó su ficha y sus reglas (`logs.md`, ADR 0017).

## PM
Dueño del proyecto: corre el flujo de Matt (restate, grill, spec, tickets) hasta sub-issues `ready-for-agent` y sigue cada spec hasta su PR final (ADR 0005). No escribe código de producción.
_Evitar_: planner, agente de proyecto.

## WK
Programa los issues `ready-for-agent` en ramas que salen de la rama del spec y reporta al PM (ADR 0007).
_Evitar_: executor, worker como bot desechable.

## RV
Revisa el PR final de un spec a la rama por defecto y comenta `BLOQUEO` o `APRUEBO` (ADR 0009). También hace auditorías ad-hoc: revisa un PR suelto que le pide el PM, fuera de un spec e incluso después del merge, con el mismo veredicto y sin dejar estado del trío.

## OS
El rol oneshot quirúrgico: toma un ticket trivial `ready-for-agent` de punta a punta, solo, sin spec, sin subagentes y sin revisión de código, y lo auto-mergea únicamente si pasa el Merge Gate (validación liviana, CI verde, PR mergeable, `Door: two-way` y `Blast Radius: Low`); si no, lo deja para Roberto. Lo que amerita revisión va por el trío. El PM es quien da por cerrado su trabajo tras verificar el merge.
_Evitar_: worker desechable, bot de un solo uso.

## Rama del spec
La rama de integración de un spec, creada por el PM desde la rama por defecto al publicar el spec. Los PRs del WK se mergean a ella y los mergea el propio WK, sin RV; su único PR final lo mergea el PM tras el `APRUEBO` del RV (ADR 0006, ADR 0014).
_Evitar_: feature branch.

## Listo para mergear
CI verde, sin hallazgos de seguridad, sin hilos de review de bots abiertos y con prueba real de cada criterio. Los gates que solo esperan a un humano no cuentan.
_Evitar_: CLEAN, done.

## Modo handoff
El modo del PM Orquestador en el que no despacha ni supervisa en `herdr`: entrega prompts para cloud agents (el del WK para un spec entero, el del OS para un trivial), verifica la Respuesta final, pide el RV y, con `APRUEBO <sha>` sobre el head actual, mergea siempre, sin Merge Gate. Se activa con `make ac-pm` o `make cc-pm`; sin marcador de modo es modo terminal. El board es solo GitHub Issues y el trabajo corre por carriles etiquetados.

## Plantilla
Un formato fijo que da Roberto y que los agentes aplican sin improvisar (ADR 0002).

## Impedimento
Algo que un agente no puede resolver solo; la única razón para detenerse al operar la máquina (ADR 0011).
_Evitar_: bloqueo (BLOQUEO es el veredicto del RV).

## Bitácora
`CAMBIOS.md` junto al meta-repo: una línea por cambio al sistema, escrita antes del cambio, con fecha, agente, comando y cómo deshacerlo (ADR 0011).
_Evitar_: log.

## personal
La rama larga con los cambios de Roberto en un fork; es la rama por defecto y está protegida (ADR 0012).

## upstream
En un fork, la rama espejo (fast-forward) de la línea que se sigue del proyecto de origen. Es nombre de rama, no solo de remoto (ADR 0012).
_Evitar_: quattro como nombre genérico.

## Estado ↔ etiqueta
El estado de un issue o PR se lee en sus etiquetas de triage (`needs-triage`, `needs-info`, `spec`, `ready-for-agent`, `ready-to-merge`, `wontfix`); la tabla está en `.agents/reglas/comun.md` §El tablero. `ready-to-merge` es el nombre en los repos de Roberto del rol `ready-for-human` de Matt.
