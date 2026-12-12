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

3. Presentar en el chat el **borrador completo** (nombre de archivo, frontmatter y cuerpo) siguiendo `memos.md` y **detenerse a esperar la aprobación de Roberto** antes de escribir ningún archivo.

4. Solo tras aprobación: escribir la entrada en `vault/memos/`, correr `make build` y asegurar que la vista previa local esté arriba (`make serve` en `http://localhost:1313` si no hay ya un servidor local escuchando en `8787` o `1313`). Dejar el archivo sin commit salvo aprobación explícita.

5. **Desplegar a producción (paso NO NEGOCIABLE).** Con el memo mergeado, correr `make deploy CONFIRM=1` desde el repo de haku para publicar el Worker y las migraciones. Si falta `CLOUDFLARE_API_TOKEN` o credenciales de wrangler, pedírselas a Roberto y **no dar la sesión por terminada** hasta que el deploy termine bien. Sin deploy, el memo no está publicado.

6. Reportar siempre:
   - la ruta de la entrada creada;
   - el **link clicable para abrir el memo directamente en el navegador** (URL-encoded, p. ej. `http://localhost:1313/memos/<archivo-sin-md>/`);
   - **terminar SIEMPRE la respuesta con el link a la web real en producción** (base `https://haku.25asab015.workers.dev`, URL-encoded igual que el local, p. ej. `https://haku.25asab015.workers.dev/memos/<archivo-sin-md>/`), nunca con el link local, para que Roberto abra el memo publicado en su navegador.
