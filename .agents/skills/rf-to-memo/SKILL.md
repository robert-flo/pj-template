---
name: rf-to-memo
description: "Cerrar una sesión de trabajo dejando su entrada de bitácora en haku. Usar solo cuando Roberto la invoque a mano con /rf-to-memo."
---

# rf-to-memo

Deja la entrada de la sesión en la bitácora de haku siguiendo su guía de memos.

## Pasos

1. Leer completo `/z-home-repos/repos/haku/master/docs/memos.md`, la fuente de verdad del flujo. Si no existe o no se puede leer, parar y decirlo en una línea.

2. Juntar los cambios de esta sesión desde evidencia, no de memoria:
   - `git log` y `git diff` de cada repo tocado (incluye lo no commiteado);
   - PRs e issues abiertos o actualizados de esos repos (`gh pr list`, `gh issue list`);
   - esta conversación, solo para la meta original.

3. Crear la entrada siguiendo el flujo de `memos.md` tal cual: su ubicación, su formato y sus campos. Si el flujo no manda commitear, dejar el archivo sin commit y decirlo.

4. Reportar la ruta de la entrada.
